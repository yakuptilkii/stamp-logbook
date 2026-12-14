import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:logbook/core/utils/turkish_search.dart';
import 'package:logbook/data/repositories/logbook_repository.dart';
import 'package:logbook/data/services/backup_service.dart';
import 'package:logbook/data/services/catalog_loader_service.dart';
import 'package:logbook/data/services/database_service.dart';
import 'package:logbook/data/services/excel_export_service.dart';
import 'package:logbook/data/services/photo_service.dart';
import 'package:logbook/domain/models/logbook_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tempDir;
  late DatabaseService dbService;
  late CatalogLoaderService catalogLoader;
  late LogbookRepository repository;
  late ExcelExportService excelService;
  late PhotoService photoService;
  late BackupService backupService;
  late String b1JsonStr;

  setUpAll(() {
    DatabaseService.ensureFfiInitialized();
    b1JsonStr = File('assets/catalogs/catalog_b1_v1.json').readAsStringSync();
  });

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('logbook_test_');
    final dbPath = '${tempDir.path}${Platform.pathSeparator}test_logbook.db';
    dbService = DatabaseService(customPath: dbPath);
    photoService = PhotoService(customBaseDir: tempDir.path);
    catalogLoader = CatalogLoaderService(dbService);
    repository = LogbookRepository(dbService);
    excelService = ExcelExportService();
    backupService = BackupService(dbService, photoService);

    await catalogLoader.loadCatalogFromJsonString(b1JsonStr);
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Faz 0 — B1 Katalog ve Bölüm 3 Tablo Doğrulaması', () {
    test('B1 kataloğunda tam 46 chapter ve 441 iş bulunur ve dağılım Bölüm 3 tablosuyla birebir aynıdır', () async {
      final expectedCountsByAta = <String, int>{
        '05': 9,
        '06': 2,
        '07': 3,
        '08': 3,
        '09': 3,
        '10': 3,
        '11': 2,
        '12': 12,
        '20': 9,
        '21': 18,
        '22': 5,
        '23': 9,
        '24': 21,
        '25': 22,
        '26': 8,
        '27': 19,
        '28': 20,
        '29': 21,
        '30': 9,
        '31': 13,
        '32': 26,
        '33': 9,
        '34': 9,
        '35': 12,
        '36': 13,
        '38': 14,
        '45': 4,
        '49': 11,
        '51': 5,
        '52': 20,
        '53': 4,
        '54': 4,
        '55': 2,
        '56': 8,
        '57': 6,
        '71': 10,
        '72': 10,
        '73': 9,
        '74': 6,
        '75': 7,
        '76': 8,
        '77': 9,
        '78': 7,
        '79': 7,
        '80': 8,
        '83': 2,
      };

      final chapters = await repository.getChapters('B1');
      final tasks = await repository.getTasksForCatalog('B1');

      expect(chapters.length, 46);
      expect(tasks.length, 441);

      for (final ch in chapters) {
        final chTasks = await repository.getTasksForChapter(ch.id);
        expect(
          chTasks.length,
          expectedCountsByAta[ch.ataNo],
          reason: 'ATA ${ch.ataNo} (${ch.ad}) iş sayısı eşleşmedi',
        );
      }
    });
  });

  group('Faz 1 — Aktif/Pasif Kuralları (Bölüm 8.7 6 Kural) ve 1.000 Kayıt Performansı', () {
    test('Kural 1, 2, 3, 4, 5, 6 ve Tekil Aktif İndeks doğrulaması', () async {
      final logbook = await repository.selectOrCreateLogbook('B1');
      final sup = await repository.getOrCreateSupervisor('Ahmet Yılmaz');
      final tasks = await repository.getTasksForCatalog('B1');
      final task = tasks.first;

      // Kural 1: Bir işin ilk kaydı otomatik aktif olur (makeActive: false verilse bile)
      final e1 = await repository.addEntry(
        logbookId: logbook.id,
        taskId: task.id,
        tarih: DateTime(2026, 10, 1),
        location: 'IST',
        acType: 'B737-800',
        registration: 'TC-JNA',
        supervisorId: sup.id,
        makeActive: false,
      );
      expect(e1.aktifMi, isTrue);

      // Kural 2: Zaten aktif kaydı olan bir işe yeni kayıt eklenirken varsayılan pasif eklenir
      final e2 = await repository.addEntry(
        logbookId: logbook.id,
        taskId: task.id,
        tarih: DateTime(2026, 10, 5),
        location: 'SAW',
        acType: 'A320-200',
        registration: 'TC-JPK',
        supervisorId: sup.id,
        makeActive: false,
      );
      expect(e2.aktifMi, isFalse);

      var list = await repository.getEntriesForTask(
        logbookId: logbook.id,
        taskId: task.id,
      );
      expect(list.where((e) => e.aktifMi).length, 1);
      expect(list.firstWhere((e) => e.aktifMi).id, e1.id);

      // Kural 3: Kullanıcı bir kaydı aktif yaptığında önceki aktif kayıt otomatik pasife düşer
      await repository.setActiveEntry(e2.id);
      list = await repository.getEntriesForTask(
        logbookId: logbook.id,
        taskId: task.id,
      );
      expect(list.where((e) => e.aktifMi).length, 1);
      expect(list.firstWhere((e) => e.aktifMi).id, e2.id);

      // Veritabanı tekil indeks kontrolü: aynı işe doğrudan ikinci aktif kayıt eklemek SQLite tarafından reddedilir
      final db = await dbService.database;
      expect(
        () => db.insert('entries', {
          'id': 'illegal_second_active',
          'logbook_id': logbook.id,
          'task_id': task.id,
          'tarih': DateTime(2026, 10, 9).toIso8601String(),
          'location': 'IST',
          'ac_type': 'B737-800',
          'registration': 'TC-JNA',
          'kayit_ref': '',
          'supervisor_id': sup.id,
          'aktif_mi': 1,
          'olusturma': DateTime.now().toIso8601String(),
          'guncelleme': DateTime.now().toIso8601String(),
        }),
        throwsA(isA<DatabaseException>()),
      );

      // Kural 4: Pasif kayıtlar ve ek işler yüzdeye girmez
      await repository.addExtraTask(
        logbookId: logbook.id,
        chapterNo: '05',
        aciklama: 'Special inspection task',
        tarih: DateTime(2026, 10, 6),
        location: 'IST',
        acType: 'B737-800',
        registration: 'TC-JNA',
        supervisorId: sup.id,
      );
      final progress = await repository.getOverallProgress(
        logbookId: logbook.id,
        catalogCode: 'B1',
      );
      expect(progress.completedTasks, 1);
      expect(progress.extraTasksCount, 1);

      // Kural 6: Pasif kayıt (e1) silinirse aktif kayıt (e2) etkilenmez
      await repository.deleteEntry(e1.id);
      final activeAfterPassiveDelete = await repository.getActiveEntryForTask(
        logbookId: logbook.id,
        taskId: task.id,
      );
      expect(activeAfterPassiveDelete?.id, e2.id);

      // Yeni bir pasif kayıt ekleyip aktif kaydı (e2) silelim -> Kural 5: kalan kayıt aktif olur
      final e3 = await repository.addEntry(
        logbookId: logbook.id,
        taskId: task.id,
        tarih: DateTime(2026, 10, 10),
        location: 'IST',
        acType: 'B737-800',
        registration: 'TC-JNB',
        supervisorId: sup.id,
        makeActive: false,
      );
      expect(e3.aktifMi, isFalse);

      final snap = await repository.deleteEntry(
        e2.id,
        replacementActiveEntryId: e3.id,
      );
      final activeAfterActiveDelete = await repository.getActiveEntryForTask(
        logbookId: logbook.id,
        taskId: task.id,
      );
      expect(activeAfterActiveDelete?.id, e3.id);

      // 5 sn Geri Al (Undo) testi
      expect(snap, isNotNull);
      await repository.restoreDeletedEntry(snap!);
      final restoredActive = await repository.getActiveEntryForTask(
        logbookId: logbook.id,
        taskId: task.id,
      );
      expect(restoredActive?.id, e2.id);
    });

    test('1.000 kayıtla yüzde sorguları <100 ms altında çalışır', () async {
      final logbook = await repository.selectOrCreateLogbook('B1');
      final sup = await repository.getOrCreateSupervisor('Mehmet Demir');
      final tasks = await repository.getTasksForCatalog('B1');
      final db = await dbService.database;

      await db.transaction((txn) async {
        final nowIso = DateTime.now().toIso8601String();
        for (var i = 0; i < 1000; i++) {
          final task = tasks[i % tasks.length];
          final isFirstPass = i < tasks.length;
          await txn.insert('entries', {
            'id': 'perf_entry_$i',
            'logbook_id': logbook.id,
            'task_id': task.id,
            'tarih': DateTime(2026, 10, (i % 28) + 1).toIso8601String(),
            'location': 'IST',
            'ac_type': 'B737-800',
            'registration': 'TC-JNA',
            'kayit_ref': 'WO-$i',
            'supervisor_id': sup.id,
            'aktif_mi': isFirstPass ? 1 : 0,
            'olusturma': nowIso,
            'guncelleme': nowIso,
          });
        }
      });

      final sw = Stopwatch()..start();
      final progress = await repository.getOverallProgress(
        logbookId: logbook.id,
        catalogCode: 'B1',
      );
      sw.stop();

      expect(progress.completedTasks, 441);
      expect(progress.percentage, 100);
      expect(
        sw.elapsedMilliseconds,
        lessThan(100),
        reason: '1.000 kayıtla yüzde sorgusu 100 ms altında olmalı',
      );
    });
  });

  group('Faz 2 — Türkçe Karakter Duyarsız Arama ve Benzer İş Tespiti', () {
    test('Aramada "wheel" kelimesiyle ilgili iş ilk 3 sonuçta çıkar ve Türkçe karakter duyarsızdır', () async {
      final logbook = await repository.selectOrCreateLogbook('B1');
      final allTasks = await repository.getAllTasksWithStatus(
        logbookId: logbook.id,
        catalogCode: 'B1',
      );

      final wheelResults = TurkishSearch.searchTasks(allTasks, 'wheel');
      expect(wheelResults, isNotEmpty);
      final top3Descriptions = wheelResults
          .take(3)
          .map((e) => e.task.aciklama.toLowerCase())
          .toList();
      expect(top3Descriptions.any((d) => d.contains('wheel')), isTrue);

      // Multi-word and Turkish character insensitive ('İGNİTİON' -> 'ignition')
      final turkishResults =
          TurkishSearch.searchTasks(allTasks, 'İGNİTİON TEST');
      expect(turkishResults, isNotEmpty);
      expect(
        turkishResults.first.task.aciklama.toLowerCase(),
        contains('ignition'),
      );
    });

    test('Ek iş kaydedilirken katalogdaki benzer işi önerir', () async {
      final logbook = await repository.selectOrCreateLogbook('B1');
      final allTasks = await repository.getAllTasksWithStatus(
        logbookId: logbook.id,
        catalogCode: 'B1',
      );

      final similar = TurkishSearch.findSimilarCatalogTask(
        allTasks,
        '23',
        'Replace HF/VHF communication unit',
      );
      expect(similar, isNotNull);
      expect(similar!.chapter.ataNo, '23');
      expect(similar.task.aciklama, contains('Replace HF/VHF com unit'));
    });
  });

  group('Faz 3, 4, 5 — Fotoğraf Sıkıştırma, Yüzde Hesabı, Excel Çıktıları ve Yedekleme', () {
    test('2400x1800 fotoğraf 1600px altına ve <600 KB boyutuna sıkıştırılır', () async {
      final largeImg = img.Image(width: 2400, height: 1800);
      img.fill(largeImg, color: img.ColorRgb8(40, 100, 180));
      final rawPng = Uint8List.fromList(img.encodePng(largeImg));

      final result = await photoService.compressAndSaveBytes(rawPng);
      expect(File(result.savedPath).existsSync(), isTrue);
      expect(result.sizeInBytes, lessThan(600 * 1024));

      final savedDecoded =
          img.decodeImage(File(result.savedPath).readAsBytesSync())!;
      expect(savedDecoded.width, 1600);
      expect(savedDecoded.height, 1200);
    });

    test('Yüzde kuralı: 440/441 iş %99 gösterir, sadece 441/441 iş %100 gösterir', () async {
      final logbook = await repository.selectOrCreateLogbook('B1');
      final sup = await repository.getOrCreateSupervisor('Ali Veli');
      final tasks = await repository.getTasksForCatalog('B1');

      for (var i = 0; i < 440; i++) {
        await repository.addEntry(
          logbookId: logbook.id,
          taskId: tasks[i].id,
          tarih: DateTime(2026, 10, 10),
          location: 'IST',
          acType: 'B737-800',
          registration: 'TC-JNA',
          supervisorId: sup.id,
        );
      }

      final p440 = await repository.getOverallProgress(
        logbookId: logbook.id,
        catalogCode: 'B1',
      );
      expect(p440.completedTasks, 440);
      expect(p440.percentage, 99); // %100 sadece gerçekten tüm işler doluysa gösterilir!

      await repository.addEntry(
        logbookId: logbook.id,
        taskId: tasks[440].id,
        tarih: DateTime(2026, 10, 10),
        location: 'IST',
        acType: 'B737-800',
        registration: 'TC-JNA',
        supervisorId: sup.id,
      );

      final p441 = await repository.getOverallProgress(
        logbookId: logbook.id,
        catalogCode: 'B1',
      );
      expect(p441.completedTasks, 441);
      expect(p441.percentage, 100);
    });

    test('Excel motoru: Tam Defter ve Yapılanlar (Yol B) çıktılarında pasif kayıtlar yer almaz, iş numaraları korunur', () async {
      final logbook = await repository.selectOrCreateLogbook('B1');
      final sup = await repository.getOrCreateSupervisor('Hasan Karaca');
      final chapters = await repository.getChapters('B1');
      final tasks = await repository.getTasksForCatalog('B1');

      // Chapter 05, Task #7 için bir aktif ve bir pasif kayıt girelim
      final ch05Tasks = tasks.where((t) => t.chapterId == 'b1_ch_05').toList();
      final task7 = ch05Tasks.firstWhere((t) => t.no == 7);

      await repository.addEntry(
        logbookId: logbook.id,
        taskId: task7.id,
        tarih: DateTime(2026, 10, 15),
        location: 'IST',
        acType: 'B737-800',
        registration: 'TC-AKTIF',
        kayitRef: 'WO-ACTIVE-7',
        supervisorId: sup.id,
        makeActive: true,
      );
      await repository.addEntry(
        logbookId: logbook.id,
        taskId: task7.id,
        tarih: DateTime(2026, 10, 16),
        location: 'SAW',
        acType: 'A320-200',
        registration: 'TC-PASIF',
        kayitRef: 'WO-PASSIVE-7',
        supervisorId: sup.id,
        makeActive: false,
      );

      final activeEntries =
          await repository.getActiveEntriesForLogbook(logbook.id);

      final yolBResult = excelService.generateExcel(
        ExcelExportInput(
          catalogCode: 'B1',
          profile: const ProfileModel(adSoyad: 'Yakup Kaya'),
          trainingInfo: TrainingInfoModel(
            logbookId: logbook.id,
            kurulus: 'Turkish Technic',
          ),
          chapters: chapters,
          tasks: tasks,
          activeEntries: activeEntries,
          extraTasks: const [],
          supervisorNamesById: {sup.id: sup.adSoyad},
          mode: ExcelExportMode.completedOnly,
          exportDate: DateTime(2026, 11, 7),
        ),
      );

      expect(
        yolBResult.fileName,
        'STAMP_B1.1_Yapilanlar_YakupKaya_07112026.xlsx',
      );
      expect(yolBResult.exportedTasksCount, 1);
      expect(yolBResult.exportedChaptersCount, 1);

      final zip = ZipDecoder().decodeBytes(yolBResult.bytes);
      final sheet = (zip.findFile('xl/worksheets/sheet1.xml') ??
          zip.findFile('xl/worksheets/sheet2.xml'))!;
      final sheetXml = utf8.decode(sheet.content as List<int>);

      // Aktif kayıt çıktıda var, pasif kayıt çıktıda yok
      expect(sheetXml, contains('TC-AKTIF'));
      expect(sheetXml, isNot(contains('TC-PASIF')));
      // Yol B: İş numarası (7) değişmez!
      expect(sheetXml, contains('<v>7</v>'));
    });

    test('Yedek al (.zip) ve Yedekten geri yükle tüm kayıtları ve fotoğrafları geri getirir', () async {
      final logbook = await repository.selectOrCreateLogbook('B1');
      final sup = await repository.getOrCreateSupervisor('Murat Kaya');
      final tasks = await repository.getTasksForCatalog('B1');

      final testImg = img.Image(width: 400, height: 300);
      final photoRes = await photoService.compressAndSaveBytes(
        Uint8List.fromList(img.encodeJpg(testImg)),
      );

      await repository.addEntry(
        logbookId: logbook.id,
        taskId: tasks.first.id,
        tarih: DateTime(2026, 11, 1),
        location: 'IST',
        acType: 'A321neo',
        registration: 'TC-LTB',
        kayitRef: 'WO-BACKUP-1',
        supervisorId: sup.id,
        photoPaths: [photoRes.savedPath],
      );

      final backupFile = await backupService.createBackupZip(
        includePhotos: true,
        outputDir: tempDir,
      );
      final backupBytes = await backupFile.readAsBytes();

      // Veritabanını sıfırlayalım ve geri yükleyelim
      final db = await dbService.database;
      await db.delete('entries');
      await db.delete('entry_photos');
      expect((await repository.getActiveEntriesForLogbook(logbook.id)), isEmpty);

      await backupService.restoreFromBackupBytes(backupBytes);

      final restoredEntries =
          await repository.getActiveEntriesForLogbook(logbook.id);
      expect(restoredEntries.length, 1);
      expect(restoredEntries.first.registration, 'TC-LTB');
      expect(restoredEntries.first.photos.length, 1);
      expect(File(restoredEntries.first.photos.first.dosyaYolu).existsSync(), isTrue);
    });
  });
}

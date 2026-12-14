import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:logbook/data/repositories/logbook_repository.dart';
import 'package:logbook/data/services/catalog_loader_service.dart';
import 'package:logbook/data/services/database_service.dart';
import 'package:logbook/data/services/excel_export_service.dart';
import 'package:logbook/data/services/photo_service.dart';
import 'package:logbook/data/services/task_card_extractor.dart';
import 'package:logbook/domain/models/experience_models.dart';
import 'package:logbook/domain/models/logbook_models.dart';
import 'package:logbook/l10n/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tempDir;
  late DatabaseService dbService;
  late CatalogLoaderService catalogLoader;
  late LogbookRepository repository;
  late ExcelExportService excelService;
  late PhotoService photoService;
  late String b1JsonStr;
  late String b2JsonStr;
  late String ataJsonStr;

  setUpAll(() {
    DatabaseService.ensureFfiInitialized();
    b1JsonStr = File('assets/catalogs/catalog_b1_v1.json').readAsStringSync();
    b2JsonStr = File('assets/catalogs/catalog_b2_v0.json').readAsStringSync();
    ataJsonStr = File('assets/catalogs/ata_chapters.json').readAsStringSync();
  });

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('stamp_update1_test_');
    final dbPath = '${tempDir.path}${Platform.pathSeparator}stamp_test.db';
    dbService = DatabaseService(customPath: dbPath);
    photoService = PhotoService(customBaseDir: tempDir.path);
    catalogLoader = CatalogLoaderService(dbService);
    repository = LogbookRepository(dbService);
    excelService = ExcelExportService();

    await catalogLoader.loadCatalogFromJsonString(b1JsonStr);
    await catalogLoader.loadCatalogFromJsonString(b2JsonStr);
    await catalogLoader.loadAtaChaptersFromJsonString(ataJsonStr);
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('Faz 0 & 1 — Dil Dosyaları (TR/EN) ve v1 -> v2 Veritabanı Göçü', () {
    test('app_tr.arb ve app_en.arb anahtarları tam eşleşir ve süre formatlama kuralına uyar', () {
      final trMap = jsonDecode(
        File('lib/l10n/app_tr.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      final enMap = jsonDecode(
        File('lib/l10n/app_en.arb').readAsStringSync(),
      ) as Map<String, dynamic>;

      final trKeys = trMap.keys.where((k) => !k.startsWith('@')).toSet();
      final enKeys = enMap.keys.where((k) => !k.startsWith('@')).toSet();
      expect(trKeys, equals(enKeys));

      final sTr = const AppStrings('tr');
      final sEn = const AppStrings('en');
      expect(sTr.formatDuration(1.5), '1,5 saat');
      expect(sEn.formatDuration(1.5), '1.5 h');
      expect(AppStrings.parseDuration('1,5'), 1.5);
      expect(AppStrings.parseDuration('1.5'), 1.5);
    });

    test('v1 veritabanından v2 sürümüne geçişte hiçbir kayıt veya fotoğraf kaybolmaz', () async {
      final migDbPath =
          '${tempDir.path}${Platform.pathSeparator}v1_migration_test.db';

      // 1. Önce v1 şemasıyla bir veritabanı oluşturup içine v1 kayıtları ve fotoğrafları ekleyelim
      final rawV1Db = await databaseFactory.openDatabase(
        migDbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE logbooks (
                id TEXT PRIMARY KEY,
                catalog TEXT NOT NULL,
                olusturma TEXT NOT NULL,
                aktif_mi INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.execute('''
              CREATE TABLE app_settings (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE entries (
                id TEXT PRIMARY KEY,
                logbook_id TEXT NOT NULL,
                task_id TEXT NOT NULL,
                tarih TEXT NOT NULL,
                location TEXT NOT NULL,
                ac_type TEXT NOT NULL,
                registration TEXT NOT NULL,
                kayit_ref TEXT NOT NULL DEFAULT '',
                supervisor_id TEXT NOT NULL,
                aktif_mi INTEGER NOT NULL DEFAULT 0,
                olusturma TEXT NOT NULL,
                guncelleme TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE entry_photos (
                id TEXT PRIMARY KEY,
                entry_id TEXT,
                extra_task_id TEXT,
                dosya_yolu TEXT NOT NULL,
                sira INTEGER NOT NULL DEFAULT 0
              )
            ''');
          },
        ),
      );

      await rawV1Db.insert('logbooks', {
        'id': 'logbook_b1',
        'catalog': 'B1',
        'olusturma': '2026-10-01T00:00:00.000',
        'aktif_mi': 1,
      });
      await rawV1Db.insert('entries', {
        'id': 'v1_entry_1',
        'logbook_id': 'logbook_b1',
        'task_id': 'b1_05_1',
        'tarih': '2026-10-12T00:00:00.000',
        'location': 'IST',
        'ac_type': 'B737-800',
        'registration': 'TC-V1M',
        'kayit_ref': 'WO-V1',
        'supervisor_id': 'sup_1',
        'aktif_mi': 1,
        'olusturma': '2026-10-12T00:00:00.000',
        'guncelleme': '2026-10-12T00:00:00.000',
      });
      await rawV1Db.insert('entry_photos', {
        'id': 'v1_photo_1',
        'entry_id': 'v1_entry_1',
        'extra_task_id': null,
        'dosya_yolu': '/tmp/photo1.jpg',
        'sira': 0,
      });
      await rawV1Db.insert('entry_photos', {
        'id': 'v1_photo_2',
        'entry_id': null,
        'extra_task_id': 'v1_extra_1',
        'dosya_yolu': '/tmp/photo2.jpg',
        'sira': 0,
      });
      await rawV1Db.close();

      // 2. DatabaseService (v2) ile açıp otomatik göçü tetikleyelim
      final migratedService = DatabaseService(customPath: migDbPath);
      final migratedDb = await migratedService.database;

      final entriesRows = await migratedDb.query('entries');
      expect(entriesRows.length, 1);
      expect(entriesRows.first['registration'], 'TC-V1M');

      final photosRows = await migratedDb.query('photos', orderBy: 'id ASC');
      expect(photosRows.length, 2);
      expect(photosRows[0]['owner_type'], 'entry');
      expect(photosRows[1]['owner_type'], 'extra_task');

      // Yeni tabloların oluştuğunu doğrula
      final expRows = await migratedDb.query('experience_items');
      expect(expRows, isEmpty);

      await migratedService.close();
    });
  });

  group('Faz 2 — B2 Test Kataloğu (catalog_b2_v0.json) Uçtan Uca Doğrulaması', () {
    test('B2 logbook seçilir, katalog görevine kayıt girilir ve Excel çıktısı üretilir', () async {
      final b2Logbook = await repository.selectOrCreateLogbook('B2');
      expect(b2Logbook.catalog, 'B2');

      final b2Chapters = await repository.getChapters('B2');
      final b2Tasks = await repository.getTasksForCatalog('B2');
      expect(b2Chapters.length, greaterThanOrEqualTo(3));
      expect(b2Tasks.length, greaterThanOrEqualTo(6));

      final sup = await repository.getOrCreateSupervisor('B2 Supervisor');
      await repository.addEntry(
        logbookId: b2Logbook.id,
        taskId: b2Tasks.first.id,
        tarih: DateTime(2026, 11, 5),
        location: 'IST',
        acType: 'A320-232',
        registration: 'TC-JB2',
        kayitRef: 'WO-B2-101',
        supervisorId: sup.id,
        makeActive: true,
      );

      final progress = await repository.getOverallProgress(
        logbookId: b2Logbook.id,
        catalogCode: 'B2',
      );
      expect(progress.completedTasks, 1);

      final activeEntries =
          await repository.getActiveEntriesForLogbook(b2Logbook.id);
      final excelRes = excelService.generateExcel(
        ExcelExportInput(
          catalogCode: 'B2',
          profile: const ProfileModel(
            adSoyad: 'Yakup Kaya',
            lisansKategorisi: 'B2',
          ),
          trainingInfo: TrainingInfoModel(logbookId: b2Logbook.id),
          chapters: b2Chapters,
          tasks: b2Tasks,
          activeEntries: activeEntries,
          extraTasks: const [],
          supervisorNamesById: {sup.id: sup.adSoyad},
          mode: ExcelExportMode.fullLogbook,
          exportDate: DateTime(2026, 11, 11),
        ),
      );
      expect(excelRes.fileName, 'Logbook_B2_YakupKaya_11112026.xlsx');
      expect(excelRes.bytes, isNotEmpty);
    });
  });

  group('Faz 3 & 4 — Experience Modülü, 1.000 Item Performans (<200 ms) ve Çıktılar', () {
    test('Experience CRUD, Eksik rozeti, 5 sn Undo ve çoklu filtre çalışır', () async {
      // Önerilen alanları (acModel, acReg, supervisorId) boş bırakarak ekle -> isIncomplete = true
      final item1 = await repository.addExperienceItem(
        ataCode: '32',
        description: 'Main wheel inspection and replacement',
        tarih: DateTime(2026, 11, 7),
        acModel: '',
        acReg: '',
        location: 'IST',
        refNo: 'WO-3201',
        durationHours: 1.5,
        supervisorId: '',
      );
      expect(item1.isIncomplete, isTrue);

      final sup = await repository.getOrCreateSupervisor('Kerem Aydın');
      final updated = await repository.updateExperienceItem(
        updated: item1.copyWith(
          acModel: 'A320-232',
          acReg: 'TC-JNA',
          supervisorId: sup.id,
        ),
        photoPaths: const [],
      );
      expect(updated.isIncomplete, isFalse);

      // Sil ve Geri Al (Undo)
      final snap = await repository.deleteExperienceItem(item1.id);
      expect(snap, isNotNull);
      expect(await repository.getExperienceItems(), isEmpty);

      await repository.restoreDeletedExperienceItem(snap!);
      final afterRestore = await repository.getExperienceItems();
      expect(afterRestore.length, 1);
      expect(afterRestore.first.acReg, 'TC-JNA');
    });

    test('1.000 Experience item ile çoklu filtreleme ve Takip özeti <200 ms altında çalışır', () async {
      final db = await dbService.database;
      final nowIso = DateTime(2026, 11, 10).toIso8601String();
      final models = ['A320-232', 'B737-800', 'A330-300', 'B777-300ER'];
      final regs = ['TC-JNA', 'TC-JNB', 'TC-JNC', 'TC-JND', 'TC-JNE'];
      final atas = ['21', '24', '27', '29', '32', '52', '71', '72'];

      await db.transaction((txn) async {
        for (int i = 0; i < 1000; i++) {
          await txn.insert('experience_items', {
            'id': 'exp_perf_$i',
            'ata_chapter': atas[i % atas.length],
            'description': 'Scheduled maintenance task #$i wheel & brake check',
            'date': DateTime(2026, (i % 11) + 1, (i % 27) + 1).toIso8601String(),
            'ac_type': models[i % models.length],
            'registration': regs[i % regs.length],
            'location': i.isEven ? 'IST' : 'SAW',
            'record_ref': 'WO-2026-$i',
            'duration_h': 1.5,
            'supervisor_id': 'sup_1',
            'note': '',
            'source': 'manual',
            'logbook_entry_id': null,
            'logbook_extra_id': null,
            'scan_fields': '',
            'created_at': nowIso,
            'updated_at': nowIso,
          });
        }
      });

      // Warm up query cache
      await repository.getExperienceItems();

      final swFilter = Stopwatch()..start();
      final filtered = await repository.getExperienceItems(
        filter: const ExperienceFilterState(
          searchQuery: 'wheel',
          ataCodes: {'32', '21'},
          acModels: {'A320-232'},
          locations: {'IST'},
        ),
      );
      swFilter.stop();

      expect(filtered, isNotEmpty);
      expect(
        swFilter.elapsedMilliseconds,
        lessThan(200),
        reason: '1.000 item üzerinde çoklu filtreleme 200 ms altında olmalı',
      );

      final swStats = Stopwatch()..start();
      final stats = await repository.getExperienceOverviewStats(
        now: DateTime(2026, 11, 15),
      );
      swStats.stop();

      expect(stats.totalItems, 1000);
      expect(stats.filledChaptersCount, atas.length);
      expect(swStats.elapsedMilliseconds, lessThan(200));
    });

    test('Experience Excel (Cover, Items, Summary) ve Görseller ZIP (anlamlı dosya adlarıyla) üretilir', () async {
      final sup = await repository.getOrCreateSupervisor('Selim Demir');
      final sampleImg = img.Image(width: 300, height: 200);
      final savedPhoto = await photoService.compressAndSaveBytes(
        Uint8List.fromList(img.encodeJpg(sampleImg)),
      );

      final item = await repository.addExperienceItem(
        ataCode: '32',
        description: 'Main Wheel Change',
        tarih: DateTime(2026, 11, 7),
        acModel: 'A320-232',
        acReg: 'TC-JNA',
        location: 'IST',
        refNo: 'WO-777',
        durationHours: 2.0,
        supervisorId: sup.id,
        photoPaths: [savedPhoto.savedPath],
      );

      final ataChapters = await repository.getAtaChapters();
      final excelRes = excelService.generateExperienceExcel(
        ExperienceExcelExportInput(
          licenseCategory: 'B1',
          profile: const ProfileModel(adSoyad: 'Yakup Kaya'),
          trainingInfo: const TrainingInfoModel(
            logbookId: 'logbook_b1',
            kurulus: 'Turkish Technic',
          ),
          ataChapters: ataChapters,
          items: [item],
          supervisorNamesById: {sup.id: sup.adSoyad},
          sortOrder: ExperienceExcelSortOrder.byChapter,
          exportDate: DateTime(2026, 11, 7),
        ),
      );

      expect(
        excelRes.fileName,
        'STAMP_Experience_YakupKaya_07112026.xlsx',
      );
      final excelArchive = ZipDecoder().decodeBytes(excelRes.bytes);
      final workbookXml = utf8.decode(
        excelArchive.findFile('xl/workbook.xml')!.content as List<int>,
      );
      expect(workbookXml, contains('name="Cover"'));
      expect(workbookXml, contains('name="Items"'));
      expect(workbookXml, contains('name="Summary"'));

      // Photos ZIP export
      final zipRes = excelService.generateExperiencePhotosZip(
        items: [item],
        exportDate: DateTime(2026, 11, 7),
      );
      expect(zipRes.fileName, 'STAMP_Experience_Photos_07112026.zip');
      final photoZip = ZipDecoder().decodeBytes(zipRes.bytes);
      expect(photoZip.files.length, 1);
      expect(
        photoZip.files.first.name,
        '20261107_ATA32_TC-JNA_main-wheel-change_1.jpg',
      );
    });
  });

  group('Faz 5 — Logbook -> Experience Köprüsü ve 500 Kayıt Toplu Aktarım (<5 sn)', () {
    test('Logbook kaydı eklendiğinde/düzenlendiğinde/silindiğinde Experience otomatik senkronize olur', () async {
      final logbook = await repository.selectOrCreateLogbook('B1');
      final sup = await repository.getOrCreateSupervisor('Cemil Kaya');
      final tasks = await repository.getTasksForCatalog('B1');

      await repository.setLogbookToExperienceEnabled(true);

      final entry = await repository.addEntry(
        logbookId: logbook.id,
        taskId: tasks.first.id,
        tarih: DateTime(2026, 11, 8),
        location: 'IST',
        acType: 'B737-800',
        registration: 'TC-SYNC',
        kayitRef: 'WO-SYNC-1',
        supervisorId: sup.id,
      );

      var expItems = await repository.getExperienceItems();
      expect(expItems.length, 1);
      expect(expItems.first.isFromLogbook, isTrue);
      expect(expItems.first.linkedEntryId, entry.id);
      expect(expItems.first.acReg, 'TC-SYNC');

      // Logbook kaydı güncellenince Experience kaydı da güncellenir
      await repository.updateEntry(
        updated: entry.copyWith(registration: 'TC-UPD'),
        photoPaths: const [],
      );
      expItems = await repository.getExperienceItems();
      expect(expItems.first.acReg, 'TC-UPD');

      // Logbook kaydı silinince Experience kaydı da silinir, Undo ile geri gelir
      final snap = await repository.deleteEntry(entry.id);
      expect(await repository.getExperienceItems(), isEmpty);

      await repository.restoreDeletedEntry(snap!);
      expItems = await repository.getExperienceItems();
      expect(expItems.length, 1);
      expect(expItems.first.acReg, 'TC-UPD');
    });

    test('Mevcut 500 Logbook kaydını Experience\'a toplu aktarım <5 sn altında ve tekrarsız tamamlanır', () async {
      final logbook = await repository.selectOrCreateLogbook('B1');
      final sup = await repository.getOrCreateSupervisor('Toplu Aktarım');
      final tasks = await repository.getTasksForCatalog('B1');
      final db = await dbService.database;

      await db.transaction((txn) async {
        final nowIso = DateTime.now().toIso8601String();
        for (int i = 0; i < 500; i++) {
          final task = tasks[i % tasks.length];
          await txn.insert('entries', {
            'id': 'bulk_entry_$i',
            'logbook_id': logbook.id,
            'task_id': task.id,
            'tarih': DateTime(2026, 10, (i % 28) + 1).toIso8601String(),
            'location': 'IST',
            'ac_type': 'A320-232',
            'registration': 'TC-BLK',
            'kayit_ref': 'WO-BLK-$i',
            'supervisor_id': sup.id,
            'aktif_mi': i < tasks.length ? 1 : 0,
            'olusturma': nowIso,
            'guncelleme': nowIso,
          });
        }
      });

      final unsyncedBefore =
          await repository.countUnsyncedLogbookRecords(logbook.id);
      expect(unsyncedBefore, 500);

      final sw = Stopwatch()..start();
      final added = await repository.syncExistingLogbookRecordsToExperience(
        logbook.id,
      );
      sw.stop();

      expect(added, 500);
      expect(
        sw.elapsedMilliseconds,
        lessThan(5000),
        reason: '500 Logbook kaydı 5 saniyenin altında aktarılmalı',
      );

      // İkinci kez çağrıldığında zaten bağlanmış kayıtlar tekrar eklenmez (0 döner)
      final addedSecondTime =
          await repository.syncExistingLogbookRecordsToExperience(logbook.id);
      expect(addedSecondTime, 0);
      expect((await repository.getExperienceItems()).length, 500);
    });
  });

  group('Faz 6 — Task Card Alan Ayıklayıcı 25 Kartlık Veri Seti Doğrulaması (Bölüm 6.3 & 6.4)', () {
    test('25 gerçekçi task card üzerinde doğruluk hedefleri (%90+ tescil/tarih, %85+ model, %70+ ATA/açıklama, <%5 yanlış doldurma) sağlanır', () {
      const extractor = TaskCardExtractor();

      final samples = <({
        String text,
        String expectedReg,
        String expectedDateIso,
        String expectedModel,
        String expectedAta,
        String expectedDescSubstring,
      })>[
        (
          text:
              'TURKISH TECHNIC TASK CARD\nA/C REG: TC-JNA\nA/C TYPE: A320-232\nATA: 32-41-00\nDATE: 07.11.2026\nWO NO: WO-2026-1001\nSTATION: IST\nM/H: 1.5\nTASK DESCRIPTION: Main wheel assembly removal and installation per AMM 32-41-11.',
          expectedReg: 'TC-JNA',
          expectedDateIso: '2026-11-07',
          expectedModel: 'A320-232',
          expectedAta: '32',
          expectedDescSubstring: 'Main wheel assembly',
        ),
        (
          text:
              'PEGASUS TECH WORK ORDER\nREG: TC-NBE\nAIRCRAFT MODEL: A320NEO\nATA CHAPTER: 21-51\nDATE: 12/10/2026\nWORK ORDER: WO-88210\nLOC: SAW\nDURATION: 2.0 HRS\nDESCRIPTION: Pack flow control valve operational test and inspection.',
          expectedReg: 'TC-NBE',
          expectedDateIso: '2026-10-12',
          expectedModel: 'A320NEO',
          expectedAta: '21',
          expectedDescSubstring: 'Pack flow control valve',
        ),
        (
          text:
              'SUNEXPRESS LINE MAINTENANCE\nTAIL NO: TC-SEY\nMODEL: B737-800\nATA: 24-21\nDATE: 2026-09-18\nTLB: TLB-44192\nSTATION: AYT\nTASK DESCRIPTION: IDG oil level check and filter servicing.',
          expectedReg: 'TC-SEY',
          expectedDateIso: '2026-09-18',
          expectedModel: 'B737-800',
          expectedAta: '24',
          expectedDescSubstring: 'IDG oil level check',
        ),
        (
          text:
              'MRO ROUTINE CARD\nA/C REG: TC-LJA\nA/C TYPE: B777-300ER\nATA: 29-11-00\nDATE: 03/08/2026\nREF NO: NRC-2026-554\nLOC: IST\nSUBJECT: Main hydraulic system reservoir pressurization functional check.',
          expectedReg: 'TC-LJA',
          expectedDateIso: '2026-08-03',
          expectedModel: 'B777-300ER',
          expectedAta: '29',
          expectedDescSubstring: 'Main hydraulic system',
        ),
        (
          text:
              'WORK PACKAGE ITEM\nREGISTRATION: TC-JRO\nTYPE: A321-231\nATA: 27-31\nDATE: 15.07.2026\nWO: WO-77123\nWORK PERFORMED: Elevator actuator rigging and visual inspection.',
          expectedReg: 'TC-JRO',
          expectedDateIso: '2026-07-15',
          expectedModel: 'A321-231',
          expectedAta: '27',
          expectedDescSubstring: 'Elevator actuator rigging',
        ),
        (
          text:
              'LINE MAINT LOG\nA/C REG: TC-JHK\nA/C TYPE: B737-800\nATA: 52-11\nDATE: 22/06/2026\nTASK CARD: TC-52110\nACTION TAKEN: Forward passenger door seal inspection and lubrication.',
          expectedReg: 'TC-JHK',
          expectedDateIso: '2026-06-22',
          expectedModel: 'B737-800',
          expectedAta: '52',
          expectedDescSubstring: 'Forward passenger door',
        ),
        (
          text:
              'TECH LOG ENTRY\nREG: TC-LLB\nMODEL: B787-9\nATA: 71-00\nDATE: 01.05.2026\nTLB NO: TLB-90012\nDEFECT DESCRIPTION: Powerplant cowling latch tension check and adjustment.',
          expectedReg: 'TC-LLB',
          expectedDateIso: '2026-05-01',
          expectedModel: 'B787-9',
          expectedAta: '71',
          expectedDescSubstring: 'Powerplant cowling latch',
        ),
        (
          text:
              'COMPONENT R/I CARD\nA/C REG: TC-JNC\nA/C TYPE: A330-300\nATA: 34-12\nDATE: 19/04/2026\nWO: WO-34019\nTASK DESCRIPTION: Pitot probe heating resistance test per AMM 34-12-00.',
          expectedReg: 'TC-JNC',
          expectedDateIso: '2026-04-19',
          expectedModel: 'A330-300',
          expectedAta: '34',
          expectedDescSubstring: 'Pitot probe heating',
        ),
        (
          text:
              'BASE MAINTENANCE CARD\nREG: TC-JTP\nTYPE: A321NEO\nATA: 36-11\nDATE: 11.03.2026\nREF: WO-36118\nDESCRIPTION: Engine bleed air precooler control valve operational test.',
          expectedReg: 'TC-JTP',
          expectedDateIso: '2026-03-11',
          expectedModel: 'A321NEO',
          expectedAta: '36',
          expectedDescSubstring: 'Engine bleed air precooler',
        ),
        (
          text:
              'AVIONICS TASK CARD\nA/C REG: TC-CRG\nA/C TYPE: B737-8MAX\nATA: 23-11\nDATE: 28/02/2026\nWO NO: WO-23110\nTASK DESCRIPTION: HF transceiver functional test and antenna coupler check.',
          expectedReg: 'TC-CRG',
          expectedDateIso: '2026-02-28',
          expectedModel: 'B737-8MAX',
          expectedAta: '23',
          expectedDescSubstring: 'HF transceiver functional',
        ),
        (
          text:
              'HANGAR WORK CARD\nREG: TC-JIZ\nMODEL: A320-214\nATA: 28-21\nDATE: 14.01.2026\nWO: WO-28214\nTASK DESCRIPTION: Fuel boost pump removal and installation.',
          expectedReg: 'TC-JIZ',
          expectedDateIso: '2026-01-14',
          expectedModel: 'A320-214',
          expectedAta: '28',
          expectedDescSubstring: 'Fuel boost pump',
        ),
        (
          text:
              'ENGINE SHOP CARD\nA/C REG: TC-LSA\nA/C TYPE: A321NEO\nATA: 72-00\nDATE: 05/11/2025\nREF NO: WO-72005\nSUBJECT: Fan blade visual inspection and lubrication.',
          expectedReg: 'TC-LSA',
          expectedDateIso: '2025-11-05',
          expectedModel: 'A321NEO',
          expectedAta: '72',
          expectedDescSubstring: 'Fan blade visual',
        ),
        (
          text:
              'CABIN MAINT CARD\nREG: TC-JOG\nTYPE: A330-200\nATA: 25-21\nDATE: 20.10.2025\nWO: WO-25210\nWORK PERFORMED: Passenger seat actuator replacement and test.',
          expectedReg: 'TC-JOG',
          expectedDateIso: '2025-10-20',
          expectedModel: 'A330-200',
          expectedAta: '25',
          expectedDescSubstring: 'Passenger seat actuator',
        ),
        (
          text:
              'APU SERVICE CARD\nA/C REG: TC-JVB\nA/C TYPE: B737-800\nATA: 49-11\nDATE: 09/09/2025\nWO NO: WO-49119\nTASK DESCRIPTION: APU starter motor brush wear inspection.',
          expectedReg: 'TC-JVB',
          expectedDateIso: '2025-09-09',
          expectedModel: 'B737-800',
          expectedAta: '49',
          expectedDescSubstring: 'APU starter motor',
        ),
        (
          text:
              'OXYGEN SYSTEM CARD\nREG: TC-SNU\nMODEL: B737-800\nATA: 35-11\nDATE: 17.08.2025\nTLB: TLB-35117\nDESCRIPTION: Crew oxygen cylinder pressure check and servicing.',
          expectedReg: 'TC-SNU',
          expectedDateIso: '2025-08-17',
          expectedModel: 'B737-800',
          expectedAta: '35',
          expectedDescSubstring: 'Crew oxygen cylinder',
        ),
        (
          text:
              'FIRE PROTECTION CARD\nA/C REG: TC-LNC\nA/C TYPE: A330-300\nATA: 26-12\nDATE: 04/07/2025\nWO: WO-26124\nTASK DESCRIPTION: Cargo smoke detector functional test.',
          expectedReg: 'TC-LNC',
          expectedDateIso: '2025-07-04',
          expectedModel: 'A330-300',
          expectedAta: '26',
          expectedDescSubstring: 'Cargo smoke detector',
        ),
        (
          text:
              'ICE & RAIN PROTECTION\nREG: TC-JPP\nTYPE: A320-232\nATA: 30-21\nDATE: 12.06.2025\nWO: WO-30212\nWORK PERFORMED: Engine air intake cowl anti-ice valve inspection.',
          expectedReg: 'TC-JPP',
          expectedDateIso: '2025-06-12',
          expectedModel: 'A320-232',
          expectedAta: '30',
          expectedDescSubstring: 'Engine air intake cowl',
        ),
        (
          text:
              'LIGHTING INSPECTION\nA/C REG: TC-NBO\nA/C TYPE: A320NEO\nATA: 33-41\nDATE: 25/05/2025\nWO NO: WO-33415\nTASK DESCRIPTION: Landing light lamp replacement and operational check.',
          expectedReg: 'TC-NBO',
          expectedDateIso: '2025-05-25',
          expectedModel: 'A320NEO',
          expectedAta: '33',
          expectedDescSubstring: 'Landing light lamp',
        ),
        (
          text:
              'WATER/WASTE CARD\nREG: TC-SEZ\nMODEL: B737-800\nATA: 38-11\nDATE: 30.04.2025\nTLB: TLB-38110\nDESCRIPTION: Potable water system sterilization and filter change.',
          expectedReg: 'TC-SEZ',
          expectedDateIso: '2025-04-30',
          expectedModel: 'B737-800',
          expectedAta: '38',
          expectedDescSubstring: 'Potable water system',
        ),
        (
          text:
              'IGNITION SYSTEM CARD\nA/C REG: TC-JJN\nA/C TYPE: B777-300ER\nATA: 74-11\nDATE: 15/03/2025\nWO: WO-74115\nTASK DESCRIPTION: Ignition exciter box replacement and test per AMM 74-11-00.',
          expectedReg: 'TC-JJN',
          expectedDateIso: '2025-03-15',
          expectedModel: 'B777-300ER',
          expectedAta: '74',
          expectedDescSubstring: 'Ignition exciter box',
        ),
      ];

      int regHits = 0;
      int dateHits = 0;
      int modelHits = 0;
      int ataHits = 0;
      int descHits = 0;

      for (final s in samples) {
        final res = extractor.extract(s.text);
        if (res.acReg.value == s.expectedReg) regHits++;
        if (res.date.value != null &&
            res.date.value!.toIso8601String().startsWith(s.expectedDateIso)) {
          dateHits++;
        }
        if (res.acModel.value == s.expectedModel) modelHits++;
        if (res.ataCode.value == s.expectedAta) ataHits++;
        if (res.description.value != null &&
            res.description.value!.contains(s.expectedDescSubstring)) {
          descHits++;
        }
      }

      expect(regHits / samples.length, greaterThanOrEqualTo(0.90));
      expect(dateHits / samples.length, greaterThanOrEqualTo(0.90));
      expect(modelHits / samples.length, greaterThanOrEqualTo(0.85));
      expect(ataHits / samples.length, greaterThanOrEqualTo(0.70));
      expect(descHits / samples.length, greaterThanOrEqualTo(0.70));

      // 5 Adet Bozuk / Okunamayan Metin Testi: Yanlış doldurma oranı <%5 (Hiçbir uydurma değer yazılmamalı)
      final unreadableSamples = [
        '### @@@ !!! BLURRY PHOTO NO TEXT',
        '123 456 789 RANDOM NUMBERS ONLY',
        'STAMP LOGBOOK EMPTY SCAN PAGE',
        'UNREADABLE HANDWRITING --- ...',
        'COFFEE STAIN ON PAPER',
      ];
      int falseFills = 0;
      for (final bad in unreadableSamples) {
        final r = extractor.extract(bad);
        if (r.acReg.shouldAutoFill) falseFills++;
        if (r.acModel.shouldAutoFill) falseFills++;
        if (r.ataCode.shouldAutoFill) falseFills++;
        if (r.date.shouldAutoFill) falseFills++;
      }
      expect(falseFills, 0);
    });
  });
}

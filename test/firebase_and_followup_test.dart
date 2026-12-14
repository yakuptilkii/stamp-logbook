import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:logbook/core/utils/followup_search_engine.dart';
import 'package:logbook/data/repositories/logbook_repository.dart';
import 'package:logbook/data/services/backup_service.dart';
import 'package:logbook/data/services/catalog_loader_service.dart';
import 'package:logbook/data/services/database_service.dart';
import 'package:logbook/data/services/document_profile_registry.dart';
import 'package:logbook/data/services/excel_export_service.dart';
import 'package:logbook/data/services/firebase_ai_scan_service.dart';
import 'package:logbook/data/services/followup_notification_service.dart';
import 'package:logbook/data/services/pdf_export_service.dart';
import 'package:logbook/data/services/photo_service.dart';
import 'package:logbook/data/services/task_card_extractor.dart';
import 'package:logbook/domain/models/experience_models.dart';
import 'package:logbook/domain/models/followup_models.dart';
import 'package:logbook/l10n/app_localizations.dart';
import 'package:logbook/ui/view_models/app_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late DatabaseService dbService;
  late PhotoService photoService;
  late BackupService backupService;
  late CatalogLoaderService catalogLoader;
  late LogbookRepository repository;
  late AppViewModel viewModel;

  setUp(() async {
    DatabaseService.ensureFfiInitialized();
    await DocumentProfileRegistry.ensureLoaded();
    tempDir = Directory.systemTemp.createTempSync('stamp_fb_followup_test_');
    final dbPath = '${tempDir.path}${Platform.pathSeparator}test_stamp.db';
    dbService = DatabaseService(customPath: dbPath);
    photoService = PhotoService(customBaseDir: tempDir.path);
    backupService = BackupService(dbService, photoService);
    catalogLoader = CatalogLoaderService(dbService);
    repository = LogbookRepository(dbService);

    final b1Json =
        File('assets/catalogs/catalog_b1_v1.json').readAsStringSync();
    final b2Json =
        File('assets/catalogs/catalog_b2_v0.json').readAsStringSync();
    final ataJson =
        File('assets/catalogs/ata_chapters.json').readAsStringSync();
    await catalogLoader.loadCatalogFromJsonString(b1Json);
    await catalogLoader.loadCatalogFromJsonString(b2Json);
    await catalogLoader.loadAtaChaptersFromJsonString(ataJson);

    viewModel = AppViewModel(
      repository: repository,
      catalogLoader: catalogLoader,
      excelService: ExcelExportService(),
      pdfService: PdfExportService(),
      photoService: photoService,
      backupService: backupService,
      aiScanService: FirebaseAiScanService(
        repository,
        initialConfig: const AiScanRemoteConfig(
          aiScanEnabled: true,
          aiDailyLimit: 10,
          aiProDailyLimit: 50,
        ),
      ),
      notificationService: FollowUpNotificationService(testMode: true),
    );
    await viewModel.initialize();
    await viewModel.selectCategoryAndCompleteOnboarding('B1');
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Follow-Up Faz 1 & 2: Veri Katmanı, Yedekleme ve Not CRUD', () {
    test(
        'Faz 1: 1.000 test notu oluşturulur, .zip yedeği alınır ve geri yüklendiğinde tüm notlar ve bağlantılar korunur',
        () async {
      // Önce bir Experience kaydı ekle (v3->v4 uyumu ve bağlantı testi için)
      final expItem = await viewModel.saveNewExperienceItem(
        ataCode: '21',
        description: 'Pack 1 flow control valve replacement',
        tarih: DateTime(2026, 11, 10),
        acModel: 'A320',
        acReg: 'TC-JNA',
        location: 'IST',
        refNo: 'WO-1001',
        durationHours: 2.0,
        supervisorNameOrId: 'Ahmet Usta',
        isNewSupervisorName: true,
        notes: 'Test note',
        source: ExperienceSource.manual,
        photoPaths: const [],
      );

      final db = await dbService.database;
      final nowIso = DateTime(2026, 11, 14).toIso8601String();
      await db.transaction((txn) async {
        for (var i = 1; i <= 1000; i++) {
          final id = 'fnote_bulk_$i';
          final ata = (i % 2 == 0) ? '21' : '36';
          final ac = (i % 3 == 0) ? 'A330' : 'A320';
          final status = (i % 4 == 0) ? 'resolved' : 'open';
          await txn.insert('followup_notes', {
            'id': id,
            'title': 'Bulk Fault Note #$i',
            'note_type': 'fault',
            'status': status,
            'fault_messages_json': '["AIR PACK ${(i % 2) + 1} FAULT"]',
            'ata_chapter': ata,
            'ac_type': ac,
            'registration': 'TC-J${(i % 90) + 10}',
            'station': 'IST',
            'date': nowIso,
            'symptom': 'Pack trip warning #$i',
            'cause': 'Valve sensor drift',
            'solution': 'Sensor replaced per AMM 21-51-51',
            'references_json': '[{"type":"AMM","number":"21-51-51"}]',
            'parts_json': '[]',
            'tags_json': '["ECAM"]',
            'follow_up_date': null,
            'is_pinned': i == 1 ? 1 : 0,
            'created_at': nowIso,
            'updated_at': nowIso,
          });
        }
        await txn.insert('followup_links', {
          'id': 'flink_1',
          'note_id': 'fnote_bulk_1',
          'target_type': 'experience_item',
          'target_id': expItem.id,
          'target_label': 'Experience #1',
        });
      });

      await viewModel.refreshAllData();
      expect(viewModel.followUpNotes.length, 1000);
      expect(viewModel.experienceItems.length, 1);

      final zipFile = await backupService.createBackupZip(
        includePhotos: false,
        outputDir: tempDir,
      );
      final zipBytes = await zipFile.readAsBytes();

      // Veritabanını sıfırla ve yedekten geri yükle
      await db.delete('followup_notes');
      await db.delete('experience_items');
      await viewModel.refreshAllData();
      expect(viewModel.followUpNotes, isEmpty);

      await viewModel.restoreBackup(zipBytes);
      expect(viewModel.followUpNotes.length, 1000);
      expect(viewModel.experienceItems.length, 1);

      final linkedNotes = await viewModel.getLinkedFollowUpNotes(
        targetType: FollowUpLinkTargetType.experienceItem,
        targetId: expItem.id,
      );
      expect(linkedNotes.length, 1);
      expect(linkedNotes.first.id, 'fnote_bulk_1');
    });

    test(
        'Faz 2: Hızlı not, Detaylı not, otomatik taslak ve Sil + Geri al çalışır',
        () async {
      // Otomatik taslak kaydı ve geri yükleme
      const draft = FollowUpDraftModel(
        title: 'Taslak Bleed Valve',
        faultMessage: 'AIR ENG 1 BLEED FAULT',
        ataChapter: '36',
        aircraftType: 'A320',
        quickNote: 'Basınç dalgalanması var',
      );
      await repository.saveFollowUpDraft(draft);
      final loadedDraft = await repository.getFollowUpDraft();
      expect(loadedDraft, isNotNull);
      expect(loadedDraft!.title, 'Taslak Bleed Valve');
      expect(loadedDraft.quickNote, 'Basınç dalgalanması var');

      // Not kaydı
      final saved = await viewModel.saveFollowUpNote(
        title: 'Sol pack soğutma arızası',
        type: FollowUpNoteType.fault,
        status: FollowUpStatus.open,
        faultMessage: 'AIR PACK 1 FAULT',
        ataChapter: '21',
        aircraftType: 'A320',
        registration: 'TC-JNA',
        station: 'IST',
        occurredDate: DateTime(2026, 11, 14),
        symptom: 'Kabin soğutması yetersiz',
        cause: 'Pack flow valve arızalı',
        solution: 'Valf değiştirildi, BITE test OK.\nİkinci satır detay.',
        references: const [
          FollowUpReferenceItem(
            type: FollowUpReferenceType.amm,
            number: '21-51-51',
          ),
        ],
        parts: const [
          FollowUpPartItem(
            pn: '3291578-4',
            snOff: 'SN100',
            snOn: 'SN200',
            action: FollowUpPartAction.removed,
          ),
        ],
        tags: const ['ECAM', 'Tekrarlayan'],
        photoPaths: const [],
        links: const [],
        followUpDate: DateTime(2026, 11, 16),
        pinned: true,
      );

      // Kayıttan sonra taslak temizlenmiş olmalı
      expect(await repository.getFollowUpDraft(), isNull);
      expect(saved.solutionFirstLine, 'Valf değiştirildi, BITE test OK.');

      // Zaman çizelgesi güncellemesi ekle
      final updated = await viewModel.addFollowUpTimelineUpdate(
        noteId: saved.id,
        text: '3 uçuş sonra tekrar kontrol edildi, arıza yok.',
        newStatus: FollowUpStatus.watching,
      );
      expect(updated!.status, FollowUpStatus.watching);
      expect(updated.timeline.length, 2);
      expect(
        updated.timeline.last.text,
        '3 uçuş sonra tekrar kontrol edildi, arıza yok.',
      );

      // Sil ve Geri al
      final snap = await viewModel.deleteFollowUpNote(saved.id);
      expect(snap, isNotNull);
      expect(viewModel.followUpNotes, isEmpty);

      await viewModel.undoDeleteFollowUpNote(snap!);
      expect(viewModel.followUpNotes.length, 1);
      expect(viewModel.followUpNotes.first.timeline.length, 2);
    });
  });

  group('Follow-Up Faz 3 & 4: Filtreleme, Gruplama ve Arama Motoru', () {
    test(
        'Faz 3: 1.000 not üzerinde "ATA 21 veya 36, A330, Açık" filtresi < 1 saniyede doğru sonuç verir ve 5 gruplama modu boş grupları gizler',
        () async {
      final notes = <FollowUpNoteModel>[];
      final now = DateTime(2026, 11, 14);
      for (var i = 1; i <= 1000; i++) {
        final ata = switch (i % 3) {
          0 => '21',
          1 => '36',
          _ => '29',
        };
        final ac = (i % 2 == 0) ? 'A330' : 'B737';
        final st = (i % 5 == 0) ? FollowUpStatus.resolved : FollowUpStatus.open;
        notes.add(
          FollowUpNoteModel(
            id: 'n_$i',
            title: 'Note $i',
            type: FollowUpNoteType.fault,
            status: st,
            faultMessage: 'FAULT $i',
            ataChapter: ata,
            aircraftType: ac,
            registration: 'TC-JNA',
            station: 'IST',
            occurredDate: now,
            symptom: 'Symptom $i',
            cause: '',
            solution: i % 2 == 0 ? 'Solved' : '',
            references: const [],
            parts: const [],
            tags: const ['ECAM'],
            photos: const [],
            timeline: const [],
            links: const [],
            followUpDate: null,
            pinned: false,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      final filter = const FollowUpFilterState(
        ataChapters: {'21', '36'},
        aircraftTypes: {'A330'},
        statuses: {FollowUpStatus.open},
      );

      final sw = Stopwatch()..start();
      final matched = notes.where((n) => filter.matches(n)).toList();
      sw.stop();

      expect(sw.elapsedMilliseconds, lessThan(1000));
      expect(matched.isNotEmpty, isTrue);
      for (final m in matched) {
        expect({'21', '36'}.contains(m.ataChapter), isTrue);
        expect(m.aircraftType, 'A330');
        expect(m.status, FollowUpStatus.open);
      }

      // Veritabanına 2 not ekleyip 5 gruplama modunu doğrula (boş gruplar gizlenir)
      await viewModel.saveFollowUpNote(
        title: 'Pack 1 arızası',
        type: FollowUpNoteType.fault,
        status: FollowUpStatus.open,
        faultMessage: 'AIR PACK 1 FAULT',
        ataChapter: '21',
        aircraftType: 'A320',
        registration: 'TC-JNA',
        station: 'IST',
        occurredDate: DateTime(2026, 11, 14),
        symptom: '',
        cause: '',
        solution: '',
        references: const [],
        parts: const [],
        tags: const ['ECAM'],
        photoPaths: const [],
        links: const [],
        pinned: false,
      );

      for (final mode in FollowUpGroupingMode.values) {
        await viewModel.setFollowUpGroupingMode(mode);
        final folders = viewModel.buildFollowUpGroups();
        expect(folders.length, 1);
        expect(folders.first.noteCount, 1);
      }
    });

    test(
        'Faz 4: Türkçe karakter duyarsız, kod/parça normalize, önek, tam ifade, yazım hatası önerisi ve 1.000 notta < 200 ms hız',
        () {
      final now = DateTime(2026, 11, 14);
      final sampleNotes = <FollowUpNoteModel>[
        FollowUpNoteModel(
          id: 's1',
          title: 'Sol pack soğutma yetersizliği',
          type: FollowUpNoteType.fault,
          status: FollowUpStatus.open,
          faultMessage: 'AIR PACK 1 FAULT',
          ataChapter: '21',
          aircraftType: 'A320',
          registration: 'TC-JNA',
          station: 'IST',
          occurredDate: now,
          symptom: 'Hydraulic bleed pressure fluctuation',
          cause: 'Valve sticking',
          solution: 'Replaced per AMM 21-51-51',
          references: const [
            FollowUpReferenceItem(
              type: FollowUpReferenceType.amm,
              number: '21-51-51',
            ),
          ],
          parts: const [
            FollowUpPartItem(
              pn: '3291578-4',
              snOff: '11',
              snOn: '22',
              action: FollowUpPartAction.removed,
            ),
          ],
          tags: const ['ECAM', 'BITE'],
          photos: const [],
          timeline: const [],
          links: const [],
          followUpDate: null,
          pinned: false,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      // 1. Türkçe karakter duyarsız: "sogutma" -> "soğutma"
      final r1 = FollowUpSearchEngine.search(sampleNotes, 'sogutma');
      expect(r1.hits.length, 1);
      expect(r1.hits.first.note.id, 's1');

      // 2. Kod normalizasyonu: "215151" -> "AMM 21-51-51"
      final r2 = FollowUpSearchEngine.search(sampleNotes, '215151');
      expect(r2.hits.length, 1);

      // 3. Parça numarası normalizasyonu: "3291578 4" -> "P/N 3291578-4"
      final r3 = FollowUpSearchEngine.search(sampleNotes, '3291578 4');
      expect(r3.hits.length, 1);

      // 4. Önek eşleşmesi: "hydr" -> "hydraulic"
      final r4 = FollowUpSearchEngine.search(sampleNotes, 'hydr');
      expect(r4.hits.length, 1);

      // 5. Tırnak içi tam ifade: '"AIR PACK 1 FAULT"'
      final r5 =
          FollowUpSearchEngine.search(sampleNotes, '"AIR PACK 1 FAULT"');
      expect(r5.hits.length, 1);

      // 6. Tek harf yazım hatası: "bleeed" -> "Bunu mu demek istedin: bleed"
      final r6 = FollowUpSearchEngine.search(sampleNotes, 'bleeed');
      expect(r6.hits, isEmpty);
      expect(r6.didYouMean, 'bleed');

      // 7. Benzer not tespiti
      final similar = FollowUpSearchEngine.findSimilarNotes(
        allNotes: sampleNotes,
        title: 'Pack soğutma sorunu',
        faultMessage: 'AIR PACK 1 FAULT',
      );
      expect(similar.length, 1);

      // 8. 1.000 notta tuş başına arama süresi < 200 ms
      final thousand = List.generate(
        1000,
        (i) => sampleNotes.first.copyWith(
          id: 'perf_$i',
          title: 'Note $i Sol pack soğutma',
        ),
      );
      final sw = Stopwatch()..start();
      final perfRes = FollowUpSearchEngine.search(thousand, 'sogutma 215151');
      sw.stop();
      expect(perfRes.hits.length, 1000);
      expect(sw.elapsedMilliseconds, lessThan(200));
    });
  });

  group('Follow-Up Faz 5 & 6: Hatırlatmalar, Çıktı, Gizlilik ve Dil', () {
    test(
        'Faz 5: Takip tarihi bildirimi kurulur, "3 gün ertele" tarihi 3 gün ileri alır ve yeniden başlatmada bildirimler senkronize edilir',
        () async {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final note = await viewModel.saveFollowUpNote(
        title: 'IDG yağ seviyesi takibi',
        type: FollowUpNoteType.fault,
        status: FollowUpStatus.watching,
        faultMessage: 'ELEC IDG 1 OIL LO PR',
        ataChapter: '24',
        aircraftType: 'A320',
        registration: 'TC-JNA',
        station: 'IST',
        occurredDate: DateTime.now(),
        symptom: 'Yağ seviyesi alt limite yakın',
        cause: '',
        solution: '',
        references: const [],
        parts: const [],
        tags: const [],
        photoPaths: const [],
        links: const [],
        followUpDate: tomorrow,
        pinned: false,
      );

      expect(
        viewModel.notificationService.scheduledForTest.containsKey(note.id),
        isTrue,
      );

      // "3 gün ertele" aksiyonu
      await viewModel.notificationService.handleAction(
        noteId: note.id,
        actionId: FollowUpNotificationService.actionSnooze3Days,
      );

      final snoozed = await repository.getFollowUpNoteById(note.id);
      expect(snoozed, isNotNull);
      final expectedDate = DateTime(
        tomorrow.year,
        tomorrow.month,
        tomorrow.day,
      ).add(const Duration(days: 3));
      expect(snoozed!.followUpDate, expectedDate);

      // Yeniden başlatma simülasyonu
      viewModel.notificationService.scheduledForTest.clear();
      await viewModel.notificationService.syncAllScheduledReminders(
        viewModel.followUpNotes,
      );
      expect(
        viewModel.notificationService.scheduledForTest.containsKey(note.id),
        isTrue,
      );

      // "Çözüldü" aksiyonu bildirimi iptal eder
      await viewModel.notificationService.handleAction(
        noteId: note.id,
        actionId: FollowUpNotificationService.actionResolved,
      );
      final resolved = await repository.getFollowUpNoteById(note.id);
      expect(resolved!.status, FollowUpStatus.resolved);
      expect(
        viewModel.notificationService.scheduledForTest.containsKey(note.id),
        isFalse,
      );
    });

    test(
        'Faz 6: 50 not PDF ve Excel olarak dışa aktarılır, "Tescilleri gizle" seçildiğinde TC-JNA hiçbir çıktıda yer almaz ve İngilizce dil tamdır',
        () async {
      final now = DateTime(2026, 11, 14);
      final notes50 = List.generate(
        50,
        (i) => FollowUpNoteModel(
          id: 'exp_$i',
          title: 'TC-JNA Pack Fault #$i',
          type: FollowUpNoteType.fault,
          status: FollowUpStatus.open,
          faultMessage: 'AIR PACK 1 FAULT',
          ataChapter: '21',
          aircraftType: 'A320',
          registration: 'TC-JNA',
          station: 'IST',
          occurredDate: now,
          symptom: 'Observed on TC-JNA during transit check',
          cause: 'Sensor',
          solution: 'Replaced valve on TC-JNA',
          references: const [],
          parts: const [],
          tags: const ['ECAM'],
          photos: const [],
          timeline: const [],
          links: const [],
          followUpDate: null,
          pinned: false,
          createdAt: now,
          updatedAt: now,
        ),
      );

      // Metin paylaşımında tescil gizleme
      final textHidden = PdfExportService.formatFollowUpNoteText(
        notes50.first,
        hideRegistrations: true,
      );
      expect(textHidden.contains('TC-JNA'), isFalse);

      // 50 notluk PDF çıktısı
      final pdfRes = await viewModel.pdfService.exportFollowUpListPdf(
        notes: notes50,
        hideRegistrations: true,
      );
      expect(pdfRes.bytes.length, greaterThan(1000));

      // 50 notluk Excel çıktısı (Tesciller gizli)
      final excelRes = await viewModel.excelService.exportFollowUpNotesExcel(
        notes: notes50,
        hideRegistrations: true,
      );
      final archive = ZipDecoder().decodeBytes(excelRes.bytes);
      final sharedStringsFile = archive.findFile('xl/sharedStrings.xml');
      expect(sharedStringsFile, isNotNull);
      final sharedXml = utf8.decode(sharedStringsFile!.content as List<int>);
      expect(sharedXml.contains('TC-JNA'), isFalse);

      // İngilizce dil kontrolü
      const en = AppStrings('en');
      expect(en.moduleFollowUpDesc, 'Your faults and solutions');
      expect(en.followUpStatusOpen, 'Open');
      expect(en.followUpStatusWatching, 'Watching');
      expect(en.followUpStatusResolved, 'Resolved');
      expect(en.aiScanTitle, 'Scan with AI');
    });
  });

  group('Firebase AI Scan Faz 3–7: Yetki Kapısı, Şema ve Hibrit Doğrulama', () {
    test(
        'Faz 3 & 7: Günlük 10 tarama kotası, 11. denemede kota mesajı, kullanıcı onayı kapısı ve düzeltilen alan adı sayacı',
        () async {
      final aiService = viewModel.aiScanService;

      // İlk 10 tarama hakkı açık
      for (var i = 1; i <= 10; i++) {
        final ent = await aiService.checkEntitlement();
        expect(ent.canScanNow, isTrue);
        expect(ent.remainingToday, 11 - i);
        await aiService.incrementDailyScanCount();
      }

      // 11. denemede kota mesajı döner
      final ent11 = await aiService.checkEntitlement();
      expect(ent11.canScanNow, isFalse);
      expect(ent11.remainingToday, 0);
      expect(
        ent11.blockReasonMessage,
        'Günlük AI tarama hakkın doldu. Hızlı tarama ile devam edebilirsin.',
      );

      // İzin verilmeden scanWithAi çağrılırsa görsel gönderilmez
      await aiService.setUserConsent(false);
      final noConsentRes = await aiService.scanWithAi(
        imagePath: 'non_existent.jpg',
        context: viewModel.buildExtractionContext(),
      );
      expect(noConsentRes.errorType, AiScanErrorType.noConsent);

      // Düzeltilen alan adı sayacı (yalnızca alan adı kaydedilir, içerik kaydedilmez)
      await aiService.recordCorrectedFieldNames(['ata', 'registration', 'ata']);
      final counts = await aiService.getCorrectedFieldCounts();
      expect(counts['ata'], 2);
      expect(counts['registration'], 1);
    });

    test(
        'Faz 4 & 6: ATL-02 (yalnızca 2. madde), ATL-03 (2 madde), ATL-04 (0 madde: NIL/SAME ITEM), kişi adı reddi ve ML Kit çapraz doğrulama',
        () {
      final extContext = ExtractionContext(
        validAtaChapters: {'21', '29', '32', '36'},
        knownRegistrations: {'TC-JNA'},
        knownAcTypes: {'A320'},
        knownLocations: {'IST'},
      );

      // ATL-02: 1. madde NIL, 2. madde dolu -> yalnızca 1 madde dönmeli
      final atl02Json = jsonEncode({
        'documentType': 'ATL',
        'registration': 'TC-JNA',
        'acType': 'A320',
        'items': [
          {
            'itemNumber': 1,
            'isNilOrEmpty': true,
            'isSameItem': false,
            'ata': null,
            'date': '2026-11-14',
            'station': 'IST',
            'recordRef': 'ATL 1001',
            'description': 'NIL',
            'durationHours': null,
            'approverStamp': null,
            'isHandwritten': false,
            'confidence': 'high',
          },
          {
            'itemNumber': 2,
            'isNilOrEmpty': false,
            'isSameItem': false,
            'ata': '32',
            'date': '2026-11-14',
            'station': 'IST',
            'recordRef': 'ATL 1001 / ITEM 2',
            'description': 'NO.2 MAIN WHEEL REPLACED',
            'durationHours': 1.5,
            'approverStamp': 'AHMET YILMAZ', // Kişi adı -> reddedilmeli!
            'isHandwritten': true,
            'confidence': 'high',
          },
        ],
      });

      final atl02Res = FirebaseAiScanService.parseAndValidateAiResponse(
        rawJsonText: atl02Json,
        context: extContext,
      );
      expect(atl02Res.documentType, ScanDocumentType.atl);
      expect(atl02Res.items.length, 1);
      expect(atl02Res.items.first.ataCode.value, '32');
      expect(
        atl02Res.items.first.description.value,
        'NO.2 MAIN WHEEL REPLACED',
      );
      // Kişi adı "AHMET YILMAZ" mühür alanına yazılmaz
      expect(atl02Res.items.first.approverStamp.value, isNull);
      // Rapor 4 Böl. 5: Yüksek güvenli AI okuması doğrudan otomatik doldurulur (gereksiz kontrol uyarısı yok)
      expect(atl02Res.items.first.description.shouldAutoFill, isTrue);
      expect(atl02Res.items.first.description.requiresReview, isFalse);

      // ATL-03: İki geçerli madde -> 2 madde döner
      final atl03Json = jsonEncode({
        'documentType': 'ATL',
        'registration': 'TC-JNA',
        'acType': 'A320',
        'items': [
          {
            'itemNumber': 1,
            'isNilOrEmpty': false,
            'isSameItem': false,
            'ata': '21',
            'date': '2026-11-14',
            'station': 'IST',
            'recordRef': 'ATL 2002 / ITEM 1',
            'description': 'PACK 1 VALVE BITE TEST PERFORMED',
            'durationHours': 1.0,
            'approverStamp': 'TK-4821',
            'isHandwritten': false,
            'confidence': 'high',
          },
          {
            'itemNumber': 2,
            'isNilOrEmpty': false,
            'isSameItem': false,
            'ata': '29',
            'date': '2026-11-14',
            'station': 'IST',
            'recordRef': 'ATL 2002 / ITEM 2',
            'description': 'GREEN HYD RESERVOIR SERVICED',
            'durationHours': 0.5,
            'approverStamp': 'TK-4821',
            'isHandwritten': false,
            'confidence': 'high',
          },
        ],
      });
      final atl03Res = FirebaseAiScanService.parseAndValidateAiResponse(
        rawJsonText: atl03Json,
        context: extContext,
      );
      expect(atl03Res.items.length, 2);
      expect(atl03Res.items.first.approverStamp.value, 'TK-4821');

      // ATL-04: 1. madde NO DEFECTS, 2. madde SAME ITEM -> 0 madde döner
      final atl04Json = jsonEncode({
        'documentType': 'ATL',
        'registration': 'TC-JNA',
        'acType': 'A320',
        'items': [
          {
            'itemNumber': 1,
            'isNilOrEmpty': true,
            'isSameItem': false,
            'description': 'NO DEFECTS',
            'isHandwritten': false,
            'confidence': 'high',
          },
          {
            'itemNumber': 2,
            'isNilOrEmpty': false,
            'isSameItem': true,
            'description': 'SAME ITEM',
            'isHandwritten': false,
            'confidence': 'high',
          },
        ],
      });
      final atl04Res = FirebaseAiScanService.parseAndValidateAiResponse(
        rawJsonText: atl04Json,
        context: extContext,
      );
      expect(atl04Res.items, isEmpty);
      expect(atl04Res.ignoredBlockReasons.length, 2);

      // Hibrit doğrulama: ML Kit basılı tescili TC-JNA okuduysa ve AI TC-JNB döndürdüyse Kontrol et olur
      final mlKitCross = const TaskCardExtractionResult(
        rawText: 'A/C REG: TC-JNA',
        acReg: ScannedFieldResult(
          value: 'TC-JNA',
          confidence: 0.92,
          band: FieldConfidenceBand.high,
        ),
      );
      final mismatchJson = jsonEncode({
        'documentType': 'TASK_CARD',
        'registration': 'TC-JNB',
        'acType': 'A320',
        'items': [
          {
            'itemNumber': 1,
            'isNilOrEmpty': false,
            'isSameItem': false,
            'ata': '21',
            'date': '2026-11-14',
            'station': 'IST',
            'recordRef': 'WO-991',
            'description': 'CABIN FILTER REPLACED',
            'isHandwritten': false,
            'confidence': 'high',
          },
        ],
      });
      final mismatchRes = FirebaseAiScanService.parseAndValidateAiResponse(
        rawJsonText: mismatchJson,
        context: extContext,
        mlKitCrossCheck: mlKitCross,
      );
      expect(mismatchRes.primaryItem.acReg.value, 'TC-JNB');
      expect(mismatchRes.primaryItem.acReg.requiresReview, isTrue);

      // Rapor 4 Böl. 5: Yalnızca düşük güven ('low') veya format uyumsuzluğunda uyarı işaretlenir
      final lowConfJson = jsonEncode({
        'documentType': 'TASK_CARD',
        'registration': 'TC JNA!', // Boşluk/ünlem format dışı
        'acType': 'A320',
        'items': [
          {
            'itemNumber': 1,
            'isNilOrEmpty': false,
            'isSameItem': false,
            'ata': '32',
            'date': '2026-11-14',
            'station': 'IST',
            'description': {
              'value': 'MAIN WHEEL CHECKED',
              'confidence': 'low',
            },
          },
        ],
      });
      final lowConfRes = FirebaseAiScanService.parseAndValidateAiResponse(
        rawJsonText: lowConfJson,
        context: extContext,
      );
      expect(lowConfRes.primaryItem.description.shouldAutoFill, isTrue);
      expect(lowConfRes.primaryItem.description.requiresReview, isTrue);
      expect(lowConfRes.primaryItem.acReg.requiresReview, isTrue);
    });

    test(
        'Faz 5: Görsel hazırlama uzun kenarı <= 2000 px yapar ve JPEG baytları üretir',
        () async {
      final largeImg = img.Image(width: 2600, height: 1800);
      img.fill(largeImg, color: img.ColorRgb8(240, 240, 240));
      final imgPath = '${tempDir.path}/large_test.jpg';
      await File(imgPath).writeAsBytes(img.encodeJpg(largeImg, quality: 90));

      final preparedBytes = await FirebaseAiScanService.prepareImageForAiScan(
        imagePath: imgPath,
      );
      expect(preparedBytes, isNotNull);
      final decoded = img.decodeImage(preparedBytes!);
      expect(decoded, isNotNull);
      expect(decoded!.width, lessThanOrEqualTo(2000));
      expect(decoded.height, lessThanOrEqualTo(2000));
    });
  });
}

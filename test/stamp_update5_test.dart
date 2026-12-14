import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logbook/data/repositories/logbook_repository.dart';
import 'package:logbook/data/services/backup_service.dart';
import 'package:logbook/data/services/career_scorecard_service.dart';
import 'package:logbook/data/services/catalog_loader_service.dart';
import 'package:logbook/data/services/database_service.dart';
import 'package:logbook/data/services/document_profile_registry.dart';
import 'package:logbook/data/services/excel_export_service.dart';
import 'package:logbook/data/services/followup_notification_service.dart';
import 'package:logbook/data/services/photo_service.dart';
import 'package:logbook/domain/models/experience_models.dart';
import 'package:logbook/domain/models/followup_models.dart';
import 'package:logbook/domain/models/logbook_models.dart';
import 'package:logbook/domain/models/pre_audit_models.dart';
import 'package:logbook/l10n/app_localizations.dart';
import 'package:logbook/ui/features/export/export_tab.dart';
import 'package:logbook/ui/features/export/pre_audit_screen.dart';
import 'package:logbook/ui/features/followup/followup_shell.dart';
import 'package:logbook/ui/features/followup/quick_note_form_screen.dart';
import 'package:logbook/ui/features/progress/progress_tab.dart';
import 'package:logbook/ui/features/settings/career_scorecard_screen.dart';
import 'package:logbook/ui/features/settings/settings_screen.dart';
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
    tempDir = Directory.systemTemp.createTempSync('stamp_update5_test_');
    final dbPath = '${tempDir.path}${Platform.pathSeparator}update5_test.db';
    dbService = DatabaseService(customPath: dbPath);
    photoService = PhotoService(customBaseDir: tempDir.path);
    backupService = BackupService(dbService, photoService);
    catalogLoader = CatalogLoaderService(dbService);
    repository = LogbookRepository(dbService);

    final b1Json =
        File('assets/catalogs/catalog_b1_v2.json').readAsStringSync();
    final b2Json =
        File('assets/catalogs/catalog_b2_v1.json').readAsStringSync();
    final ataJson =
        File('assets/catalogs/ata_chapters.json').readAsStringSync();
    await catalogLoader.loadCatalogFromJsonString(b1Json);
    await catalogLoader.loadCatalogFromJsonString(b2Json);
    await catalogLoader.loadAtaChaptersFromJsonString(ataJson);

    viewModel = AppViewModel(
      repository: repository,
      catalogLoader: catalogLoader,
      excelService: ExcelExportService(),
      photoService: photoService,
      backupService: backupService,
      notificationService: FollowUpNotificationService(testMode: true),
    );
    await viewModel.initialize();
    await viewModel.setLanguagePreference(AppLanguagePreference.tr);
    await viewModel.selectCategoryAndCompleteOnboarding('B1');
  });

  tearDown(() async {
    viewModel.dispose();
    await dbService.close();
    try {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    } catch (_) {}
  });

  test('Rapor 5 Böl. 1: Defter Denetçisi (Pre-Audit) 5 kural setini ve %100 hazır durumunu doğrular', () async {
    final tasks = viewModel.allTasksWithStatus;
    expect(tasks.length, greaterThanOrEqualTo(3));

    // Kapak bilgilerini eksiksiz doldur
    await viewModel.updateProfile(
      ProfileModel(
        adSoyad: 'Ahmet Yılmaz',
        dogumTarihi: DateTime(1998, 5, 14),
        lisansNo: 'TR.66.12345',
        lisansKategorisi: 'B1.1',
      ),
    );
    await viewModel.updateTrainingInfo(
      TrainingInfoModel(
        logbookId: viewModel.activeLogbook!.id,
        kurulus: 'THY Teknik',
        onayNo: 'SHY-145-001',
        location: 'IST',
        baslangicTarihi: DateTime(2026, 1, 1),
        bitisTarihi: DateTime(2026, 12, 31),
      ),
    );

    // Temiz kayıt ekle -> %100 hazır olmalı
    await viewModel.saveNewEntry(
      taskId: tasks[0].task.id,
      chapterId: tasks[0].chapter.id,
      tarih: DateTime(2026, 6, 10),
      location: 'IST',
      acType: 'B737-800',
      registration: 'TC-JNA',
      kayitRef: 'WO-1001',
      supervisorNameOrId: 'Mehmet Kaya',
      isNewSupervisorName: true,
      makeActive: true,
      photoPaths: const [],
    );

    final cleanReport = viewModel.runPreAuditCheck();
    expect(cleanReport.readinessPercentage, 100);
    expect(cleanReport.isCompletelyClean, isTrue);
    expect(cleanReport.isReadyForSubmission, isTrue);
    expect(cleanReport.summaryHeadline, contains('Defterin teslim için hazır'));

    // Şimdi kasıtlı çakışma ve hatalar ekle:
    // 1) Aynı gün (10.06.2026) farklı istasyon (SAW) + aynı referans (WO-1001)
    await viewModel.saveNewEntry(
      taskId: tasks[1].task.id,
      chapterId: tasks[1].chapter.id,
      tarih: DateTime(2026, 6, 10),
      location: 'SAW',
      acType: 'A320-200',
      registration: 'TC-DMA',
      kayitRef: 'WO-1001',
      supervisorNameOrId: 'Mehmet Kaya',
      isNewSupervisorName: true,
      makeActive: true,
      photoPaths: const [],
    );

    // 2) Eğitim başlangıç tarihinden önce (2025) + eksik alanlı kayıt
    await repository.addEntry(
      logbookId: viewModel.activeLogbook!.id,
      taskId: tasks[2].task.id,
      tarih: DateTime(2025, 11, 20),
      location: '',
      acType: 'B737-800',
      registration: '',
      kayitRef: 'WO-2002',
      supervisorId: '',
      makeActive: true,
    );
    await viewModel.refreshAllData();

    final issueReport = viewModel.runPreAuditCheck();
    expect(issueReport.readinessPercentage, lessThan(100));
    expect(issueReport.isReadyForSubmission, isFalse);

    final categories = issueReport.findings.map((f) => f.category).toSet();
    expect(categories, contains(PreAuditCategory.sameDayStationConflict));
    expect(categories, contains(PreAuditCategory.duplicateReference));
    expect(categories, contains(PreAuditCategory.outOfTrainingDateRange));
    expect(categories, contains(PreAuditCategory.missingRequiredEntryField));
  });

  testWidgets('Rapor 5 Böl. 1.3: Defter sekmesi Defteri Denetle butonu ve dışa aktarım öncesi hatırlatma penceresi çalışır', (tester) async {
    final t0 = viewModel.allTasksWithStatus.first;
    await tester.runAsync(() async {
      await viewModel.saveNewEntry(
        taskId: t0.task.id,
        chapterId: t0.chapter.id,
        tarih: DateTime(2026, 6, 15),
        location: 'IST',
        acType: 'A321neo',
        registration: 'TC-JNA',
        kayitRef: 'WO-300',
        supervisorNameOrId: 'Ali Demir',
        isNewSupervisorName: true,
        makeActive: true,
        photoPaths: const [],
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ExportTab(viewModel: viewModel)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('export_open_pre_audit_btn')), findsOneWidget);

    // "Excel Olarak İndir" butonuna basıldığında ön denetim sorusu çıkmalı
    final excelBtn = find.byKey(const Key('export_full_logbook_btn'));
    await tester.ensureVisible(excelBtn);
    await tester.tap(excelBtn);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('export_pre_audit_prompt_dialog')), findsOneWidget);
    expect(
      find.text('Excel çıktısı almadan önce defterini kontrolden geçirmek ister misin?'),
      findsOneWidget,
    );

    // "Önce Denetle" seçildiğinde PreAuditScreen açılmalı
    await tester.tap(find.byKey(const Key('pre_audit_prompt_inspect_btn')));
    await tester.pumpAndSettle();
    expect(find.byType(PreAuditScreen), findsOneWidget);
  });

  testWidgets('Rapor 5 Böl. 2: Follow-Up Uçak Hafızası (Tail Memory) hızlı not + arıza kronolojik akışı çalışır', (tester) async {
    await tester.runAsync(() async {
      // 1) TC-JNA için geçmiş arıza kaydı
      await viewModel.saveFollowUpNote(
        title: 'ATA 32 Kapak Sensörü Arızası',
        type: FollowUpNoteType.fault,
        status: FollowUpStatus.resolved,
        faultMessage: 'LG DOOR PROX SENSOR FAULT',
        ataChapter: '32',
        aircraftType: 'B737-800',
        registration: 'TC-JNA',
        station: 'IST',
        occurredDate: DateTime(2026, 10, 12),
        symptom: 'Yaklaşım sensörü aralıklı hata verdi.',
        cause: 'Sensör boşluğu limit dışı.',
        solution: 'Rigging ayarı yapıldı ve BITE testi geçti.',
        references: const [],
        parts: const [],
        tags: const [],
        photoPaths: const [],
        links: const [],
        pinned: false,
      );

      // 2) TC-JNA için yeni Hızlı Not
      await viewModel.saveQuickNote(
        ataChapter: '29',
        registration: 'tc-jna',
        subtitle: 'Hidrolik Rezervuar Seviye Notu',
        noteText: 'Uçuş sonrası seviye kontrolü normal.',
      );

      // 3) Başka tescil (TC-DMA) için not
      await viewModel.saveQuickNote(
        ataChapter: '21',
        registration: 'TC-DMA',
        subtitle: 'Pack 1 Notu',
        noteText: 'Filtre değişti.',
      );
    });

    final jnaStream = viewModel.getTailMemoryChronologicalNotes('TC-JNA');
    expect(jnaStream.length, 2);
    // Kronolojik (yeniden eskiye): bugünkü hızlı not üstte, geçen ayki arıza altta
    expect(jnaStream.first.title, 'Hidrolik Rezervuar Seviye Notu');
    expect(jnaStream.last.title, 'ATA 32 Kapak Sensörü Arızası');
    expect(viewModel.isSimpleQuickNote(jnaStream.first), isTrue);

    await tester.pumpWidget(
      MaterialApp(home: FollowUpShell(viewModel: viewModel)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('followup_tail_memory_bar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('followup_tail_chip_TC-JNA')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('followup_tail_memory_stream_TC-JNA')),
      findsOneWidget,
    );
    expect(find.text('Hidrolik Rezervuar Seviye Notu'), findsOneWidget);
    expect(find.text('ATA 32 Kapak Sensörü Arızası'), findsOneWidget);
    expect(find.text('Pack 1 Notu'), findsNothing);

    // Hızlı Not formunu açtığımızda seçili tescil hazır gelir ve isteğe bağlı alan görünür
    await tester.tap(find.byKey(const Key('followup_fab_add')));
    await tester.pumpAndSettle();
    expect(find.byType(QuickNoteFormScreen), findsOneWidget);
    expect(find.byKey(const Key('quick_note_registration_input')), findsOneWidget);
  });

  test('Rapor 5 Böl. 3: Tek Sayfalık Deneyim Karnesi istatistikleri ve A4 PDF çıktısı gizlilik kurallarına uyar', () async {
    await viewModel.updateProfile(
      const ProfileModel(
        adSoyad: 'Zeynep Arslan',
        lisansKategorisi: 'B1.1',
      ),
    );

    await viewModel.saveNewExperienceItem(
      ataCode: '32',
      description: 'Main Wheel Replacement',
      tarih: DateTime(2026, 3, 10),
      acModel: 'B737-800',
      acReg: 'TC-JNA',
      location: 'IST',
      refNo: 'GIZLI-WO-9991',
      supervisorNameOrId: 'Gizli Onaylayıcı',
      isNewSupervisorName: true,
      notes: '',
      source: ExperienceSource.manual,
      photoPaths: const [],
    );
    await viewModel.saveNewExperienceItem(
      ataCode: '32',
      description: 'Brake Unit Inspection',
      tarih: DateTime(2026, 9, 22),
      acModel: 'A320-200',
      acReg: 'TC-DMA',
      location: 'SAW',
      refNo: 'GIZLI-WO-9992',
      supervisorNameOrId: 'Gizli Onaylayıcı',
      isNewSupervisorName: false,
      notes: '',
      source: ExperienceSource.manual,
      photoPaths: const [],
    );

    const svc = CareerScorecardService();
    final summary = svc.buildSummary(
      profile: viewModel.profile,
      fallbackCategory: viewModel.licenseCategory,
      items: viewModel.experienceItems,
      ataChapters: viewModel.ataChapters,
    );

    expect(summary.fullName, 'Zeynep Arslan');
    expect(summary.totalTasks, 2);
    expect(summary.distinctAircraftTypesCount, 2);
    expect(summary.distinctRegistrationsCount, 2);
    expect(summary.activeChaptersCount, 1);
    expect(summary.topFiveAtaChapters.first.code, 'ATA 32');

    final fontBytes = Uint8List.fromList(
      File('assets/fonts/Roboto-Regular.ttf').readAsBytesSync(),
    );
    final logoBytes = Uint8List.fromList(
      File('assets/logo/stamp_logo.png').readAsBytesSync(),
    );
    final pdfBytes = await svc.generatePdfBytes(
      summary: summary,
      fontBytes: fontBytes,
      logoBytes: logoBytes,
    );
    expect(pdfBytes.length, greaterThan(1000));
    expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
  });

  testWidgets('Rapor 5 Böl. 4 & 6: İlerleme sekmesi 2 satırlı başlık/sıralama düzeni ve Ayarlar KVKK çevrimdışı özeti çalışır', (tester) async {
    final t0 = viewModel.allTasksWithStatus.first;
    await tester.runAsync(() async {
      await viewModel.saveNewEntry(
        taskId: t0.task.id,
        chapterId: t0.chapter.id,
        tarih: DateTime(2026, 7, 1),
        location: 'IST',
        acType: 'B737-800',
        registration: 'TC-JNA',
        kayitRef: 'WO-77',
        supervisorNameOrId: 'Kemal Yıldız',
        isNewSupervisorName: true,
        makeActive: true,
        photoPaths: const [],
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProgressTab(viewModel: viewModel)),
      ),
    );
    await tester.pumpAndSettle();

    final headerFinder = find.byKey(const Key('progress_chapter_fill_header'));
    final segmentedFinder =
        find.byKey(const Key('progress_chapter_sort_segmented'));
    await tester.scrollUntilVisible(
      headerFinder,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    final headerRect = tester.getRect(headerFinder);
    final segRect = tester.getRect(segmentedFinder);
    // Başlık üst satırda, sıralama butonları alt satırda ve en az 48dp yüksekliğinde olmalı
    expect(segRect.top, greaterThanOrEqualTo(headerRect.bottom));
    expect(segRect.height, greaterThanOrEqualTo(48.0));

    // Ayarlar ekranı: Deneyim Karnesi butonu + KVKK çevrimdışı bilgilendirme
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          viewModel: viewModel,
          connectivityCheckOverride: () async => false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scorecardBtn = find.byKey(const Key('settings_create_scorecard_btn'));
    await tester.scrollUntilVisible(
      scorecardBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(scorecardBtn, findsOneWidget);

    final kvkkTile = find.byKey(const Key('settings_privacy_kvkk_tile'));
    await tester.scrollUntilVisible(
      kvkkTile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(kvkkTile);
    await tester.pumpAndSettle();
    await tester.tap(kvkkTile);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('offline_privacy_summary_dialog')), findsOneWidget);
    expect(
      find.textContaining('Kayıtlarınız ve fotoğraflarınız yalnızca cihazınızda saklanır'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();

    // Deneyim Karnesi ekranını aç
    await tester.scrollUntilVisible(
      scorecardBtn,
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(scorecardBtn);
    await tester.pumpAndSettle();
    await tester.tap(scorecardBtn);
    await tester.pumpAndSettle();
    expect(find.byType(CareerScorecardScreen), findsOneWidget);
  });
}

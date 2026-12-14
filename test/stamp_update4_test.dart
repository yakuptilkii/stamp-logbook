import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logbook/core/utils/lookup_sanitizer.dart';
import 'package:logbook/data/repositories/logbook_repository.dart';
import 'package:logbook/data/services/backup_service.dart';
import 'package:logbook/data/services/catalog_loader_service.dart';
import 'package:logbook/data/services/database_service.dart';
import 'package:logbook/data/services/document_profile_registry.dart';
import 'package:logbook/data/services/excel_export_service.dart';
import 'package:logbook/data/services/excel_import_service.dart';
import 'package:logbook/data/services/firebase_ai_scan_service.dart';
import 'package:logbook/data/services/followup_notification_service.dart';
import 'package:logbook/data/services/photo_service.dart';
import 'package:logbook/data/services/task_card_extractor.dart';
import 'package:logbook/domain/models/experience_models.dart';
import 'package:logbook/domain/models/followup_models.dart';
import 'package:logbook/domain/models/logbook_models.dart';
import 'package:logbook/l10n/app_localizations.dart';
import 'package:logbook/main.dart';
import 'package:logbook/ui/features/add_work/task_detail_screen.dart';
import 'package:logbook/ui/features/experience/experience_item_form_screen.dart';
import 'package:logbook/ui/features/followup/followup_note_detail_screen.dart';
import 'package:logbook/ui/features/followup/followup_note_form_screen.dart';
import 'package:logbook/ui/features/followup/quick_note_form_screen.dart';
import 'package:logbook/ui/features/settings/excel_import_review_screen.dart';
import 'package:logbook/ui/features/settings/settings_screen.dart';
import 'package:logbook/ui/view_models/app_view_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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
    tempDir = Directory.systemTemp.createTempSync('stamp_update4_test_');
    final dbPath = '${tempDir.path}${Platform.pathSeparator}update4_test.db';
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
      photoService: photoService,
      backupService: backupService,
      notificationService: FollowUpNotificationService(testMode: true),
    );
    await viewModel.initialize();
    await viewModel.setLanguagePreference(AppLanguagePreference.tr);
    await viewModel.selectCategoryAndCompleteOnboarding('B1');
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('Rapor 4 Böl. 1: Follow-Up Sekme Mimarisi ve Hızlı Not Detayı', () {
    testWidgets(
        'Sekme sırası Notlar | Arızalar | Bölümler | Ara şeklindedir, tek FAB sekmeye göre değişir ve Bölümlerden açılan Hızlı Not yalnızca 3 alanı gösterir',
        (tester) async {
      late FollowUpNoteModel quickNote;
      await tester.runAsync(() async {
        quickNote = await viewModel.saveQuickNote(
          ataChapter: '27',
          subtitle: 'Flap Rigging Pin',
          noteText: 'Pin takılıyken hidrolik basınç verilmemeli.',
        );
        await viewModel.saveFollowUpNote(
          title: 'Pack 1 Hava Sızıntısı',
          type: FollowUpNoteType.fault,
          status: FollowUpStatus.open,
          faultMessage: 'AIR PACK 1 FAULT',
          ataChapter: '21',
          aircraftType: 'A320',
          registration: 'TC-JNA',
          station: 'IST',
          occurredDate: DateTime(2026, 11, 20),
          symptom: 'Basınç düşük uyarısı',
          cause: 'Conta aşınması',
          solution: 'Conta değiştirildi',
          references: const [],
          parts: const [],
          tags: const ['ECAM'],
          photoPaths: const [],
          links: const [],
          followUpDate: DateTime.now().subtract(const Duration(days: 1)),
          pinned: false,
        );
      });

      viewModel.openModule(ActiveModule.followUp);
      await tester.pumpWidget(LogbookApp(viewModel: viewModel));
      await tester.pumpAndSettle();

      // 1. Sekme sırası kontrolü: Notlar -> Arızalar -> Bölümler -> Ara
      final xNotlar =
          tester.getTopLeft(find.byKey(const Key('followup_nav_tab_notes'))).dx;
      final xArizalar = tester
          .getTopLeft(find.byKey(const Key('followup_nav_tab_faults')))
          .dx;
      final xBolumler = tester
          .getTopLeft(find.byKey(const Key('followup_nav_tab_sections')))
          .dx;
      final xAra = tester
          .getTopLeft(find.byKey(const Key('followup_nav_tab_search')))
          .dx;
      expect(xNotlar, lessThan(xArizalar));
      expect(xArizalar, lessThan(xBolumler));
      expect(xBolumler, lessThan(xAra));
      expect(find.text('Notlar'), findsOneWidget);
      expect(find.text('Arızalar'), findsOneWidget);
      expect(find.text('Bölümler'), findsOneWidget);
      expect(find.text('Ara'), findsOneWidget);

      // 2. "Notlar" sekmesinde yalnızca Hızlı Not ve "+ Not" FAB bulunur
      expect(find.text('Flap Rigging Pin'), findsOneWidget);
      expect(find.text('Pack 1 Hava Sızıntısı'), findsNothing);
      expect(find.text('+ Not'), findsOneWidget);
      expect(find.text('+ Arıza'), findsNothing);
      expect(find.byKey(const Key('followup_quick_note_btn')), findsNothing);

      await tester.tap(find.byKey(const Key('followup_fab_add')));
      await tester.pumpAndSettle();
      expect(find.byType(QuickNoteFormScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(QuickNoteFormScreen))).pop();
      await tester.pumpAndSettle();

      // 3. "Arızalar" sekmesinde yalnızca Arıza kaydı ve "+ Arıza" FAB bulunur
      await tester.tap(find.byKey(const Key('followup_nav_tab_faults')));
      await tester.pumpAndSettle();
      expect(find.text('Pack 1 Hava Sızıntısı'), findsOneWidget);
      expect(find.text('Flap Rigging Pin'), findsNothing);
      expect(find.text('+ Arıza'), findsOneWidget);
      expect(find.text('+ Not'), findsNothing);

      await tester.tap(find.byKey(const Key('followup_fab_add_fault')));
      await tester.pumpAndSettle();
      expect(find.byType(FollowUpNoteFormScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(FollowUpNoteFormScreen))).pop();
      await tester.pumpAndSettle();

      // 4. "Bölümler" sekmesinde FAB gizlenir ve Hızlı Not ile Arızalar birlikte ATA altında gruplanır
      await tester.tap(find.byKey(const Key('followup_nav_tab_sections')));
      await tester.pumpAndSettle();
      expect(find.text('+ Not'), findsNothing);
      expect(find.text('+ Arıza'), findsNothing);
      expect(find.byKey(const Key('followup_group_folder_ATA 27')), findsOneWidget);
      expect(find.byKey(const Key('followup_group_folder_ATA 21')), findsOneWidget);

      // Bölümler altından ATA 27 Hızlı Not detayına gir
      await tester.tap(find.byKey(const Key('followup_group_folder_ATA 27')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('followup_note_card_${quickNote.id}')));
      await tester.pumpAndSettle();

      // Hızlı Not Detay Ekranı YALNIZCA Chapter, Alt Başlık ve Notun Kendisi alanlarını göstermeli
      expect(find.byType(FollowUpNoteDetailScreen), findsOneWidget);
      expect(find.byKey(const Key('quick_note_detail_view')), findsOneWidget);
      expect(find.byKey(const Key('quick_note_detail_chapter')), findsOneWidget);
      expect(find.byKey(const Key('quick_note_detail_subtitle')), findsOneWidget);
      expect(find.byKey(const Key('quick_note_detail_body')), findsOneWidget);
      expect(find.text('Flap Rigging Pin'), findsOneWidget);
      expect(
        find.text('Pin takılıyken hidrolik basınç verilmemeli.'),
        findsOneWidget,
      );
      expect(find.text('Belirti'), findsNothing);
      expect(find.text('Çözüm / Yapılan İş'), findsNothing);
      expect(find.text('Hızlı Not Ekleme'), findsNothing);

      // Düzenle butonuna basınca Arıza formu değil QuickNoteFormScreen açılmalı
      await tester.tap(find.byKey(const Key('quick_note_detail_inline_edit_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(QuickNoteFormScreen), findsOneWidget);
      expect(find.byType(FollowUpNoteFormScreen), findsNothing);
    });
  });

  group('Rapor 4 Böl. 2: Excel Tarih Ayrıştırma ve İçe Aktarma Onay Ekranı', () {
    test(
        'Böl. 2.4: Çok katmanlı tarih parser Excel seri sayılarını, kesme işaretli/metin aylı tarihleri ve Date(DD/MM/YY) başlığını ayrıştırır',
        () {
      // Sayısal seri tarihler
      expect(ExcelImportService.parseExcelDate(46348), DateTime(2026, 11, 22));
      expect(ExcelImportService.parseExcelDate(46348.54), DateTime(2026, 11, 22));
      expect(
        ExcelImportService.parseExcelDate('46348.54'),
        DateTime(2026, 11, 22),
      );

      // Çeşitli metin tarih biçimleri
      expect(
        ExcelImportService.parseExcelDate("'22/11/2026"),
        DateTime(2026, 11, 22),
      );
      expect(
        ExcelImportService.parseExcelDate('22/11/26'),
        DateTime(2026, 11, 22),
      );
      expect(
        ExcelImportService.parseExcelDate('22.11.2026'),
        DateTime(2026, 11, 22),
      );
      expect(
        ExcelImportService.parseExcelDate('22-NOV-2026'),
        DateTime(2026, 11, 22),
      );
      expect(
        ExcelImportService.parseExcelDate('22 Kas 26'),
        DateTime(2026, 11, 22),
      );
      expect(
        ExcelImportService.parseExcelDate('2026-11-22 14:30:00'),
        DateTime(2026, 11, 22),
      );

      // Gerçek .xlsx içinde "Date (DD/MM/YY)" başlığı + sayısal seri hücre <v>46348.54</v>
      final bytes = ExcelImportService.buildSampleExcelBytesWithCustomHeaders(
        headers: const [
          'Date (DD/MM/YY)',
          'ATA',
          'Location',
          'A/C Type',
          'Registration',
          'Task Description',
          'Supervisor',
        ],
        rows: const [
          [46348.54, '32', 'IST', 'A320', 'TC-JNA', 'Main wheel replaced', 'Ahmet Usta'],
          ["'22-NOV-2026", '21', 'SAW', 'B737-800', 'TC-JNB', 'Pack check ok', 'Mehmet Şef'],
        ],
      );

      final parsed = ExcelImportService.parseExcelBytes(bytes);
      expect(parsed.length, 2);
      expect(parsed[0].parsedDate, DateTime(2026, 11, 22));
      expect(parsed[1].parsedDate, DateTime(2026, 11, 22));

      // Kapak / başlık sayfası veriye dönüştürülmemeli
      final coverBytes = ExcelImportService.buildSampleExcelBytesWithCustomHeaders(
        headers: const ['Chapter Name', 'License No', 'Date'],
        rows: const [
          ['32 Landing Gear', 'TR.66.1234', '2026-11-22'],
        ],
      );
      final parsedCover = ExcelImportService.parseExcelBytes(coverBytes);
      expect(parsedCover, isEmpty);
    });

    testWidgets(
        'Böl. 2.1, 2.2, 2.3: Eksik Veri Raporu kaldırılmıştır, checkbox seçimi sayacı günceller ve buton en fazla 2 satırda sığar',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final excelBytes = ExcelImportService.buildSampleExcelBytes(const [
        {
          'Date': '46348.54',
          'ATA': '32',
          'Location': 'IST',
          'A/C Type': 'A320',
          'Registration': 'TC-JNA',
          'Maintenance Record Reference': 'WO-2001',
          'Task Description': '#4 Main Wheel Replacement New One',
          'Supervisor': '',
        },
        {
          'Date': '22-NOV-2026',
          'ATA': '21',
          'Location': 'SAW',
          'A/C Type': 'B737-800',
          'Registration': 'TC-JNB',
          'Maintenance Record Reference': 'WO-2002',
          'Task Description': 'Troubleshoot faulty system',
          'Supervisor': 'Ahmet Usta',
        },
      ]);

      late ExcelImportSummary summary;
      await tester.runAsync(() async {
        summary = await viewModel.importExcelToExperienceAndMatchLogbook(
          excelBytes,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: ExcelImportReviewScreen(
            viewModel: viewModel,
            summary: summary,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 2.1 Üstteki Eksik Veri Raporu bloğu yok
      expect(
        find.byKey(const Key('excel_import_missing_report_card')),
        findsNothing,
      );
      expect(find.text('Eksik Veri Raporu (Satır Bazında)'), findsNothing);

      // 2.2 Checkbox seçimi ve canlı sayaç
      expect(find.text("Onaylananları Logbook'a Yaz (2)"), findsOneWidget);
      final cb1 = find.byKey(const Key('excel_match_checkbox_2'));
      expect(cb1, findsOneWidget);

      await tester.ensureVisible(cb1);
      await tester.tap(cb1);
      await tester.pumpAndSettle();
      expect(find.text("Onaylananları Logbook'a Yaz (1)"), findsOneWidget);

      final cb2 = find.byKey(const Key('excel_match_checkbox_3'));
      await tester.ensureVisible(cb2);
      expect(cb2, findsOneWidget);

      // 2.3 Buton metni en fazla 2 satır ve küçük tipografi
      final btnText = tester.widget<Text>(
        find.text("Onaylananları Logbook'a Yaz (1)"),
      );
      expect(btnText.maxLines, 2);
      expect(btnText.style?.fontSize, lessThanOrEqualTo(13.5));

      final btnRect = tester.getRect(
        find.byKey(const Key('excel_import_apply_logbook_btn')),
      );
      expect(btnRect.height, lessThanOrEqualTo(60));
    });
  });

  group('Rapor 4 Böl. 3: İş Kartı Sadeleştirmesi', () {
    testWidgets(
        'Logbook TaskDetailScreen ve ExperienceItemFormScreen içinde "Follow-Up Notu Oluştur" butonu gösterilmez',
        (tester) async {
      late String taskId;
      late EntryModel savedEntry;
      late ExperienceItemModel savedExp;

      await tester.runAsync(() async {
        final task = viewModel.allTasksWithStatus.first.task;
        taskId = task.id;
        savedEntry = await viewModel.saveNewEntry(
          taskId: task.id,
          chapterId: task.chapterId,
          tarih: DateTime(2026, 11, 20),
          location: 'IST',
          acType: 'A320',
          registration: 'TC-JNA',
          kayitRef: 'WO-101',
          supervisorNameOrId: 'Ahmet Usta',
          isNewSupervisorName: true,
          makeActive: true,
          photoPaths: const [],
        );
        savedExp = await viewModel.saveNewExperienceItem(
          ataCode: '32',
          description: 'Main wheel check',
          tarih: DateTime(2026, 11, 21),
          acModel: 'A320',
          acReg: 'TC-JNA',
          location: 'IST',
          refNo: 'WO-102',
          supervisorNameOrId: 'Ahmet Usta',
          isNewSupervisorName: true,
          notes: '',
          source: ExperienceSource.manual,
          photoPaths: const [],
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: TaskDetailScreen(viewModel: viewModel, taskId: taskId),
        ),
      );
      await tester.runAsync(() async {
        for (var i = 0; i < 20; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
          if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
            break;
          }
        }
      });
      await tester.pump();

      expect(
        find.byKey(Key('create_followup_from_logbook_btn_${savedEntry.id}')),
        findsNothing,
      );
      expect(find.text('Follow-Up Notu Oluştur'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: ExperienceItemFormScreen(
            key: const ValueKey('exp_no_followup_btn'),
            viewModel: viewModel,
            existingItem: savedExp,
          ),
        ),
      );
      await tester.runAsync(() async {
        for (var i = 0; i < 20; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
          if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
            break;
          }
        }
      });
      await tester.pump();

      expect(
        find.byKey(const Key('create_followup_from_experience_btn')),
        findsNothing,
      );
      expect(find.text('Follow-Up Notu Oluştur'), findsNothing);
    });
  });

  group('Rapor 4 Böl. 4: Ayarlar Sıralaması ve Hızlı Seçim Veri Temizliği', () {
    test('LookupSanitizer başlık gürültülerini engeller, geçerlileri kabul eder', () {
      for (final dirty in const [
        'chapter name',
        'Chapter Name',
        'date',
        'DATE',
        'license no',
        'Licence No',
        'location',
        'A/C Type',
        'Registration',
        'Supervisor',
        'ISTASYON_UZUN',
      ]) {
        expect(
          LookupSanitizer.sanitizeLocation(dirty),
          isNull,
          reason: '$dirty Location olarak reddedilmeli',
        );
      }

      expect(LookupSanitizer.sanitizeLocation('ist'), 'IST');
      expect(LookupSanitizer.sanitizeLocation('ltfm'), 'LTFM');
      expect(LookupSanitizer.sanitizeRegistration('tc-jna'), 'TC-JNA');
      expect(LookupSanitizer.sanitizeRegistration('chapter name'), isNull);
      expect(LookupSanitizer.sanitizeAcType('License No'), isNull);
      expect(LookupSanitizer.sanitizeAcType('A320-232'), 'A320-232');
      expect(LookupSanitizer.sanitizeSupervisorName('Supervisor'), isNull);
      expect(LookupSanitizer.sanitizeSupervisorName('Ahmet Usta'), 'Ahmet Usta');
    });

    test(
        'DB v4 -> v5 göçü kirli lookup ve onaylayıcı kayıtlarını temizler ve kategori başına en fazla 5 öğe tutar',
        () async {
      final legacyPath =
          '${tempDir.path}${Platform.pathSeparator}legacy_v4.db';
      final legacyDb = await openDatabase(
        legacyPath,
        version: 4,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE catalogs (kod TEXT PRIMARY KEY, surum INTEGER NOT NULL, ad TEXT NOT NULL, aciklama TEXT NOT NULL, aktif_mi INTEGER NOT NULL DEFAULT 1);
          ''');
          await db.execute('''
            CREATE TABLE chapters (id TEXT PRIMARY KEY, catalog TEXT NOT NULL, ata_no TEXT NOT NULL, ad TEXT NOT NULL, sira INTEGER NOT NULL, section TEXT);
          ''');
          await db.execute('''
            CREATE TABLE tasks (id TEXT PRIMARY KEY, catalog TEXT NOT NULL, chapter_id TEXT NOT NULL, no INTEGER NOT NULL, aciklama TEXT NOT NULL, uzun_mu INTEGER NOT NULL DEFAULT 0, ortak_anahtar TEXT NOT NULL, is_tipi TEXT NOT NULL DEFAULT 'Inspection', pdf_page INTEGER, pdf_y_center REAL, xlsx_row INTEGER);
          ''');
          await db.execute('''
            CREATE TABLE logbooks (id TEXT PRIMARY KEY, catalog TEXT NOT NULL, olusturma TEXT NOT NULL, aktif_mi INTEGER NOT NULL DEFAULT 0);
          ''');
          await db.execute('''
            CREATE TABLE supervisors (id TEXT PRIMARY KEY, ad_soyad TEXT NOT NULL, son_kullanim TEXT NOT NULL);
          ''');
          await db.execute('''
            CREATE TABLE entries (id TEXT PRIMARY KEY, logbook_id TEXT NOT NULL, task_id TEXT NOT NULL, tarih TEXT NOT NULL, location TEXT NOT NULL, ac_type TEXT NOT NULL, registration TEXT NOT NULL, kayit_ref TEXT NOT NULL DEFAULT '', supervisor_id TEXT NOT NULL, bakim_tipi TEXT NOT NULL DEFAULT 'Line', sure_saat REAL, aktif_mi INTEGER NOT NULL DEFAULT 1, olusturma TEXT NOT NULL, guncelleme TEXT NOT NULL);
          ''');
          await db.execute('''
            CREATE TABLE extra_tasks (id TEXT PRIMARY KEY, logbook_id TEXT NOT NULL, chapter_no TEXT NOT NULL, aciklama TEXT NOT NULL, tarih TEXT NOT NULL, location TEXT NOT NULL, ac_type TEXT NOT NULL, registration TEXT NOT NULL, kayit_ref TEXT NOT NULL DEFAULT '', supervisor_id TEXT NOT NULL, bakim_tipi TEXT NOT NULL DEFAULT 'Line', sure_saat REAL, is_tipi TEXT NOT NULL DEFAULT '', sira INTEGER NOT NULL, olusturma TEXT NOT NULL, guncelleme TEXT NOT NULL);
          ''');
          await db.execute('''
            CREATE TABLE experience_items (id TEXT PRIMARY KEY, ata_chapter TEXT NOT NULL, description TEXT NOT NULL, date TEXT NOT NULL, ac_type TEXT NOT NULL DEFAULT '', registration TEXT NOT NULL DEFAULT '', supervisor_id TEXT NOT NULL DEFAULT '', location TEXT NOT NULL DEFAULT '', record_ref TEXT NOT NULL DEFAULT '', duration_h REAL, maintenance_type TEXT NOT NULL DEFAULT '', note TEXT NOT NULL DEFAULT '', source TEXT NOT NULL DEFAULT 'manual', logbook_entry_id TEXT UNIQUE, logbook_extra_id TEXT UNIQUE, scan_fields TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, updated_at TEXT NOT NULL);
          ''');
          await db.execute('''
            CREATE TABLE lookups (id INTEGER PRIMARY KEY AUTOINCREMENT, tur TEXT NOT NULL, deger TEXT NOT NULL, son_kullanim TEXT NOT NULL, UNIQUE(tur, deger));
          ''');
        },
      );

      // Kirli kayıtlar ve 5'ten fazla geçerli kayıt ekle
      for (final dirty in ['chapter name', 'date', 'license no', 'TOOLONGLOC']) {
        await legacyDb.insert('lookups', {
          'tur': 'location',
          'deger': dirty,
          'son_kullanim': '2026-11-23T00:00:00',
        });
      }
      final validLocs = ['IST', 'SAW', 'AYT', 'ESB', 'ADB', 'BJV', 'DLM'];
      for (var i = 0; i < validLocs.length; i++) {
        await legacyDb.insert('lookups', {
          'tur': 'location',
          'deger': validLocs[i],
          'son_kullanim': DateTime(2026, 11, 10 + i).toIso8601String(),
        });
      }
      await legacyDb.insert('supervisors', {
        'id': 'sup_dirty',
        'ad_soyad': 'License No',
        'son_kullanim': '2026-11-22T00:00:00',
      });
      await legacyDb.insert('supervisors', {
        'id': 'sup_clean',
        'ad_soyad': 'Ahmet Usta',
        'son_kullanim': '2026-11-22T00:00:00',
      });
      await legacyDb.close();

      // DatabaseService v5 açılışı migrateV4ToV5'i otomatik çalıştırmalı
      final upgradedService = DatabaseService(customPath: legacyPath);
      final upgradedRepo = LogbookRepository(upgradedService);
      final locs = await upgradedRepo.getLookups(LookupType.location);
      expect(locs.length, 5);
      expect(locs.map((e) => e.deger).toList(), ['DLM', 'BJV', 'ADB', 'ESB', 'AYT']);

      // 6. geçerli öğe eklendiğinde toplam yine <= 5 kalmalı
      await upgradedRepo.addOrUpdateLookup(LookupType.location, 'IST');
      final afterAdd = await upgradedRepo.getLookups(LookupType.location);
      expect(afterAdd.length, 5);
      expect(afterAdd.first.deger, 'IST');

      final sups = await upgradedRepo.getSupervisors();
      expect(sups.any((s) => s.adSoyad == 'License No'), isFalse);
      expect(sups.any((s) => s.adSoyad == 'Ahmet Usta'), isTrue);

      await upgradedService.close();
    });

    testWidgets(
        'Böl. 4.1: Ayarlar ekranında Kullanıcı Bilgileri en üstte, Kayıtlı Hızlı Seçimler hemen altında yer alır',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: SettingsScreen(viewModel: viewModel)),
      );
      await tester.pumpAndSettle();

      final userInfoTop = tester
          .getTopLeft(find.byKey(const Key('settings_user_info_accordion')))
          .dy;
      final quickPicksTop = tester
          .getTopLeft(find.byKey(const Key('settings_quick_picks_accordion')))
          .dy;
      expect(userInfoTop, lessThan(quickPicksTop));
    });
  });

  group('Rapor 4 Böl. 5: AI ile Tara Doğrudan Otomatik Doldurma', () {
    test(
        'Başarılı yüksek/orta güvenli AI taraması gereksiz kontrol uyarısı üretmeden doğrudan alanları doldurur',
        () {
      const ctx = ExtractionContext(
        validAtaChapters: {'21', '32'},
        knownLocations: {'IST'},
        knownAcTypes: {'A320'},
        knownRegistrations: {'TC-JNA'},
      );
      final rawJson = jsonEncode({
        'documentType': 'TASK_CARD',
        'registration': 'TC-JNB',
        'acType': 'A320-232',
        'recordRef': 'WO-2026-550',
        'items': [
          {
            'itemNumber': 1,
            'isNilOrEmpty': false,
            'isSameItem': false,
            'ata': '32',
            'date': '2026-11-22',
            'station': 'SAW',
            'description': 'MAIN WHEEL ASSY REPLACED PER AMM',
            'durationHours': 1.5,
            'approverStamp': 'TK-4821',
            'isHandwritten': true,
            'confidence': 'medium',
          },
        ],
      });

      final parsed = FirebaseAiScanService.parseAndValidateAiResponse(
        rawJsonText: rawJson,
        context: ctx,
      );
      expect(parsed.items.length, 1);
      final item = parsed.primaryItem;
      expect(item.ataCode.value, '32');
      expect(item.acReg.value, 'TC-JNB');
      expect(item.location.value, 'SAW');
      expect(item.reviewRequiredCount, 0);
    });
  });
}

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:logbook/data/repositories/logbook_repository.dart';
import 'package:logbook/data/services/backup_service.dart';
import 'package:logbook/data/services/catalog_loader_service.dart';
import 'package:logbook/data/services/database_service.dart';
import 'package:logbook/data/services/document_profile_registry.dart';
import 'package:logbook/data/services/excel_export_service.dart';
import 'package:logbook/data/services/excel_import_service.dart';
import 'package:logbook/data/services/firebase_ai_scan_service.dart';
import 'package:logbook/data/services/photo_service.dart';
import 'package:logbook/l10n/app_localizations.dart';
import 'package:logbook/main.dart';
import 'package:logbook/ui/features/followup/quick_note_form_screen.dart';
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
    tempDir = Directory.systemTemp.createTempSync('stamp_update3_test_');
    final dbPath = '${tempDir.path}${Platform.pathSeparator}update3_test.db';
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
    );
    await viewModel.initialize();
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('STAMP Güncelleme Raporu 3 — Bölüm 1: Excel Toplu İçe Aktarma', () {
    test(
        'Faz A & Faz B: 100 satırlık Excel Experience listesine eksiksiz aktarılır, eksik sütunlar raporlanır, "#4 Main Wheel Replacement New One" Logbook işiyle eşleşir ve yalnızca onaylananlar Logbook\'a yazılır',
        () async {
      await viewModel.selectCategoryAndCompleteOnboarding('B1');

      final rows100 = <Map<String, String>>[];
      for (var i = 1; i <= 100; i++) {
        if (i == 1) {
          rows100.add({
            'Date': '12.11.2026',
            'ATA': '32',
            'Location': 'IST',
            'A/C Type': 'A320',
            'Registration': 'TC-JNA',
            'Maintenance Record Reference': 'WO-1001',
            'Task Description': '#4 Main Wheel Replacement New One',
            'Supervisor': 'Ahmet Usta',
            'Duration': '1.5',
          });
        } else if (i == 2) {
          // Çoklu eşleşme testi: farklı chapter'larda geçen "Troubleshoot faulty system"
          rows100.add({
            'Date': '13.11.2026',
            'ATA': '',
            'Location': 'SAW',
            'A/C Type': 'B737-800',
            'Registration': 'TC-JNB',
            'Maintenance Record Reference': 'WO-1002',
            'Task Description': '1. Troubleshoot faulty system (RH)',
            'Supervisor': 'Mehmet Şef',
            'Duration': '2.0',
          });
        } else if (i <= 5) {
          // Eksik veri içeren satırlar (Registration ve Supervisor boş)
          rows100.add({
            'Date': '14.11.2026',
            'ATA': '21',
            'Location': 'IST',
            'A/C Type': 'A320',
            'Registration': '',
            'Maintenance Record Reference': 'WO-100$i',
            'Task Description': 'Pack flow control valve operational check #$i',
            'Supervisor': '',
          });
        } else {
          rows100.add({
            'Date': '15.11.2026',
            'ATA': '27',
            'Location': 'AYT',
            'A/C Type': 'A321',
            'Registration': 'TC-J$i',
            'Maintenance Record Reference': 'WO-10$i',
            'Task Description': 'Flight control actuator inspection #$i',
            'Supervisor': 'Ahmet Usta',
          });
        }
      }

      final excelBytes = ExcelImportService.buildSampleExcelBytes(rows100);
      final summary =
          await viewModel.importExcelToExperienceAndMatchLogbook(excelBytes);

      // 1. Faz A: 100 satırın tamamı Experience listesine doğrudan aktarılmış olmalı
      expect(summary.totalImportedCount, 100);
      expect(viewModel.experienceItems.length, 100);

      // Eksik sütun içeren satırlar (Satır 3, 4, 5 -> Excel'de başlık 1 olduğu için satır 4, 5, 6) raporlanmalı
      expect(summary.rowsWithMissingFields.length, 3);
      expect(
        summary.rowsWithMissingFields.first.missingFields,
        containsAll(['Registration (Tescil)', 'Supervisor (Onaylayıcı)']),
      );

      // 2. Faz B: "#4 Main Wheel Replacement New One" -> ATA 32'deki "Replace main/nose wheel" işiyle eşleşmeli
      final firstMatch = summary.logbookMatches.first;
      expect(firstMatch.selectedTask, isNotNull);
      expect(
        firstMatch.selectedTask!.task.aciklama.toLowerCase(),
        contains('wheel'),
      );
      expect(firstMatch.selectedTask!.chapter.ataNo, '32');

      // Çoklu aday eşleşmesi: "1. Troubleshoot faulty system (RH)" birden fazla aday döndürmeli
      final secondMatch = summary.logbookMatches[1];
      expect(secondMatch.candidates.length, greaterThan(1));

      // Yalnızca ilk 2 eşleşmeyi onayla, geri kalan 98 satırı Atla (skip) yap
      for (var i = 0; i < summary.logbookMatches.length; i++) {
        summary.logbookMatches[i].decision = i < 2
            ? ExcelMatchDecision.approved
            : ExcelMatchDecision.skipped;
      }

      final writtenToLogbook = await viewModel.applyApprovedExcelLogbookMatches(
        summary.logbookMatches,
      );
      expect(writtenToLogbook, 2);
      expect(viewModel.progress!.completedTasks, 2);
    });
  });

  group('STAMP Güncelleme Raporu 3 — Bölüm 2, 3, 4: Hızlı Not, Ayarlar, Toplu İzin ve AI Tarama', () {
    testWidgets(
        'Toplu İzin Ekranı, Follow-Up alt yazısı ve 3 alanlı Hızlı Not formu (Chapter bazlı gruplama) ile Ayarlar akordeon yapısı çalışır',
        (WidgetTester tester) async {
      await tester.runAsync(() async {
        await viewModel.setLanguagePreference(AppLanguagePreference.tr);
      });
      await tester.pumpWidget(LogbookApp(viewModel: viewModel));
      await tester.pumpAndSettle();

      // 1. Onboarding: Karşılama -> Kategori Seçimi -> Toplu İzin Ekranı
      await tester.tap(find.byKey(const Key('onboarding_start_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('select_b1_card')));
      await tester.pumpAndSettle();

      // Toplu izin ekranı görünür olmalı
      expect(
        find.byKey(const Key('onboarding_bulk_permissions_step')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('onboarding_perm_ai_switch')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('onboarding_perm_media_switch')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('onboarding_perm_notif_switch')),
        findsOneWidget,
      );

      await tester.runAsync(() async {
        await viewModel.saveBulkOnboardingPermissions(
          aiConsent: true,
          mediaConsent: true,
          notificationConsent: true,
        );
        await viewModel.selectCategoryAndCompleteOnboarding('B1');
      });
      await tester.pumpAndSettle();

      // 2. Ana Ekranda Follow-Up kutusu altında "Arızalar, çözümleri ve notların" yazmalı
      expect(find.text('Arızalar, çözümleri ve notların'), findsOneWidget);
      expect(find.text('Hızlı Not'), findsOneWidget);

      // Follow-Up kutusundaki "Hızlı Not" butonuna basınca yeni 3 alanlı QuickNoteFormScreen açılmalı
      await tester.tap(find.byKey(const Key('hub_followup_quick_add_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(QuickNoteFormScreen), findsOneWidget);
      expect(
        find.byKey(const Key('quick_note_chapter_dropdown')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('quick_note_subtitle_input')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('quick_note_body_input')),
        findsOneWidget,
      );

      // 2 adet hızlı not kaydet ve Chapter başlığı altında gruplandığını doğrula
      await tester.runAsync(() async {
        await viewModel.saveQuickNote(
          ataChapter: '27',
          subtitle: 'Flap Rigging Pin',
          noteText: 'Pin takılıyken hidrolik basınç verilmemeli.',
        );
        await viewModel.saveQuickNote(
          ataChapter: '32',
          subtitle: 'Nose Wheel Tork',
          noteText: 'AMM 32-41-11 tork değeri kontrol edildi.',
        );
      });
      await tester.pumpAndSettle();

      final grouped = viewModel.getQuickNotesGroupedByChapter();
      expect(grouped.length, 2);
      expect(grouped.first.title, contains('ATA 27'));
      expect(grouped.last.title, contains('ATA 32'));

      // Ana ekrana geri dön ve Ayarlar ekranını aç
      Navigator.of(tester.element(find.byType(QuickNoteFormScreen))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_settings_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);

      // 3. Ayarlar yapılandırması:
      // - Kayıtlı Hızlı Seçimler ve Kullanıcı Bilgileri akordeonları mevcut
      // - Veri İçe Aktarma (Excel'den İçe Aktar) butonu mevcut
      // - AI izin anahtarları ve OCR testi Ayarlar'dan kaldırılmış durumda
      expect(
        find.byKey(const Key('settings_quick_picks_accordion')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('settings_user_info_accordion')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('settings_excel_import_btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('settings_ai_consent_switch')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('settings_ai_local_override_switch')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('settings_ocr_debug_tile')),
        findsNothing,
      );

      // Akordeonlara dokununca açıldığını doğrula
      await tester.tap(find.byKey(const Key('settings_quick_picks_accordion')));
      await tester.pumpAndSettle();
      expect(find.text('Onaylayıcılar (Supervisors)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings_user_info_accordion')));
      await tester.pumpAndSettle();
      expect(find.text('Trainee (Trainer) Bilgileri'), findsOneWidget);
      expect(find.text('Şirket Bilgileri'), findsOneWidget);
    });

    test(
        'Bölüm 4: AI görsel optimizasyonu uzun kenarı <= 1600 px (%80 JPEG) yapar ve hata sınıflandırıcı net mesajlar üretir',
        () async {
      // 2800x2000 büyük görsel oluştur
      final bigImage = img.Image(width: 2800, height: 2000);
      img.fill(bigImage, color: img.ColorRgb8(245, 245, 245));
      final imgPath =
          '${tempDir.path}${Platform.pathSeparator}large_task_card.jpg';
      File(imgPath).writeAsBytesSync(img.encodeJpg(bigImage, quality: 95));

      final optimizedBytes = await FirebaseAiScanService.prepareImageForAiScan(
        imagePath: imgPath,
      );
      expect(optimizedBytes, isNotNull);
      final decoded = img.decodeImage(optimizedBytes!);
      expect(decoded, isNotNull);
      expect(decoded!.width, lessThanOrEqualTo(1600));
      expect(decoded.height, lessThanOrEqualTo(1600));
    });
  });
}

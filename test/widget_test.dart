import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logbook/data/repositories/logbook_repository.dart';
import 'package:logbook/data/services/backup_service.dart';
import 'package:logbook/data/services/catalog_loader_service.dart';
import 'package:logbook/data/services/database_service.dart';
import 'package:logbook/data/services/excel_export_service.dart';
import 'package:logbook/data/services/photo_service.dart';
import 'package:logbook/main.dart';
import 'package:logbook/ui/view_models/app_view_model.dart';

void main() {
  testWidgets(
      'Yeni STAMP Onboarding (Karşılama -> Kategori -> Ana Sayfa) ve Modül geçişleri çalışır',
      (WidgetTester tester) async {
    late Directory tempDir;
    late DatabaseService dbService;
    late AppViewModel viewModel;

    await tester.runAsync(() async {
      DatabaseService.ensureFfiInitialized();
      tempDir = Directory.systemTemp.createTempSync('logbook_widget_test_');
      final dbPath = '${tempDir.path}${Platform.pathSeparator}widget_test.db';
      dbService = DatabaseService(customPath: dbPath);
      final photoService = PhotoService(customBaseDir: tempDir.path);
      final catalogLoader = CatalogLoaderService(dbService);
      final excelService = ExcelExportService();
      final backupService = BackupService(dbService, photoService);
      final repository = LogbookRepository(dbService);

      final b1Json =
          File('assets/catalogs/catalog_b1_v1.json').readAsStringSync();
      final b2Json =
          File('assets/catalogs/catalog_b2_v0.json').readAsStringSync();
      final ataJson =
          File('assets/catalogs/ata_chapters.json').readAsStringSync();
      await catalogLoader.loadCatalogFromJsonString(b1Json);
      await catalogLoader.loadCatalogFromJsonString(b2Json);
      await catalogLoader.loadAtaChaptersFromJsonString(ataJson);
      final _ = jsonDecode(ataJson);

      viewModel = AppViewModel(
        repository: repository,
        catalogLoader: catalogLoader,
        excelService: excelService,
        photoService: photoService,
        backupService: backupService,
      );
      await viewModel.initialize();
    });

    await tester.pumpWidget(LogbookApp(viewModel: viewModel));
    await tester.pumpAndSettle();

    // 1. Karşılama ekranı (STAMP logosu, TR/EN seçici, stamplogbook.app, telif satırı)
    expect(find.byKey(const Key('onboarding_stamp_logo')), findsOneWidget);
    expect(find.byKey(const Key('onboarding_website_link')), findsOneWidget);
    expect(find.text('stamplogbook.app'), findsOneWidget);

    // TR -> EN dil değişimi anında uygulanır
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to STAMP'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    // Tekrar TR'ye geç
    await tester.tap(find.text('TR'));
    await tester.pumpAndSettle();
    expect(find.text('STAMP\'a hoş geldin'), findsOneWidget);

    // Devam et butonuna dokun -> Lisans Kategorisi Seçimi (Adım 2)
    await tester.tap(find.byKey(const Key('onboarding_start_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Hangi lisans kategorisindesin?'), findsOneWidget);
    expect(find.byKey(const Key('select_b1_card')), findsOneWidget);
    expect(find.byKey(const Key('select_b2_card')), findsOneWidget);

    // 2. B1 kartına dokununca doğrudan Ana Sayfa açılır
    await tester.runAsync(() async {
      await viewModel.selectCategoryAndCompleteOnboarding('B1');
    });
    await tester.pumpAndSettle();

    // 3. Ana Sayfa (Home Hub): Logbook, Experience, Follow-Up, OJT Logbook kartları görünür
    expect(find.byKey(const Key('hub_card_logbook')), findsOneWidget);
    expect(find.byKey(const Key('hub_card_experience')), findsOneWidget);
    expect(find.byKey(const Key('hub_card_followup')), findsOneWidget);
    expect(find.byKey(const Key('hub_followup_quick_add_btn')), findsOneWidget);
    expect(find.byKey(const Key('hub_card_ojt_logbook')), findsOneWidget);

    // Follow-Up modülüne gir -> 4 sekme ve + Not FAB görünür, ev ikonuyla geri dönülür
    await tester.tap(find.byKey(const Key('hub_card_followup')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('followup_fab_add')), findsOneWidget);
    await tester.tap(find.byKey(const Key('followup_home_btn')));
    await tester.pumpAndSettle();

    // 4. Experience modülüne gir -> 4 sekme görünür
    await tester.tap(find.byKey(const Key('hub_card_experience')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('exp_manual_add_btn')), findsOneWidget);
    expect(find.byKey(const Key('exp_scan_add_btn')), findsOneWidget);

    // Sol üstteki ev ikonuna basarak Ana Sayfa'ya dön
    await tester.tap(find.byKey(const Key('exp_home_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hub_card_logbook')), findsOneWidget);

    // 5. Logbook modülüne gir -> 4 sekme görünür
    await tester.tap(find.byKey(const Key('hub_card_logbook')));
    await tester.pumpAndSettle();
    expect(find.text('05-00'), findsOneWidget);
    expect(find.text('Time limits/Maintenance checks'), findsOneWidget);

    await tester.runAsync(() async {
      await dbService.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });
  });
}

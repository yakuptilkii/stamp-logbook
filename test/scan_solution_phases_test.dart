import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:logbook/data/repositories/logbook_repository.dart';
import 'package:logbook/data/services/backup_service.dart';
import 'package:logbook/data/services/catalog_loader_service.dart';
import 'package:logbook/data/services/database_service.dart';
import 'package:logbook/data/services/document_profile_registry.dart';
import 'package:logbook/data/services/excel_export_service.dart';
import 'package:logbook/data/services/ocr_service.dart';
import 'package:logbook/data/services/photo_service.dart';
import 'package:logbook/data/services/scan_learning_service.dart';
import 'package:logbook/data/services/task_card_extractor.dart';
import 'package:logbook/ui/features/experience/atl_item_picker_sheet.dart';
import 'package:logbook/ui/features/experience/experience_item_form_screen.dart';
import 'package:logbook/ui/view_models/app_view_model.dart';
import 'package:path/path.dart' as p;

OcrResult _makeSpatialOcr({
  required List<OcrLine> lines,
  int width = 1131,
  int height = 1600,
}) {
  return OcrResult(
    rawText: lines.map((l) => l.text).join('\n'),
    rowText: MlKitOcrService.buildRowText(lines),
    lines: lines,
    blockCount: lines.length,
    lineCount: lines.length,
    imageWidth: width,
    imageHeight: height,
  );
}

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('stamp_phases_test_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('Faz 1 & Faz 2 & Faz 3: Konumsal Ayıklama, Profiller ve Onarım', () {
    test('TC-04 senaryosu: yatay başlık komşusu ("ATA") yoksayılır, alt hücre ("AYT", "0.5", "ENGINE OIL...") alınır', () {
      final ocr = _makeSpatialOcr(lines: const [
        OcrLine('TASK CARD', ui.Rect.fromLTWH(40, 30, 180, 28)),
        OcrLine('WO-260390', ui.Rect.fromLTWH(800, 32, 160, 26)),
        OcrLine('A/C REG', ui.Rect.fromLTWH(40, 90, 110, 22)),
        OcrLine('A/C TYPE', ui.Rect.fromLTWH(280, 90, 110, 22)),
        OcrLine('STATION', ui.Rect.fromLTWH(500, 90, 110, 22)),
        OcrLine('ATA', ui.Rect.fromLTWH(680, 90, 60, 22)),
        OcrLine('M/H', ui.Rect.fromLTWH(820, 90, 60, 22)),
        OcrLine('TC-DMC', ui.Rect.fromLTWH(40, 125, 110, 26)),
        OcrLine('A321', ui.Rect.fromLTWH(280, 125, 80, 26)),
        OcrLine('AYT', ui.Rect.fromLTWH(500, 125, 70, 26)),
        OcrLine('12', ui.Rect.fromLTWH(680, 125, 45, 26)),
        OcrLine('0.5', ui.Rect.fromLTWH(820, 125, 55, 26)),
        OcrLine('/ İŞ TANIMI', ui.Rect.fromLTWH(40, 190, 140, 24)),
        OcrLine(
          'ENGINE OIL - CHECK LEVEL AND REPLENISH',
          ui.Rect.fromLTWH(40, 230, 560, 26),
        ),
        OcrLine('DATE:', ui.Rect.fromLTWH(40, 360, 75, 22)),
        OcrLine('STAMP:', ui.Rect.fromLTWH(500, 360, 90, 22)),
      ]);

      final doc = TaskCardExtractor.extractDocument(ocr: ocr);
      expect(doc.documentType, ScanDocumentType.taskCard);
      expect(doc.items.length, 1);

      final res = doc.primary;
      expect(res.registration.value, 'TC-DMC');
      expect(res.acType.value, 'A321');
      expect(res.recordRef.value, 'WO-260390');
      expect(res.location.value, 'AYT');
      expect(res.ataChapter.value, '12');
      expect(res.durationHours.value, 0.5);
      expect(res.description.value, 'ENGINE OIL - CHECK LEVEL AND REPLENISH');
      // Kart imzasız -> tarih ve mühür uydurulmaz, boş kalır
      expect(res.date.value, isNull);
      expect(res.approverStamp.value, isNull);
    });

    test('ATL-05 senaryosu: ATL profili, ATL 7788 referansı, |ST -> IST & 11;48 -> 11:48 onarımı, P/N On etiketi reddi ve el yazısı Kontrol et bandı', () {
      final ocr = _makeSpatialOcr(lines: const [
        OcrLine('AIRCRAFT TECHNICAL LOG', ui.Rect.fromLTWH(40, 30, 380, 32)),
        OcrLine('Ne 007788', ui.Rect.fromLTWH(820, 32, 180, 30)),
        OcrLine('A/C REG', ui.Rect.fromLTWH(40, 95, 110, 22)),
        OcrLine('TC-DMD', ui.Rect.fromLTWH(40, 125, 110, 26)),
        OcrLine('A/C TYPE', ui.Rect.fromLTWH(240, 95, 110, 22)),
        OcrLine('A330', ui.Rect.fromLTWH(240, 125, 80, 26)),
        // Yanıltıcı uçuş sektörü tarihi başlıkta
        OcrLine('FLIGHT DATE: 2026-11-09', ui.Rect.fromLTWH(500, 95, 240, 22)),
        // Tablo sütun başlıkları
        OcrLine('REPORT', ui.Rect.fromLTWH(50, 210, 120, 24)),
        OcrLine('CORRECTIVE ACTION', ui.Rect.fromLTWH(410, 210, 240, 24)),
        OcrLine('RELEASE', ui.Rect.fromLTWH(840, 210, 140, 24)),
        // Madde 1 (dolu)
        OcrLine('ITEM 1', ui.Rect.fromLTWH(40, 260, 90, 22)),
        OcrLine('ATA 21', ui.Rect.fromLTWH(45, 295, 90, 22)),
        OcrLine('PACK 1 FAULT LIGHT ON', ui.Rect.fromLTWH(45, 330, 260, 22)),
        OcrLine(
          'TEM DEFERRED IAW MEL 21-51-01 AT 11;48 UTC',
          ui.Rect.fromLTWH(405, 290, 360, 24),
        ),
        OcrLine('P/N On: S/N On:', ui.Rect.fromLTWH(405, 370, 180, 20)),
        OcrLine('STATION: |ST', ui.Rect.fromLTWH(820, 270, 160, 22)),
        OcrLine('2026-11-10', ui.Rect.fromLTWH(820, 305, 140, 22)),
        OcrLine('STAMP: DMO 4239', ui.Rect.fromLTWH(820, 345, 180, 24)),
        // Madde 2 (boş basılı etiketlerden oluşuyor -> eklenmemeli)
        OcrLine('ITEM 2', ui.Rect.fromLTWH(40, 620, 90, 22)),
        OcrLine('ATA', ui.Rect.fromLTWH(45, 655, 60, 22)),
        OcrLine('P/N On: S/N On:', ui.Rect.fromLTWH(405, 710, 180, 20)),
      ]);

      final doc = TaskCardExtractor.extractDocument(ocr: ocr);
      expect(doc.documentType, ScanDocumentType.atl);
      expect(doc.detectedProfile, 'ATL');
      expect(doc.items.length, 1);

      final item = doc.primary;
      expect(item.recordRef.value, 'ATL 7788');
      expect(item.registration.value, 'TC-DMD');
      expect(item.acType.value, 'A330');
      expect(item.ataChapter.value, '21');
      expect(item.durationHours.value, isNull);
      expect(item.location.value, 'IST');
      expect(item.location.wasRepaired, isTrue);
      expect(item.location.band, ScanConfidenceBand.medium);
      expect(
        item.description.value,
        'TEM DEFERRED IAW MEL 21-51-01 AT 11:48 UTC',
      );
      expect(item.description.isHandwrittenSuspect, isTrue);
      expect(item.description.band, ScanConfidenceBand.medium);
      expect(item.date.value, DateTime(2026, 11, 10));
      expect(item.approverStamp.value, 'DMO 4239');
      expect(item.approverStamp.band, ScanConfidenceBand.medium);
    });

    test('ATL-02 (yalnızca 2. madde), ATL-03 (2 madde) ve ATL-04 (0 madde: NIL / SAME ITEM)', () {
      // ATL-02: Item 1 NIL, Item 2 geçerli
      final atl02 = _makeSpatialOcr(lines: const [
        OcrLine('TECHNICAL LOG', ui.Rect.fromLTWH(40, 30, 240, 28)),
        OcrLine('No 005120', ui.Rect.fromLTWH(850, 30, 150, 28)),
        OcrLine('TC-JNA', ui.Rect.fromLTWH(40, 90, 100, 24)),
        OcrLine('B737-800', ui.Rect.fromLTWH(200, 90, 120, 24)),
        OcrLine('REPORT', ui.Rect.fromLTWH(50, 180, 120, 24)),
        OcrLine('CORRECTIVE ACTION', ui.Rect.fromLTWH(410, 180, 230, 24)),
        OcrLine('RELEASE', ui.Rect.fromLTWH(840, 180, 140, 24)),
        OcrLine('ITEM 1', ui.Rect.fromLTWH(40, 240, 80, 22)),
        OcrLine('NIL', ui.Rect.fromLTWH(45, 280, 60, 22)),
        OcrLine('ITEM 2', ui.Rect.fromLTWH(40, 560, 80, 22)),
        OcrLine('ATA 32', ui.Rect.fromLTWH(45, 595, 80, 22)),
        OcrLine('NOSE WHEEL TIRE WORN', ui.Rect.fromLTWH(45, 630, 240, 22)),
        OcrLine('NOSE WHEEL REPLACED PER AMM', ui.Rect.fromLTWH(410, 610, 320, 24)),
        OcrLine('STATION: AYT', ui.Rect.fromLTWH(830, 610, 150, 22)),
        OcrLine('12.11.2026', ui.Rect.fromLTWH(830, 640, 120, 22)),
      ]);
      final res02 = TaskCardExtractor.extractDocument(ocr: atl02);
      expect(res02.items.length, 1);
      expect(res02.items.first.itemIndex, 2);
      expect(res02.items.first.ataChapter.value, '32');
      expect(res02.items.first.recordRef.value, 'ATL 5120');

      // ATL-03: 2 geçerli madde
      final atl03 = _makeSpatialOcr(lines: const [
        OcrLine('TECHNICAL LOG', ui.Rect.fromLTWH(40, 30, 240, 28)),
        OcrLine('ATL NO: 9012', ui.Rect.fromLTWH(840, 30, 160, 28)),
        OcrLine('TC-DMA', ui.Rect.fromLTWH(40, 90, 100, 24)),
        OcrLine('A320', ui.Rect.fromLTWH(200, 90, 80, 24)),
        OcrLine('REPORT', ui.Rect.fromLTWH(50, 180, 120, 24)),
        OcrLine('CORRECTIVE ACTION', ui.Rect.fromLTWH(410, 180, 230, 24)),
        OcrLine('RELEASE', ui.Rect.fromLTWH(840, 180, 140, 24)),
        OcrLine('ITEM 1', ui.Rect.fromLTWH(40, 240, 80, 22)),
        OcrLine('ATA 33', ui.Rect.fromLTWH(45, 275, 80, 22)),
        OcrLine('TAXI LIGHT INOP', ui.Rect.fromLTWH(45, 310, 180, 22)),
        OcrLine('LAMP REPLACED OPS CHECK OK', ui.Rect.fromLTWH(410, 290, 300, 22)),
        OcrLine('IST', ui.Rect.fromLTWH(840, 290, 60, 22)),
        OcrLine('ITEM 2', ui.Rect.fromLTWH(40, 560, 80, 22)),
        OcrLine('ATA 25', ui.Rect.fromLTWH(45, 595, 80, 22)),
        OcrLine('SEAT 14A RECLINE LOCKED', ui.Rect.fromLTWH(45, 630, 240, 22)),
        OcrLine('ACTUATOR CABLE ADJUSTED', ui.Rect.fromLTWH(410, 610, 280, 22)),
        OcrLine('ESB', ui.Rect.fromLTWH(840, 610, 60, 22)),
      ]);
      final res03 = TaskCardExtractor.extractDocument(ocr: atl03);
      expect(res03.items.length, 2);
      expect(res03.items[0].ataChapter.value, '33');
      expect(res03.items[1].ataChapter.value, '25');
      expect(res03.items[0].recordRef.value, 'ATL 9012');

      // ATL-04: 0 geçerli madde (NIL + SAME ITEM)
      final atl04 = _makeSpatialOcr(lines: const [
        OcrLine('TECHNICAL LOG', ui.Rect.fromLTWH(40, 30, 240, 28)),
        OcrLine('No 007799', ui.Rect.fromLTWH(850, 30, 150, 28)),
        OcrLine('REPORT', ui.Rect.fromLTWH(50, 180, 120, 24)),
        OcrLine('CORRECTIVE ACTION', ui.Rect.fromLTWH(410, 180, 230, 24)),
        OcrLine('RELEASE', ui.Rect.fromLTWH(840, 180, 140, 24)),
        OcrLine('ITEM 1', ui.Rect.fromLTWH(40, 240, 80, 22)),
        OcrLine('NO DEFECTS', ui.Rect.fromLTWH(45, 280, 140, 22)),
        OcrLine('ITEM 2', ui.Rect.fromLTWH(40, 560, 80, 22)),
        OcrLine('SAME ITEM', ui.Rect.fromLTWH(410, 580, 140, 22)),
      ]);
      final res04 = TaskCardExtractor.extractDocument(ocr: atl04);
      expect(res04.items, isEmpty);
      expect(res04.ignoredBlockReasons.length, 2);
    });

    test('Faz 3: Geçmiş kayıtla çakışan tescil (TC-DNA vs TC-DMA) Kontrol et olur ve katalog dışı ATA reddedilir', () {
      final ocr = _makeSpatialOcr(lines: const [
        OcrLine('TASK CARD', ui.Rect.fromLTWH(40, 30, 150, 24)),
        OcrLine('A/C REG: TC-DNA', ui.Rect.fromLTWH(40, 80, 200, 24)),
        OcrLine('ATA: 99', ui.Rect.fromLTWH(40, 120, 100, 24)),
        OcrLine('WO NO: WO-12345', ui.Rect.fromLTWH(40, 160, 200, 24)),
        OcrLine('DESCRIPTION: Brake wear pin check', ui.Rect.fromLTWH(40, 200, 380, 24)),
      ]);

      final res = TaskCardExtractor.extractDocument(
        ocr: ocr,
        context: const ExtractionContext(
          knownRegistrations: ['TC-DMA'],
          knownLocations: ['IST', 'AYT'],
        ),
      ).primary;

      expect(res.registration.value, 'TC-DNA');
      expect(res.registration.band, ScanConfidenceBand.medium);
      expect(res.registration.repairNote, contains('TC-DMA'));
      // 99 katalogda yok -> reddedilir
      expect(res.ataChapter.value, isNull);
    });
  });

  group('Faz 4 & Faz 6: Görsel Kalite Kontrolü ve JSON Çıktısı', () {
    test('K5 küçük görsel (800x600) ve K4 bulanık görsel OCR öncesi reddedilir', () async {
      // K5: kısa kenar < 1000 px
      final smallImg = img.Image(width: 800, height: 600);
      img.fill(smallImg, color: img.ColorRgb8(255, 255, 255));
      final smallFile = File(p.join(tempDir.path, 'k5_small.jpg'))
        ..writeAsBytesSync(img.encodeJpg(smallImg));

      const ocrService = MlKitOcrService();
      final smallRes = await ocrService.recognizeFile(smallFile.path);
      expect(smallRes.hasError, isTrue);
      expect(smallRes.errorCode, 'OCR-LOW-RES');

      // K4: büyük ama tamamen düz/bulanık görsel
      final blurryImg = img.Image(width: 1200, height: 1400);
      img.fill(blurryImg, color: img.ColorRgb8(235, 235, 235));
      final blurFile = File(p.join(tempDir.path, 'k4_blur.jpg'))
        ..writeAsBytesSync(img.encodeJpg(blurryImg));

      final blurRes = await ocrService.recognizeFile(blurFile.path);
      expect(blurRes.hasError, isTrue);
      expect(blurRes.errorCode, 'OCR-BLUR');

      // Net belge görüntüsü (keskin siyah çizgilerle simüle edilmiş) geçer
      final sharpImg = img.Image(width: 1200, height: 1400);
      img.fill(sharpImg, color: img.ColorRgb8(255, 255, 255));
      for (var y = 100; y < 900; y += 30) {
        img.fillRect(
          sharpImg,
          x1: 120,
          y1: y,
          x2: 960,
          y2: y + 4,
          color: img.ColorRgb8(10, 10, 10),
        );
      }
      final qSharp = MlKitOcrService.evaluateDecodedImage(sharpImg);
      expect(qSharp.isTooSmall, isFalse);
      expect(qSharp.isHardBlur, isFalse);
      expect(qSharp.sharpnessScore, greaterThan(110));
    });

    test('Faz 6 & Faz 7: JSON satır konumları roundtrip ve kullanıcı düzeltmesinden öğrenme', () {
      final ocr = _makeSpatialOcr(lines: const [
        OcrLine('STN', ui.Rect.fromLTWH(20, 40, 50, 20)),
        OcrLine('ADB', ui.Rect.fromLTWH(90, 40, 60, 20)),
      ]);
      final jsonStr = ocr.toPrettyJsonString();
      final decoded = OcrResult.fromJson(
        json.decode(jsonStr) as Map<String, dynamic>,
      );
      expect(decoded.lines.length, 2);
      expect(decoded.lines.first.box.left, 20);
      expect(decoded.lines.first.box.right, 70);

      var learned = const ScanLearningState();
      learned = learned.recordCorrection(
        ocr: ocr,
        fieldKey: 'location',
        savedValue: 'ADB',
      );
      expect(learned.frequentStations, contains('ADB'));
      expect(learned.learnedLabelAliases.containsKey('STN'), isFalse);

      // İkinci kez aynı düzeltme yapılınca profil kendini günceller (Faz 7)
      learned = learned.recordCorrection(
        ocr: ocr,
        fieldKey: 'location',
        savedValue: 'ADB',
      );
      expect(learned.learnedLabelAliases['STN'], 'location');
    });
  });

  group('Faz 2 & Faz 5 Widget Testleri: Çoklu ATL Seçici ve Onay Kapısı', () {
    testWidgets('Rapor 4 Böl. 5: Başarılı AI taraması uyarı çıkarmadan doğrudan doldurur; düşük güven uyarısı kaydetmeyi engellemez', (tester) async {
      late Directory dbDir;
      late AppViewModel vm;

      await tester.runAsync(() async {
        DatabaseService.ensureFfiInitialized();
        dbDir = Directory.systemTemp.createTempSync('stamp_approval_ui_');
        final dbService =
            DatabaseService(customPath: p.join(dbDir.path, 'test.db'));
        final photoService = PhotoService(customBaseDir: dbDir.path);
        final loader = CatalogLoaderService(dbService);
        final repo = LogbookRepository(dbService);

        await loader.loadAtaChaptersFromJsonString(
          File('assets/catalogs/ata_chapters.json').readAsStringSync(),
        );
        await loader.loadCatalogFromJsonString(
          File('assets/catalogs/catalog_b1_v1.json').readAsStringSync(),
        );
        await DocumentProfileRegistry.ensureLoaded();

        vm = AppViewModel(
          repository: repo,
          catalogLoader: loader,
          excelService: ExcelExportService(),
          photoService: photoService,
          backupService: BackupService(dbService, photoService),
        );
        await vm.initialize();
        await vm.selectCategoryAndCompleteOnboarding('B1');
      });

      // 1. Yüksek güvenli AI taraması doğrudan doldurulur, uyarı kartı ve "Belgeden kontrol et" görünmez
      const cleanAiExtraction = TaskCardExtractionResult(
        detectedProfile: 'AI_TASK_CARD',
        documentType: ScanDocumentType.taskCard,
        ataChapter: ScannedFieldResult(value: '32', confidence: 0.94),
        description: ScannedFieldResult(
          value: 'MAIN WHEEL ASSEMBLY REPLACED',
          confidence: 0.94,
        ),
        acReg: ScannedFieldResult(value: 'TC-JNA', confidence: 0.94),
        acType: ScannedFieldResult(value: 'A320', confidence: 0.94),
        location: ScannedFieldResult(value: 'IST', confidence: 0.94),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ExperienceItemFormScreen(
            key: const ValueKey('clean_ai_form'),
            viewModel: vm,
            scanExtraction: cleanAiExtraction,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('scan_review_queue_card')), findsNothing);
      expect(find.text('Belgeden kontrol et'), findsNothing);
      expect(find.byKey(const Key('free_form_ata_input')), findsOneWidget);
      final cleanSaveBtn = tester.widget<ElevatedButton>(
        find.byKey(const Key('save_experience_item_btn')),
      );
      expect(cleanSaveBtn.onPressed, isNotNull);

      // 2. Düşük güven / onarım içeren taramada bilgilendirme kartı görünür ama kaydetme engellenmez
      final lowConfExtraction = TaskCardExtractionResult(
        detectedProfile: 'ATL',
        documentType: ScanDocumentType.atl,
        ataChapter: const ScannedFieldResult(value: '21', confidence: 0.94),
        description: const ScannedFieldResult(
          value: 'PACK 1 VALVE CHECKED',
          confidence: 0.55,
          forceReview: true,
        ),
        location: const ScannedFieldResult(
          value: 'IST',
          confidence: 0.55,
          repairNote: '|ST → IST',
          forceReview: true,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ExperienceItemFormScreen(
            key: const ValueKey('low_conf_form'),
            viewModel: vm,
            scanExtraction: lowConfExtraction,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('scan_review_queue_card')), findsOneWidget);
      expect(find.text('Düşük Güvenli Alanlar (2)'), findsOneWidget);
      expect(find.text('Belgeden kontrol et'), findsNothing);

      final saveBtn = tester.widget<ElevatedButton>(
        find.byKey(const Key('save_experience_item_btn')),
      );
      expect(saveBtn.onPressed, isNotNull);
      expect(find.text('Onayla ve Kaydet'), findsOneWidget);

      // Uyarılar kapatılabilir
      await tester.tap(find.byKey(const Key('review_confirm_desc')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('review_confirm_location')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('scan_review_queue_card')), findsNothing);

      try {
        dbDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    testWidgets('AtlItemPickerSheet birden fazla maddeyi listeler ve seçili olanları döndürür', (tester) async {
      List<TaskCardExtractionResult>? chosen;
      final items = [
        const TaskCardExtractionResult(
          detectedProfile: 'ATL',
          documentType: ScanDocumentType.atl,
          itemIndex: 1,
          ataChapter: ScannedFieldResult(value: '33', confidence: 0.9),
          description: ScannedFieldResult(value: 'Taxi light replaced', confidence: 0.8),
        ),
        const TaskCardExtractionResult(
          detectedProfile: 'ATL',
          documentType: ScanDocumentType.atl,
          itemIndex: 2,
          ataChapter: ScannedFieldResult(value: '25', confidence: 0.9),
          description: ScannedFieldResult(value: 'Seat actuator adjusted', confidence: 0.8),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () async {
                  chosen = await showModalBottomSheet<List<TaskCardExtractionResult>>(
                    context: ctx,
                    isScrollControlled: true,
                    builder: (_) => AtlItemPickerSheet(
                      detectedProfile: 'ATL',
                      items: items,
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('ATL Sayfasında 2 Madde Bulundu'), findsOneWidget);
      // İlk maddeyi kaldır
      await tester.tap(find.byKey(const Key('atl_picker_item_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('atl_picker_confirm_btn')));
      await tester.pumpAndSettle();

      expect(chosen, isNotNull);
      expect(chosen!.length, 1);
      expect(chosen!.first.ataChapter.value, '25');
    });
  });
}

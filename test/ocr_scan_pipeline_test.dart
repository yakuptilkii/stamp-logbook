import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:logbook/data/services/ocr_service.dart';
import 'package:logbook/data/services/photo_service.dart';
import 'package:logbook/data/services/task_card_extractor.dart';
import 'package:logbook/data/services/task_card_scanner_service.dart';
import 'package:path/path.dart' as p;

class _FakeOcrService implements OcrService {
  final Future<OcrResult> Function(String path) handler;
  _FakeOcrService(this.handler);

  @override
  Future<OcrResult> recognizeFile(String inputPath) => handler(inputPath);
}

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('stamp_ocr_test_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  test('MlKitOcrService.normalizePath strips file:// URI cleanly', () {
    if (!Platform.isWindows) {
      expect(
        MlKitOcrService.normalizePath('file:///storage/emulated/0/tc.jpg'),
        '/storage/emulated/0/tc.jpg',
      );
    }
    expect(
      MlKitOcrService.normalizePath('C:\\photos\\tc.jpg'),
      'C:\\photos\\tc.jpg',
    );
  });

  test('MlKitOcrService.buildRowText joins separate blocks on same visual row', () {
    final lines = [
      // Etiketler ve değerler ML Kit tarafından farklı bloklarda (sırasız) dönmüş
      const OcrLine('WO-260311', ui.Rect.fromLTWH(320, 42, 90, 20)),
      const OcrLine('TC-DMA', ui.Rect.fromLTWH(90, 12, 80, 20)),
      const OcrLine('A/C REG:', ui.Rect.fromLTWH(10, 10, 70, 20)),
      const OcrLine('IST', ui.Rect.fromLTWH(430, 11, 40, 20)),
      const OcrLine('W/O NO:', ui.Rect.fromLTWH(240, 40, 70, 20)),
      const OcrLine('A320', ui.Rect.fromLTWH(190, 11, 50, 20)),
      const OcrLine('11.11.26', ui.Rect.fromLTWH(90, 41, 70, 20)),
      const OcrLine('DATE:', ui.Rect.fromLTWH(10, 40, 50, 20)),
      const OcrLine('ATA: 32-41', ui.Rect.fromLTWH(10, 72, 90, 20)),
      const OcrLine(
        'TASK DESCRIPTION: Nose landing gear steering check',
        ui.Rect.fromLTWH(10, 102, 300, 20),
      ),
    ];

    final rowText = MlKitOcrService.buildRowText(lines);
    expect(rowText, contains('A/C REG:  TC-DMA  A320  IST'));
    expect(rowText, contains('DATE:  11.11.26  W/O NO:  WO-260311'));

    final res = TaskCardExtractor.extractFromOcr(
      rowText: rowText,
      rawText: lines.map((l) => l.text).join('\n'),
    );
    expect(res.registration.value, 'TC-DMA');
    expect(res.acType.value, 'A320');
    expect(res.location.value, 'IST');
    expect(res.recordRef.value, 'WO-260311');
    expect(res.date.value, DateTime(2026, 11, 11));
    expect(res.ataChapter.value, '32');
    expect(res.description.value, 'Nose landing gear steering check');
  });

  test('MlKitOcrService reports missing or empty files without swallowing errors', () async {
    final ocr = MlKitOcrService();

    final missing = await ocr.recognizeFile(p.join(tempDir.path, 'yok.jpg'));
    expect(missing.hasError, isTrue);
    expect(missing.errorCode, 'OCR-FILE');
    expect(missing.log, isNotEmpty);

    final emptyFile = File(p.join(tempDir.path, 'bos.jpg'))..writeAsBytesSync([]);
    final emptyRes = await ocr.recognizeFile(emptyFile.path);
    expect(emptyRes.hasError, isTrue);
    expect(emptyRes.errorCode, 'OCR-EMPTY');
  });

  test('TaskCardScannerService runs full pipeline: OCR -> compressed photo -> extraction', () async {
    final testImg = img.Image(width: 2000, height: 1200);
    img.fill(testImg, color: img.ColorRgb8(245, 245, 245));
    final imgFile = File(p.join(tempDir.path, 'tc01.jpg'))
      ..writeAsBytesSync(img.encodeJpg(testImg, quality: 85));

    final photoService = PhotoService(customBaseDir: tempDir.path);
    final fakeOcr = _FakeOcrService((path) async {
      return const OcrResult(
        rawText: 'A/C REG:\nTC-DMA\nA320\nIST\nWO-260311\n11.11.26',
        rowText:
            'A/C REG: TC-DMA   STATION: IST   TYPE: A320\n'
            'W/O: WO-260311   DATE\n'
            '11.11.26   32-41\n'
            'M/H: 1,5\n'
            'DESCRIPTION: Main wheel assembly replacement and torque check.',
        blockCount: 6,
        lineCount: 4,
        elapsedMs: 42,
        log: ['OCR tamam: 6 blok'],
      );
    });

    final scanner = TaskCardScannerService(photoService, ocrService: fakeOcr);
    final session = await scanner.scanImageFile(imgFile.path);

    expect(session.hasError, isFalse);
    expect(session.savedImagePath, isNotNull);
    expect(File(session.savedImagePath!).existsSync(), isTrue);
    expect(session.ocr?.hasText, isTrue);

    expect(session.extraction.registration.value, 'TC-DMA');
    expect(session.extraction.acType.value, 'A320');
    expect(session.extraction.location.value, 'IST');
    expect(session.extraction.recordRef.value, 'WO-260311');
    expect(session.extraction.date.value, DateTime(2026, 11, 11));
    expect(session.extraction.ataChapter.value, '32');
    expect(session.extraction.durationHours.value, 1.5);
    expect(
      session.extraction.description.value,
      contains('Main wheel assembly replacement'),
    );
    expect(session.filledFieldCount, greaterThanOrEqualTo(7));
  });

  test('TaskCardExtractor avoids false positives on normal words, hyphenated dates, and non-digit refs', () {
    // 1. Lowercase "saw" or "van" must not become SAW/VAN airport code
    final prose = TaskCardExtractor.extractFromText(
      'Technician saw a van near hangar door on 11-11-26.\n'
      'W/O NO: WO-REQUIRED',
    );
    expect(prose.location.value, isNull);
    expect(prose.recordRef.value, isNull);
    expect(prose.ataChapter.value, isNull);
    expect(prose.date.value, DateTime(2026, 11, 11));

    // 2. Spaced registration TC DMA + ATL 4416 + inline TASK DESCRIPTION
    final atl = TaskCardExtractor.extractFromText(
      'ATL 4416  A/C TYPE： A321NEO  TC DMA  MEYDAN: ESB\n'
      'DATE: 11.11.2026  TASK DESCRIPTION: Cabin pressure controller reset\n'
      'DURATION: 2.0 HRS',
    );
    expect(atl.registration.value, 'TC-DMA');
    expect(atl.acType.value, 'A321NEO');
    expect(atl.location.value, 'ESB');
    expect(atl.recordRef.value, '4416');
    expect(atl.date.value, DateTime(2026, 11, 11));
    expect(atl.durationHours.value, 2.0);
    expect(atl.description.value, 'Cabin pressure controller reset');
  });
}

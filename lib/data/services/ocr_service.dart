import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// Bir satırın metni ve görseldeki piksel kutusu (sol, üst, sağ, alt).
class OcrLine {
  final String text;
  final ui.Rect box;

  const OcrLine(this.text, this.box);

  Map<String, Object?> toJson() => {
        'text': text,
        'left': double.parse(box.left.toStringAsFixed(1)),
        'top': double.parse(box.top.toStringAsFixed(1)),
        'right': double.parse(box.right.toStringAsFixed(1)),
        'bottom': double.parse(box.bottom.toStringAsFixed(1)),
      };

  factory OcrLine.fromJson(Map<String, dynamic> json) {
    final left = (json['left'] as num?)?.toDouble() ?? 0;
    final top = (json['top'] as num?)?.toDouble() ?? 0;
    final right = (json['right'] as num?)?.toDouble() ?? left;
    final bottom = (json['bottom'] as num?)?.toDouble() ?? top;
    return OcrLine(
      (json['text'] as String?) ?? '',
      ui.Rect.fromLTRB(left, top, right, bottom),
    );
  }
}

/// Görsel kalitesi analizi sonucu (Faz 4).
class ImageQualityReport {
  final int width;
  final int height;
  final double sharpnessScore;
  final bool isTooSmall;
  final bool isHardBlur;
  final bool isSoftBlur;
  final bool orientationBaked;

  const ImageQualityReport({
    required this.width,
    required this.height,
    required this.sharpnessScore,
    required this.isTooSmall,
    required this.isHardBlur,
    required this.isSoftBlur,
    this.orientationBaked = false,
  });

  int get shortEdge => math.min(width, height);
  bool get isRejected => isTooSmall || isHardBlur;
}

/// Tarama zincirindeki her halkanın çıktısını tutan sonuç.
///
/// Faz 4 ve Faz 6: satır koordinatları, görsel boyutu, uygulanan döndürme,
/// netlik skoru ve hata/log bilgisi burada taşınır.
class OcrResult {
  /// ML Kit'in döndürdüğü ham metin (blok sırasıyla).
  final String rawText;

  /// Satır kutularının dikey konumuna göre yeniden kurulmuş metin.
  final String rowText;

  /// Sayfa düzeni ve kırpma için tüm tanınan satır kutuları.
  final List<OcrLine> lines;

  final int blockCount;
  final int lineCount;
  final int imageWidth;
  final int imageHeight;
  final int appliedRotationDegrees;
  final double? sharpnessScore;
  final String? qualityWarning;

  /// EXIF veya 90/180/270° düzeltmesi uygulandıysa düzleştirilmiş görsel yolu.
  final String? effectiveImagePath;

  final int elapsedMs;
  final String? errorCode;
  final String? errorMessage;
  final List<String> log;

  const OcrResult({
    this.rawText = '',
    this.rowText = '',
    this.lines = const [],
    this.blockCount = 0,
    this.lineCount = 0,
    this.imageWidth = 0,
    this.imageHeight = 0,
    this.appliedRotationDegrees = 0,
    this.sharpnessScore,
    this.qualityWarning,
    this.effectiveImagePath,
    this.elapsedMs = 0,
    this.errorCode,
    this.errorMessage,
    this.log = const [],
  });

  bool get hasError => errorCode != null;
  bool get hasText => rawText.trim().isNotEmpty;
  bool get isVeryLowText =>
      !hasError && lineCount < 3 && rawText.trim().length < 20;

  OcrResult copyWith({
    String? rawText,
    String? rowText,
    List<OcrLine>? lines,
    int? blockCount,
    int? lineCount,
    int? imageWidth,
    int? imageHeight,
    int? appliedRotationDegrees,
    double? sharpnessScore,
    String? qualityWarning,
    String? effectiveImagePath,
    int? elapsedMs,
    String? errorCode,
    String? errorMessage,
    List<String>? log,
  }) {
    return OcrResult(
      rawText: rawText ?? this.rawText,
      rowText: rowText ?? this.rowText,
      lines: lines ?? this.lines,
      blockCount: blockCount ?? this.blockCount,
      lineCount: lineCount ?? this.lineCount,
      imageWidth: imageWidth ?? this.imageWidth,
      imageHeight: imageHeight ?? this.imageHeight,
      appliedRotationDegrees:
          appliedRotationDegrees ?? this.appliedRotationDegrees,
      sharpnessScore: sharpnessScore ?? this.sharpnessScore,
      qualityWarning: qualityWarning ?? this.qualityWarning,
      effectiveImagePath: effectiveImagePath ?? this.effectiveImagePath,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      errorCode: errorCode ?? this.errorCode,
      errorMessage: errorMessage ?? this.errorMessage,
      log: log ?? this.log,
    );
  }

  Map<String, Object?> toJson() => {
        'imageWidth': imageWidth,
        'imageHeight': imageHeight,
        'appliedRotationDegrees': appliedRotationDegrees,
        'sharpnessScore': sharpnessScore == null
            ? null
            : double.parse(sharpnessScore!.toStringAsFixed(1)),
        'qualityWarning': qualityWarning,
        'blockCount': blockCount,
        'lineCount': lineCount,
        'elapsedMs': elapsedMs,
        'errorCode': errorCode,
        'errorMessage': errorMessage,
        'lines': lines.map((l) => l.toJson()).toList(),
        'rawText': rawText,
        'rowText': rowText,
        'log': log,
      };

  factory OcrResult.fromJson(Map<String, dynamic> map) {
    final parsedLines = ((map['lines'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(OcrLine.fromJson)
        .toList();
    final raw = (map['rawText'] as String?) ??
        parsedLines.map((l) => l.text).join('\n');
    final row = (map['rowText'] as String?) ??
        MlKitOcrService.buildRowText(parsedLines);
    return OcrResult(
      rawText: raw,
      rowText: row,
      lines: parsedLines,
      blockCount: (map['blockCount'] as int?) ?? parsedLines.length,
      lineCount: (map['lineCount'] as int?) ?? parsedLines.length,
      imageWidth: (map['imageWidth'] as int?) ?? 0,
      imageHeight: (map['imageHeight'] as int?) ?? 0,
      appliedRotationDegrees: (map['appliedRotationDegrees'] as int?) ?? 0,
      sharpnessScore: (map['sharpnessScore'] as num?)?.toDouble(),
      qualityWarning: map['qualityWarning'] as String?,
      elapsedMs: (map['elapsedMs'] as int?) ?? 0,
      errorCode: map['errorCode'] as String?,
      errorMessage: map['errorMessage'] as String?,
      log: ((map['log'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  String toPrettyJsonString() =>
      const JsonEncoder.withIndent('  ').convert(toJson());
}

abstract class OcrService {
  Future<OcrResult> recognizeFile(String inputPath);
}

/// Google ML Kit (gömülü Latin modeli) + Faz 4 görsel kalite / yön / döndürme
/// kontrolleriyle cihaz üstü metin tanıma.
class MlKitOcrService implements OcrService {
  static const String logTag = '[STAMP-OCR]';
  static const int minShortEdgePx = 1000;
  static const double hardBlurThreshold = 45.0;
  static const double softBlurThreshold = 110.0;
  static const int minLinesBeforeRotateRetry = 10;

  final bool enableQualityGate;
  final bool enableRotationRetry;

  const MlKitOcrService({
    this.enableQualityGate = true,
    this.enableRotationRetry = true,
  });

  @override
  Future<OcrResult> recognizeFile(String inputPath) async {
    final log = <String>[];
    void step(String s) {
      log.add(s);
      debugPrint('$logTag $s');
    }

    final path = normalizePath(inputPath);
    step('gelen yol: $inputPath');
    if (path != inputPath) step('kullanılan yol: $path');

    final file = File(path);
    if (!file.existsSync()) {
      step('HATA: dosya yok');
      return OcrResult(
        errorCode: 'OCR-FILE',
        errorMessage: 'Görsel dosyası bulunamadı: $path',
        log: log,
      );
    }

    final size = await file.length();
    if (size == 0) {
      step('HATA: dosya 0 bayt');
      return OcrResult(
        errorCode: 'OCR-EMPTY',
        errorMessage: 'Görsel dosyası boş (0 bayt).',
        log: log,
      );
    }

    final bytes = await file.readAsBytes();
    final checkGate = enableQualityGate;
    final prep = await Isolate.run(() {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        return (
          quality: null as ImageQualityReport?,
          hasExifOrientation: false,
          exifBakedJpg: null as Uint8List?,
        );
      }
      final hasExif =
          decoded.exif.imageIfd.hasOrientation &&
          decoded.exif.imageIfd.orientation != 1;
      final baked = img.bakeOrientation(decoded);
      final q = evaluateDecodedImage(
        baked,
        orientationBaked: hasExif,
      );
      Uint8List? bakedBytes;
      if (hasExif && (!checkGate || !q.isRejected)) {
        bakedBytes = Uint8List.fromList(img.encodeJpg(baked, quality: 92));
      }
      return (
        quality: q as ImageQualityReport?,
        hasExifOrientation: hasExif,
        exifBakedJpg: bakedBytes,
      );
    });

    final quality = prep.quality;
    String workingPath = path;
    final tempFiles = <String>[];

    if (quality != null) {
      step(
        'boyut: ${size ~/ 1024} KB, ${quality.width}x${quality.height} px, '
        'netlik: ${quality.sharpnessScore.toStringAsFixed(1)}'
        '${prep.hasExifOrientation ? ' (EXIF yönü düzeltildi)' : ''}',
      );

      if (enableQualityGate) {
        if (quality.isTooSmall) {
          step('RED (OCR-LOW-RES): kısa kenar ${quality.shortEdge} px < $minShortEdgePx px');
          return OcrResult(
            imageWidth: quality.width,
            imageHeight: quality.height,
            sharpnessScore: quality.sharpnessScore,
            errorCode: 'OCR-LOW-RES',
            errorMessage:
                'Görsel çözünürlüğü çok düşük (${quality.width}×${quality.height} px; '
                'kısa kenar en az $minShortEdgePx px olmalı). Daha yakından ve düz çek.',
            log: log,
          );
        }
        if (quality.isHardBlur) {
          step('RED (OCR-BLUR): netlik ${quality.sharpnessScore.toStringAsFixed(1)} < $hardBlurThreshold');
          return OcrResult(
            imageWidth: quality.width,
            imageHeight: quality.height,
            sharpnessScore: quality.sharpnessScore,
            errorCode: 'OCR-BLUR',
            errorMessage:
                'Görsel çok bulanık görünüyor (netlik skoru ${quality.sharpnessScore.toStringAsFixed(0)}). '
                'Daha yakından, sabit ve düz çek.',
            log: log,
          );
        }
      }

      if (prep.exifBakedJpg != null) {
        final bakedPath = await _writeTempBytesJpg(prep.exifBakedJpg!, 'exif_baked');
        tempFiles.add(bakedPath);
        workingPath = bakedPath;
      }
    } else {
      step('boyut: ${size ~/ 1024} KB (piksel çözme atlandı)');
    }

    final qualityWarning = quality != null && quality.isSoftBlur
        ? 'Görsel hafif bulanık olabilir; doldurulan alanları dikkatle kontrol et.'
        : null;

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    String? keptRotatedPath;
    try {
      final totalSw = Stopwatch()..start();
      var bestAttempt = await _runSinglePass(
        recognizer: recognizer,
        imagePath: workingPath,
        angleDegrees: 0,
        width: quality?.width ?? 0,
        height: quality?.height ?? 0,
      );
      step(
        'OCR 0°: ${bestAttempt.blockCount} blok, ${bestAttempt.lines.length} satır, '
        '${bestAttempt.rawText.length} karakter',
      );

      // Faz 4: İlk okuma 10 satırdan az metin döndürürse 90°, 180°, 270° dene.
      if (enableRotationRetry &&
          quality != null &&
          bestAttempt.lines.length < minLinesBeforeRotateRetry) {
        final sourceBytesForRotate = prep.exifBakedJpg ?? bytes;
        for (final angle in const [90, 180, 270]) {
          final rotResult = await Isolate.run(() {
            final decoded = img.decodeImage(sourceBytesForRotate);
            if (decoded == null) return null;
            final rotated = img.copyRotate(decoded, angle: angle);
            return (
              bytes: Uint8List.fromList(img.encodeJpg(rotated, quality: 92)),
              width: rotated.width,
              height: rotated.height,
            );
          });
          if (rotResult == null) continue;
          final rotPath = await _writeTempBytesJpg(rotResult.bytes, 'rot_$angle');
          tempFiles.add(rotPath);
          final attempt = await _runSinglePass(
            recognizer: recognizer,
            imagePath: rotPath,
            angleDegrees: angle,
            width: rotResult.width,
            height: rotResult.height,
          );
          step(
            'OCR $angle°: ${attempt.blockCount} blok, ${attempt.lines.length} satır, '
            '${attempt.rawText.length} karakter',
          );
          final isBetter = attempt.lines.length > bestAttempt.lines.length ||
              (attempt.lines.length == bestAttempt.lines.length &&
                  attempt.rawText.length > bestAttempt.rawText.length);
          if (isBetter) {
            bestAttempt = attempt;
            keptRotatedPath = rotPath;
          }
        }
        if (bestAttempt.angleDegrees != 0) {
          step('Kazanan yön: ${bestAttempt.angleDegrees}° (${bestAttempt.lines.length} satır)');
        }
      }

      totalSw.stop();
      final finalEffectivePath =
          keptRotatedPath ?? (workingPath != path ? workingPath : null);
      if (finalEffectivePath != null) {
        // Kazanan geçici dosyayı temizlik listesinden çıkar ki preview ve crop kullanabilsin.
        tempFiles.remove(finalEffectivePath);
      }

      if (bestAttempt.rawText.trim().isEmpty) {
        step('UYARI: ML Kit boş metin döndürdü');
      } else if (bestAttempt.lines.length < 3) {
        step('UYARI: Çok az satır algılandı (${bestAttempt.lines.length})');
      }

      return OcrResult(
        rawText: bestAttempt.rawText,
        rowText: buildRowText(bestAttempt.lines),
        lines: bestAttempt.lines,
        blockCount: bestAttempt.blockCount,
        lineCount: bestAttempt.lines.length,
        imageWidth: bestAttempt.width,
        imageHeight: bestAttempt.height,
        appliedRotationDegrees: bestAttempt.angleDegrees,
        sharpnessScore: quality?.sharpnessScore,
        qualityWarning: bestAttempt.lines.length < 3 && bestAttempt.lines.isNotEmpty
            ? 'Görselden çok az satır okundu (${bestAttempt.lines.length} satır). Daha net bir çekim deneyebilirsiniz.'
            : qualityWarning,
        effectiveImagePath: finalEffectivePath,
        elapsedMs: totalSw.elapsedMilliseconds,
        log: log,
      );
    } on MissingPluginException catch (e, st) {
      step('HATA (MissingPluginException): $e');
      debugPrint('$logTag $st');
      return OcrResult(
        errorCode: 'OCR-PLUGIN',
        errorMessage: 'ML Kit eklentisi yüklenemedi: $e',
        log: log,
      );
    } on PlatformException catch (e, st) {
      step('HATA (PlatformException ${e.code}): ${e.message}');
      debugPrint('$logTag $st');
      return OcrResult(
        errorCode: 'OCR-PLATFORM',
        errorMessage: 'ML Kit hatası (${e.code}): ${e.message}',
        log: log,
      );
    } catch (e, st) {
      step('HATA (${e.runtimeType}): $e');
      debugPrint('$logTag $st');
      return OcrResult(
        errorCode: 'OCR-UNKNOWN',
        errorMessage: '$e',
        log: log,
      );
    } finally {
      await recognizer.close();
      for (final tmp in tempFiles) {
        try {
          final f = File(tmp);
          if (f.existsSync()) f.deleteSync();
        } catch (_) {}
      }
    }
  }

  static Future<
      ({
        String rawText,
        List<OcrLine> lines,
        int blockCount,
        int angleDegrees,
        int width,
        int height,
      })> _runSinglePass({
    required TextRecognizer recognizer,
    required String imagePath,
    required int angleDegrees,
    required int width,
    required int height,
  }) async {
    final input = InputImage.fromFilePath(imagePath);
    final recognized = await recognizer.processImage(input);
    final lines = <OcrLine>[];
    for (final block in recognized.blocks) {
      for (final line in block.lines) {
        final t = line.text.trim();
        if (t.isNotEmpty) lines.add(OcrLine(t, line.boundingBox));
      }
    }
    return (
      rawText: recognized.text,
      lines: lines,
      blockCount: recognized.blocks.length,
      angleDegrees: angleDegrees,
      width: width,
      height: height,
    );
  }

  static Future<String> _writeTempBytesJpg(Uint8List jpgBytes, String tag) async {
    final fileName =
        'stamp_ocr_${tag}_${DateTime.now().microsecondsSinceEpoch}.jpg';
    final path = p.join(Directory.systemTemp.path, fileName);
    await File(path).writeAsBytes(jpgBytes, flush: true);
    return path;
  }

  /// Byte dizisinden görsel kalitesini ölçer (unit test ve ön kontrol için saf Dart).
  static ImageQualityReport? analyzeBytesQuality(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final hasExif =
        decoded.exif.imageIfd.hasOrientation &&
        decoded.exif.imageIfd.orientation != 1;
    final baked = img.bakeOrientation(decoded);
    return evaluateDecodedImage(baked, orientationBaked: hasExif);
  }

  /// Çözülmüş ve EXIF yönü düzeltilmiş görsel üzerinde çözünürlük + Laplacian
  /// netlik skoru hesaplar. Beyaz belge kenar boşlukları yüzünden yanlış
  /// bulanıklık uyarısı vermemek için en aktif %25'lik karoların Laplacian
  /// varyans ortalamasını kullanır.
  static ImageQualityReport evaluateDecodedImage(
    img.Image image, {
    bool orientationBaked = false,
  }) {
    final w = image.width;
    final h = image.height;
    final shortEdge = math.min(w, h);
    final isTooSmall = shortEdge < minShortEdgePx;

    // Netlik hesabını hızlandırmak için uzun kenarı en fazla 600 px ölçekle.
    final sample = (w > 600 || h > 600)
        ? img.copyResize(
            image,
            width: w >= h ? 600 : null,
            height: h > w ? 600 : null,
          )
        : image;

    final sw = sample.width;
    final sh = sample.height;
    if (sw < 16 || sh < 16) {
      return ImageQualityReport(
        width: w,
        height: h,
        sharpnessScore: 0.0,
        isTooSmall: isTooSmall,
        isHardBlur: true,
        isSoftBlur: false,
        orientationBaked: orientationBaked,
      );
    }

    // Gri tonlama tamponu
    final gray = Float64List(sw * sh);
    for (var y = 0; y < sh; y++) {
      for (var x = 0; x < sw; x++) {
        final px = sample.getPixel(x, y);
        gray[y * sw + x] = 0.299 * px.r + 0.587 * px.g + 0.114 * px.b;
      }
    }

    const gridCols = 8;
    const gridRows = 8;
    final tileVariances = <double>[];
    final tileW = math.max(3, sw ~/ gridCols);
    final tileH = math.max(3, sh ~/ gridRows);

    for (var gy = 0; gy < gridRows; gy++) {
      final yStart = math.max(1, gy * tileH);
      final yEnd = math.min(sh - 1, (gy + 1) * tileH);
      for (var gx = 0; gx < gridCols; gx++) {
        final xStart = math.max(1, gx * tileW);
        final xEnd = math.min(sw - 1, (gx + 1) * tileW);
        var count = 0;
        var sum = 0.0;
        var sumSq = 0.0;
        for (var y = yStart; y < yEnd; y++) {
          final rowOffset = y * sw;
          for (var x = xStart; x < xEnd; x++) {
            final idx = rowOffset + x;
            final lap =
                4.0 * gray[idx] -
                gray[idx - 1] -
                gray[idx + 1] -
                gray[idx - sw] -
                gray[idx + sw];
            sum += lap;
            sumSq += lap * lap;
            count++;
          }
        }
        if (count > 0) {
          final mean = sum / count;
          final variance = math.max(0.0, (sumSq / count) - (mean * mean));
          tileVariances.add(variance);
        }
      }
    }

    if (tileVariances.isEmpty) {
      return ImageQualityReport(
        width: w,
        height: h,
        sharpnessScore: 0.0,
        isTooSmall: isTooSmall,
        isHardBlur: true,
        isSoftBlur: false,
        orientationBaked: orientationBaked,
      );
    }

    tileVariances.sort((a, b) => b.compareTo(a));
    final topCount = math.max(1, (tileVariances.length * 0.25).ceil());
    final topMeanVar =
        tileVariances.take(topCount).reduce((a, b) => a + b) / topCount;

    return ImageQualityReport(
      width: w,
      height: h,
      sharpnessScore: topMeanVar,
      isTooSmall: isTooSmall,
      isHardBlur: topMeanVar < hardBlurThreshold,
      isSoftBlur:
          topMeanVar >= hardBlurThreshold && topMeanVar < softBlurThreshold,
      orientationBaked: orientationBaked,
    );
  }

  static String normalizePath(String pStr) {
    if (pStr.startsWith('file://')) {
      try {
        return Uri.parse(pStr).toFilePath();
      } catch (_) {
        return pStr.substring('file://'.length);
      }
    }
    return pStr;
  }

  /// Satırları dikey merkezlerine göre görsel satırlarda toplar ve her satırı
  /// soldan sağa birleştirir.
  static String buildRowText(List<OcrLine> lines) {
    if (lines.isEmpty) return '';
    final sorted = [...lines]
      ..sort((a, b) => a.box.center.dy.compareTo(b.box.center.dy));

    final rows = <List<OcrLine>>[];
    for (final line in sorted) {
      if (rows.isNotEmpty) {
        final row = rows.last;
        final ref = row.first.box;
        final tolerance =
            (ref.height < line.box.height ? ref.height : line.box.height) *
                0.6;
        if ((line.box.center.dy - ref.center.dy).abs() <= tolerance) {
          row.add(line);
          continue;
        }
      }
      rows.add([line]);
    }

    return rows.map((row) {
      row.sort((a, b) => a.box.left.compareTo(b.box.left));
      return row.map((l) => l.text).join('  ');
    }).join('\n');
  }
}

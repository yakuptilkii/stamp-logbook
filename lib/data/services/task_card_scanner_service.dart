import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'document_profile_registry.dart';
import 'ocr_service.dart';
import 'photo_service.dart';
import 'task_card_extractor.dart';

class TaskCardScanSessionResult {
  final String? originalImagePath;
  final String? effectiveImagePath;
  final String? savedImagePath;
  final DocumentExtractionResult documentExtraction;

  /// OCR halkasının çıktısı (ham metin, satır konumları, log, hata kodu).
  final OcrResult? ocr;

  const TaskCardScanSessionResult({
    this.originalImagePath,
    this.effectiveImagePath,
    this.savedImagePath,
    required this.documentExtraction,
    this.ocr,
  });

  TaskCardExtractionResult get extraction => documentExtraction.primary;
  List<TaskCardExtractionResult> get items => documentExtraction.items;
  ScanDocumentType get documentType => documentExtraction.documentType;
  bool get hasMultipleItems => documentExtraction.hasMultipleItems;

  String? get savedPhotoPath => savedImagePath;
  String? get displayImagePath =>
      effectiveImagePath ?? savedImagePath ?? originalImagePath;

  bool get hasError => ocr?.hasError ?? false;
  bool get isVeryLowText => ocr?.isVeryLowText ?? false;
  int get filledFieldCount => extraction.toConfidenceMap().length;
}

/// Tarama zinciri:
/// 1. görsel seçimi (kamerada DocumentScanner + galeride EXIF korunumu) →
/// 2. çözünürlük / netlik kalite kontrolü (Faz 4) →
/// 3. gerekiyorsa 90/180/270° döndürerek ML Kit OCR (Faz 4) →
/// 4. JSON belge profili + konumsal ayıklama + onarım (Faz 1–3) →
/// 5. çoklu ATL seçimi / onay ekranı (Faz 2 & Faz 5).
class TaskCardScannerService {
  static const String logTag = MlKitOcrService.logTag;

  final PhotoService _photoService;
  final OcrService _ocrService;

  TaskCardScannerService(this._photoService, {OcrService? ocrService})
      : _ocrService = ocrService ?? const MlKitOcrService();

  /// Adım 1: Kamera (belge tarayıcı) ya da galeriden orijinal görsel seçer.
  Future<String?> pickImagePath({required bool fromCamera}) async {
    final originalPath = await _photoService.pickOriginalImagePath(
      fromCamera: fromCamera,
    );
    debugPrint(
      '$logTag 1. görsel seçildi (${fromCamera ? 'kamera' : 'galeri'}): '
      '${originalPath ?? 'iptal'}',
    );
    return originalPath;
  }

  Future<TaskCardScanSessionResult?> scanTaskCard({
    required bool fromCamera,
    String? ocrTextOverride,
    ExtractionContext context = const ExtractionContext(),
  }) async {
    final originalPath = await pickImagePath(fromCamera: fromCamera);
    if (originalPath == null) return null;

    return scanImageFile(
      originalPath,
      ocrTextOverride: ocrTextOverride,
      context: context,
    );
  }

  /// Var olan bir görsel dosyasını tarar (seçim adımı dışında tüm zincir).
  Future<TaskCardScanSessionResult> scanImageFile(
    String imagePath, {
    String? ocrTextOverride,
    ExtractionContext context = const ExtractionContext(),
  }) async {
    await DocumentProfileRegistry.ensureLoaded();

    final OcrResult ocr;
    if (ocrTextOverride != null) {
      ocr = OcrResult(
        rawText: ocrTextOverride,
        rowText: ocrTextOverride,
        log: const ['metin dışarıdan verildi (OCR atlandı)'],
      );
    } else {
      ocr = await _ocrService.recognizeFile(imagePath);
    }

    final normalizedSource =
        ocr.effectiveImagePath ?? MlKitOcrService.normalizePath(imagePath);

    // Kanıt fotoğrafı: OCR + yön düzeltmesi bittikten sonra kopyalanır.
    String? savedPath;
    if (!ocr.hasError) {
      try {
        savedPath = await _photoService.compressAndSaveFile(normalizedSource);
      } catch (e, st) {
        debugPrint('$logTag HATA fotoğraf kaydı: $e\n$st');
      }
    }

    final effectiveContext = ocr.qualityWarning != null
        ? ExtractionContext(
            validAtaChapters: context.validAtaChapters,
            knownLocations: context.knownLocations,
            knownRegistrations: context.knownRegistrations,
            knownAcTypes: context.knownAcTypes,
            knownSupervisors: context.knownSupervisors,
            learnedLabelAliases: context.learnedLabelAliases,
            hasQualityWarning: true,
          )
        : context;

    final docExtraction = TaskCardExtractor.extractDocument(
      ocr: ocr,
      context: effectiveContext,
    );

    debugPrint(
      '$logTag 5. ayıklayıcı (${docExtraction.detectedProfile}, '
      '${docExtraction.items.length} madde): '
      '${jsonEncode(extractionToJson(docExtraction.primary))}',
    );

    return TaskCardScanSessionResult(
      originalImagePath: imagePath,
      effectiveImagePath: ocr.effectiveImagePath,
      savedImagePath: savedPath,
      documentExtraction: docExtraction,
      ocr: ocr,
    );
  }

  Future<TaskCardScanSessionResult?> pickAndScanTaskCard({
    required bool fromCamera,
    String? ocrTextOverride,
    ExtractionContext context = const ExtractionContext(),
  }) {
    return scanTaskCard(
      fromCamera: fromCamera,
      ocrTextOverride: ocrTextOverride,
      context: context,
    );
  }

  /// Teşhis ekranı için: görsel seç, OCR + konumsal belge ayıklamayı çalıştır.
  Future<
      ({
        String path,
        OcrResult ocr,
        DocumentExtractionResult documentExtraction,
        TaskCardExtractionResult extraction,
      })?> pickAndDiagnose({
    required bool fromCamera,
    ExtractionContext context = const ExtractionContext(),
  }) async {
    await DocumentProfileRegistry.ensureLoaded();
    final path = await _photoService.pickOriginalImagePath(
      fromCamera: fromCamera,
      useDocumentScannerForCamera: false,
    );
    if (path == null) return null;
    final ocr = await _ocrService.recognizeFile(path);
    final doc = TaskCardExtractor.extractDocument(ocr: ocr, context: context);
    return (
      path: ocr.effectiveImagePath ?? path,
      ocr: ocr,
      documentExtraction: doc,
      extraction: doc.primary,
    );
  }

  TaskCardScanSessionResult scanFromText(
    String ocrText, {
    ExtractionContext context = const ExtractionContext(),
  }) {
    final doc = TaskCardExtractor.extractDocumentFromText(
      ocrText,
      context: context,
    );
    return TaskCardScanSessionResult(
      documentExtraction: doc,
    );
  }

  TaskCardExtractionResult analyzeOcrText(
    String ocrText, {
    ExtractionContext context = const ExtractionContext(),
  }) {
    return TaskCardExtractor.extractFromText(ocrText, context: context);
  }

  static Map<String, Object?> extractionToJson(TaskCardExtractionResult r) {
    Map<String, Object?> f<T>(ScannedFieldResult<T> x) => {
          'value': x.value is DateTime
              ? (x.value as DateTime).toIso8601String().substring(0, 10)
              : x.value,
          'conf': x.confidence,
          'band': x.band.name,
          if (x.sourceText != null) 'sourceText': x.sourceText,
          if (x.repairNote != null) 'repairNote': x.repairNote,
          if (x.sourceBox != null)
            'box': [
              double.parse(x.sourceBox!.left.toStringAsFixed(1)),
              double.parse(x.sourceBox!.top.toStringAsFixed(1)),
              double.parse(x.sourceBox!.right.toStringAsFixed(1)),
              double.parse(x.sourceBox!.bottom.toStringAsFixed(1)),
            ],
        };
    return {
      'profile': r.detectedProfile,
      'documentType': r.documentType.name,
      'itemIndex': r.itemIndex,
      'registration': f(r.registration),
      'date': f(r.date),
      'ac_type': f(r.acType),
      'ata': f(r.ataChapter),
      'ref': f(r.recordRef),
      'description': f(r.description),
      'location': f(r.location),
      'duration_h': f(r.durationHours),
      'approver_stamp': f(r.approverStamp),
    };
  }

  static Map<String, Object?> sessionToDebugJson({
    required OcrResult ocr,
    required DocumentExtractionResult documentExtraction,
  }) {
    return {
      'ocr': ocr.toJson(),
      'extraction': {
        'documentType': documentExtraction.documentType.name,
        'detectedProfile': documentExtraction.detectedProfile,
        'ignoredBlocks': documentExtraction.ignoredBlockReasons,
        'items': [
          for (final item in documentExtraction.items) extractionToJson(item),
        ],
      },
    };
  }
}

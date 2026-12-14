import 'dart:math' as math;
import 'dart:ui' as ui;

import 'document_profile_registry.dart';
import 'ocr_service.dart';
import 'spatial_document_extractor.dart';

enum ScanConfidenceBand {
  high,
  medium,
  low,
}

typedef FieldConfidenceBand = ScanConfidenceBand;

class ScannedFieldResult<T> {
  final T? value;
  final double confidence; // 0.0 to 1.0

  /// Belgede değerin okunduğu piksel koordinat kutusu (Faz 5 büyütme için).
  final ui.Rect? sourceBox;

  /// Belgeden okunan ham metin (onarım öncesi).
  final String? sourceText;

  /// Faz 3 onarım veya geçmiş kayıt uyarısı açıklaması (ör. "|ST → IST").
  final String? repairNote;

  /// El yazısı / onarım / şüpheli okuma nedeniyle "Kontrol et" zorunluluğu.
  final bool forceReview;

  /// El yazısından geldiği düşünülen alan (ATL açıklaması, mühür vb.).
  final bool isHandwrittenSuspect;

  const ScannedFieldResult({
    required this.value,
    required this.confidence,
    ScanConfidenceBand? band,
    this.sourceBox,
    this.sourceText,
    this.repairNote,
    this.forceReview = false,
    this.isHandwrittenSuspect = false,
  });

  const ScannedFieldResult.empty()
      : value = null,
        confidence = 0.0,
        sourceBox = null,
        sourceText = null,
        repairNote = null,
        forceReview = false,
        isHandwrittenSuspect = false;

  bool get hasValue => value != null;

  bool get wasRepaired => repairNote != null && repairNote!.isNotEmpty;

  bool get needsUserCheck =>
      value != null &&
      (forceReview ||
          isHandwrittenSuspect ||
          wasRepaired ||
          (confidence >= 0.65 && confidence < 0.85));

  bool get requiresReview => needsUserCheck;

  bool get isHighConfidence =>
      value != null &&
      !forceReview &&
      !isHandwrittenSuspect &&
      !wasRepaired &&
      confidence >= 0.85;

  bool get shouldAutoFill =>
      value != null &&
      (forceReview ||
          isHandwrittenSuspect ||
          wasRepaired ||
          confidence >= 0.65);

  ScanConfidenceBand get band {
    if (value == null) return ScanConfidenceBand.low;
    if (isHighConfidence) return ScanConfidenceBand.high;
    if (needsUserCheck) return ScanConfidenceBand.medium;
    return ScanConfidenceBand.low;
  }

  ScannedFieldResult<T> copyWith({
    T? value,
    double? confidence,
    ui.Rect? sourceBox,
    String? sourceText,
    String? repairNote,
    bool? forceReview,
    bool? isHandwrittenSuspect,
  }) {
    return ScannedFieldResult<T>(
      value: value ?? this.value,
      confidence: confidence ?? this.confidence,
      sourceBox: sourceBox ?? this.sourceBox,
      sourceText: sourceText ?? this.sourceText,
      repairNote: repairNote ?? this.repairNote,
      forceReview: forceReview ?? this.forceReview,
      isHandwrittenSuspect: isHandwrittenSuspect ?? this.isHandwrittenSuspect,
    );
  }
}

typedef ExtractedField<T> = ScannedFieldResult<T>;

/// Faz 3 ve Faz 7: kullanıcının defter kataloğu ve önceki kayıt bağlamı.
class ExtractionContext {
  final Set<String> validAtaChapters;
  final Iterable<String> knownLocations;
  final Iterable<String> knownRegistrations;
  final Iterable<String> knownAcTypes;
  final List<String> knownSupervisors;
  final Map<String, String> learnedLabelAliases;
  final bool hasQualityWarning;

  const ExtractionContext({
    this.validAtaChapters = TaskCardExtractor.validAtaChapters,
    this.knownLocations = const [],
    this.knownRegistrations = const [],
    this.knownAcTypes = const [],
    this.knownSupervisors = const [],
    this.learnedLabelAliases = const {},
    this.hasQualityWarning = false,
  });

  List<String> mergedLocations(List<String> profileAirports) {
    final seen = <String>{};
    final out = <String>[];
    for (final raw in [...profileAirports, ...knownLocations]) {
      final norm = raw.trim().toUpperCase();
      if (norm.length == 3 && seen.add(norm)) {
        out.add(norm);
      }
    }
    return out;
  }
}

class TaskCardExtractionResult {
  final String detectedProfile;
  final ScanDocumentType documentType;
  final int itemIndex;
  final String rawText;
  final ScannedFieldResult<String> registration;
  final ScannedFieldResult<DateTime> date;
  final ScannedFieldResult<String> acType;
  final ScannedFieldResult<String> ataChapter;
  final ScannedFieldResult<String> recordRef;
  final ScannedFieldResult<String> description;
  final ScannedFieldResult<String> location;
  final ScannedFieldResult<double> durationHours;
  final ScannedFieldResult<String> approverStamp;

  const TaskCardExtractionResult({
    this.detectedProfile = 'GENERIC',
    this.documentType = ScanDocumentType.generic,
    this.itemIndex = 1,
    this.rawText = '',
    ScannedFieldResult<String>? registration,
    ScannedFieldResult<String>? acReg,
    this.date = const ScannedFieldResult.empty(),
    ScannedFieldResult<String>? acType,
    ScannedFieldResult<String>? acModel,
    ScannedFieldResult<String>? ataChapter,
    ScannedFieldResult<String>? ataCode,
    ScannedFieldResult<String>? recordRef,
    ScannedFieldResult<String>? refNo,
    this.description = const ScannedFieldResult.empty(),
    this.location = const ScannedFieldResult.empty(),
    this.durationHours = const ScannedFieldResult.empty(),
    this.approverStamp = const ScannedFieldResult.empty(),
  })  : registration =
            registration ?? acReg ?? const ScannedFieldResult.empty(),
        acType = acType ?? acModel ?? const ScannedFieldResult.empty(),
        ataChapter =
            ataChapter ?? ataCode ?? const ScannedFieldResult.empty(),
        recordRef = recordRef ?? refNo ?? const ScannedFieldResult.empty();

  ScannedFieldResult<String> get ataCode => ataChapter;
  ScannedFieldResult<String> get acModel => acType;
  ScannedFieldResult<String> get acReg => registration;
  ScannedFieldResult<String> get refNo => recordRef;

  int get reviewRequiredCount {
    var count = 0;
    for (final f in <ScannedFieldResult<dynamic>>[
      ataChapter,
      description,
      date,
      acType,
      registration,
      location,
      recordRef,
      durationHours,
      approverStamp,
    ]) {
      if (f.band == ScanConfidenceBand.medium) count++;
    }
    return count;
  }

  Map<String, double> toConfidenceMap() {
    return {
      if (registration.value != null) 'registration': registration.confidence,
      if (date.value != null) 'date': date.confidence,
      if (acType.value != null) 'ac_type': acType.confidence,
      if (ataChapter.value != null) 'ata_chapter': ataChapter.confidence,
      if (recordRef.value != null) 'record_ref': recordRef.confidence,
      if (description.value != null) 'description': description.confidence,
      if (location.value != null) 'location': location.confidence,
      if (durationHours.value != null) 'duration_h': durationHours.confidence,
      if (approverStamp.value != null) 'approver_stamp': approverStamp.confidence,
    };
  }
}

/// Birden fazla ATL maddesini veya tekli Task Card sonucunu taşıyan belge çıktısı.
class DocumentExtractionResult {
  final ScanDocumentType documentType;
  final String detectedProfile;
  final List<TaskCardExtractionResult> items;
  final List<String> ignoredBlockReasons;

  const DocumentExtractionResult({
    required this.documentType,
    required this.detectedProfile,
    required this.items,
    this.ignoredBlockReasons = const [],
  });

  bool get hasMultipleItems => items.length > 1;
  bool get isEmptyDocument => items.isEmpty;

  TaskCardExtractionResult get primary => items.isNotEmpty
      ? items.first
      : TaskCardExtractionResult(
          detectedProfile: detectedProfile,
          documentType: documentType,
        );

  TaskCardExtractionResult get primaryItem => primary;
}

/// Faz 3: ML Kit'in öngörülebilir karakter karışmalarını alan türüne göre onarır.
class OcrRepairHelper {
  /// Saat içindeki `;` ayıracını `:` yapar (ör. `11;48` → `11:48`).
  static String repairClockTimes(String text) {
    var out = text.replaceAllMapped(
      RegExp(r'\b([01]?\d|2[0-3]);([0-5]\d)\b'),
      (m) => '${m.group(1)}:${m.group(2)}',
    );
    out = out.replaceAllMapped(
      RegExp(
        r'\b(TIME|SAAT|UTC|GMT|AT)\s*[:=]?\s*([01]?\d|2[0-3])\.([0-5]\d)\b',
        caseSensitive: false,
      ),
      (m) => '${m.group(1)} ${m.group(2)}:${m.group(3)}',
    );
    return out;
  }

  /// Sayı beklenen yerde harf karışmalarını düzeltir: O→0, l/I→1, S→5.
  static String repairDigits(String raw) {
    final buf = StringBuffer();
    for (final ch in raw.split('')) {
      buf.write(switch (ch) {
        'O' || 'o' || 'Q' || 'D' => '0',
        'I' || 'l' || '|' => '1',
        'S' || 's' => '5',
        'B' => '8',
        ',' => '.',
        _ => ch,
      });
    }
    return buf.toString();
  }

  /// Harf beklenen yerde rakam/sembol karışmalarını düzeltir: |→I, 1→I, 0→O, 5→S.
  static String repairLetters(String raw) {
    final buf = StringBuffer();
    for (final ch in raw.split('')) {
      buf.write(switch (ch) {
        '|' || '1' || '!' => 'I',
        '0' => 'O',
        '5' => 'S',
        '8' => 'B',
        _ => ch,
      });
    }
    return buf.toString();
  }

  static int levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 0; i < a.length; i++) {
      final curr = List<int>.filled(b.length + 1, 0);
      curr[0] = i + 1;
      for (var j = 0; j < b.length; j++) {
        final cost = a[i] == b[j] ? 0 : 1;
        curr[j + 1] = math.min(
          math.min(curr[j] + 1, prev[j + 1] + 1),
          prev[j] + cost,
        );
      }
      prev = curr;
    }
    return prev[b.length];
  }

  /// İstasyon kodunu doğrular ve bilinen istasyonlarla 1 karakter uzaksa onarır.
  static ScannedFieldResult<String>? validateOrRepairLocation({
    required String rawToken,
    required DocumentProfilesConfig config,
    required Iterable<String> knownLocations,
    required bool hasStationLabel,
    ui.Rect? sourceBox,
  }) {
    final trimmed = rawToken.trim().replaceAll(RegExp(r'^[:=\-.,]+|[:=\-.,]+$'), '');
    if (trimmed.isEmpty) return null;

    // İmal/etiket veya 3 harfli olmayan kalıntıları hızlıca ele.
    if (config.isKnownLabelText(trimmed)) return null;

    final repairedPipe = trimmed.replaceAll('|', 'I').toUpperCase();
    final repairedAlpha = repairLetters(trimmed).toUpperCase();

    for (final candidate in [repairedPipe, repairedAlpha]) {
      if (!RegExp(r'^[A-Z]{3}$').hasMatch(candidate)) continue;
      if (config.nonStationWords.contains(candidate) ||
          config.isKnownLabelText(candidate)) {
        continue;
      }
      if (knownLocations.contains(candidate)) {
        final modified = candidate != trimmed.toUpperCase();
        return ScannedFieldResult(
          value: candidate,
          confidence: modified ? 0.78 : (hasStationLabel ? 0.94 : 0.78),
          sourceBox: sourceBox,
          sourceText: trimmed,
          repairNote: modified ? '$trimmed → $candidate' : null,
          forceReview: modified,
        );
      }
    }

    // 1 harf mesafesiyle bilinen istasyon araması (ör. |ST → IST, 1ST → IST, AVT → AYT)
    if (hasStationLabel || trimmed.contains('|')) {
      final base = repairedAlpha.toUpperCase();
      if (RegExp(r'^[A-Z]{3}$').hasMatch(base) &&
          !config.nonStationWords.contains(base) &&
          !config.isKnownLabelText(base)) {
        String? bestMatch;
        var tie = false;
        for (final known in knownLocations) {
          if (levenshtein(base, known) == 1) {
            if (bestMatch == null) {
              bestMatch = known;
            } else {
              tie = true;
              break;
            }
          }
        }
        if (bestMatch != null && !tie) {
          return ScannedFieldResult(
            value: bestMatch,
            confidence: 0.76,
            sourceBox: sourceBox,
            sourceText: trimmed,
            repairNote: '$trimmed → $bestMatch',
            forceReview: true,
          );
        }
      }
    }

    // Etiket altında açıkça büyük harf 3 harfli yeni bir istasyon yazıyorsa "Kontrol et" ile al.
    if (hasStationLabel &&
        RegExp(r'^[A-Z]{3}$').hasMatch(trimmed) &&
        !config.nonStationWords.contains(trimmed) &&
        !config.isKnownLabelText(trimmed)) {
      return ScannedFieldResult(
        value: trimmed,
        confidence: 0.72,
        sourceBox: sourceBox,
        sourceText: trimmed,
        forceReview: true,
      );
    }

    return null;
  }

  /// Tescil bilgisini kullanıcının önceki kayıtlarıyla karşılaştırır (Faz 3).
  static ScannedFieldResult<String> checkRegistrationHistory(
    ScannedFieldResult<String> field,
    Iterable<String> knownRegistrations,
  ) {
    final val = field.value;
    if (val == null || knownRegistrations.isEmpty) return field;
    final normKnown = knownRegistrations
        .map((e) => e.trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toList();
    if (normKnown.isEmpty || normKnown.contains(val)) return field;

    for (final prev in normKnown) {
      if (prev.length == val.length && levenshtein(val, prev) == 1) {
        return field.copyWith(
          forceReview: true,
          repairNote: field.repairNote ?? 'Önceki kayıtta $prev var; kontrol et',
        );
      }
    }
    return field;
  }

  /// Uçak tipini önceki kayıtlarla karşılaştırır (Faz 3).
  static ScannedFieldResult<String> checkAcTypeHistory(
    ScannedFieldResult<String> field,
    Iterable<String> knownAcTypes,
  ) {
    final val = field.value;
    if (val == null || knownAcTypes.isEmpty) return field;
    final normKnown = knownAcTypes
        .map((e) => e.trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toList();
    if (normKnown.isEmpty || normKnown.contains(val)) return field;

    for (final prev in normKnown) {
      if (prev.length >= 4 &&
          val.length >= 4 &&
          !prev.startsWith(val) &&
          !val.startsWith(prev) &&
          levenshtein(val, prev) == 1) {
        return field.copyWith(
          forceReview: true,
          repairNote: field.repairNote ?? 'Önceki tiplerde $prev var; kontrol et',
        );
      }
    }
    return field;
  }
}

class TaskCardExtractor {
  const TaskCardExtractor();

  TaskCardExtractionResult extract(String rawText) => extractFromText(rawText);

  static const Set<String> validAtaChapters = {
    '05', '06', '07', '08', '09', '10', '11', '12', '20', '21',
    '22', '23', '24', '25', '26', '27', '28', '29', '30', '31',
    '32', '33', '34', '35', '36', '38', '42', '44', '45', '46',
    '47', '49', '51', '52', '53', '54', '55', '56', '57', '71',
    '72', '73', '74', '75', '76', '77', '78', '79', '80', '83',
  };

  static const List<String> knownAirportCodes = [
    'IST', 'SAW', 'ESB', 'AYT', 'ADB', 'DLM', 'BJV', 'TZX', 'ADA', 'GZT',
    'ASR', 'ERZ', 'VAN', 'DIY', 'SZF', 'FRA', 'MUC', 'LHR', 'LGW', 'CDG',
    'AMS', 'DXB', 'DOH', 'JFK', 'ZRH', 'VIE',
  ];

  static const Map<String, int> monthMap = {
    'JAN': 1, 'FEB': 2, 'MAR': 3, 'APR': 4, 'MAY': 5, 'JUN': 6,
    'JUL': 7, 'AUG': 8, 'SEP': 9, 'OCT': 10, 'NOV': 11, 'DEC': 12,
    'OCA': 1, 'SUB': 2, 'ŞUB': 2, 'NIS': 4, 'NİS': 4, 'HAZ': 6,
    'TEM': 7, 'AGU': 8, 'AĞU': 8, 'EYL': 9, 'EKI': 10, 'EKİ': 10,
    'KAS': 11, 'ARA': 12,
  };

  static String normalizeOcrText(String text) {
    return text
        .replaceAll(RegExp('[\u2010\u2011\u2012\u2013\u2014\u2015\u2212]'), '-')
        .replaceAll(RegExp('[\uFF1A\uFE13\u2236]'), ':')
        .replaceAll('\t', ' ')
        .replaceAll('\u00A0', ' ');
  }

  /// Faz 1–3 tam konumsal + profil destekli tarama girişi (birden fazla ATL
  /// maddesini destekler).
  static DocumentExtractionResult extractDocument({
    required OcrResult ocr,
    ExtractionContext context = const ExtractionContext(),
  }) {
    final config = DocumentProfileRegistry.current;
    return SpatialDocumentExtractor.extract(
      ocr: ocr,
      config: config,
      context: context,
    );
  }

  /// Geriye dönük uyumlu tekil OCR ayıklama girişi.
  static TaskCardExtractionResult extractFromOcr({
    required String rowText,
    required String rawText,
    List<OcrLine> lines = const [],
    int imageWidth = 0,
    int imageHeight = 0,
    ExtractionContext context = const ExtractionContext(),
  }) {
    final ocr = OcrResult(
      rawText: rawText,
      rowText: rowText,
      lines: lines,
      lineCount: lines.length,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
    );
    return extractDocument(ocr: ocr, context: context).primary;
  }

  /// Düz metinden (konum kutuları olmadan) ayıklama girişi.
  static TaskCardExtractionResult extractFromText(
    String inputText, {
    ExtractionContext context = const ExtractionContext(),
  }) {
    final normalized = normalizeOcrText(inputText);
    return extractDocument(
      ocr: OcrResult(rawText: normalized, rowText: normalized),
      context: context,
    ).primary;
  }

  /// ATL metin blokları dâhil düz metinden belge bazlı ayıklama.
  static DocumentExtractionResult extractDocumentFromText(
    String inputText, {
    ExtractionContext context = const ExtractionContext(),
  }) {
    final normalized = normalizeOcrText(inputText);
    return extractDocument(
      ocr: OcrResult(rawText: normalized, rowText: normalized),
      context: context,
    );
  }
}

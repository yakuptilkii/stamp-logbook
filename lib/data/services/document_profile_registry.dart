import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;

enum ScanDocumentType {
  taskCard,
  atl,
  generic,
}

class DocumentProfileDefinition {
  final String id;
  final ScanDocumentType documentType;
  final List<String> anchors;
  final String? refPrefix;
  final List<String> refAnchors;
  final Map<String, List<String>> columnAnchors;
  final Map<String, List<String>> fieldLabels;

  const DocumentProfileDefinition({
    required this.id,
    required this.documentType,
    this.anchors = const [],
    this.refPrefix,
    this.refAnchors = const [],
    this.columnAnchors = const {},
    this.fieldLabels = const {},
  });

  factory DocumentProfileDefinition.fromJson(Map<String, dynamic> json) {
    final docTypeStr = (json['documentType'] as String?) ?? 'generic';
    final docType = switch (docTypeStr) {
      'atl' => ScanDocumentType.atl,
      'taskCard' => ScanDocumentType.taskCard,
      _ => ScanDocumentType.generic,
    };

    List<String> strList(dynamic v) =>
        (v as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [];

    Map<String, List<String>> strMap(dynamic v) {
      if (v is! Map) return const {};
      return {
        for (final e in v.entries) e.key.toString(): strList(e.value),
      };
    }

    return DocumentProfileDefinition(
      id: (json['id'] as String?) ?? 'GENERIC',
      documentType: docType,
      anchors: strList(json['anchors']),
      refPrefix: json['refPrefix'] as String?,
      refAnchors: strList(json['refAnchors']),
      columnAnchors: strMap(json['columnAnchors']),
      fieldLabels: strMap(json['fieldLabels']),
    );
  }
}

class DocumentProfilesConfig {
  final int version;
  final Set<String> knownLabelsNormalized;
  final Set<String> nonStationWords;
  final List<String> knownAirports;
  final List<String> emptyBlockMarkers;
  final List<String> sameItemMarkers;
  final List<String> ignoredDatePrefixes;
  final List<DocumentProfileDefinition> profiles;

  DocumentProfilesConfig({
    required this.version,
    required this.knownLabelsNormalized,
    required this.nonStationWords,
    required this.knownAirports,
    required this.emptyBlockMarkers,
    required this.sameItemMarkers,
    required this.ignoredDatePrefixes,
    required this.profiles,
  });

  factory DocumentProfilesConfig.fromJsonString(String jsonStr) {
    final map = json.decode(jsonStr) as Map<String, dynamic>;
    List<String> strList(String key) =>
        (map[key] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
        const [];

    final labels = <String>{
      for (final l in strList('knownLabels')) normalizeLabelToken(l),
    }..remove('');

    final profilesJson = (map['profiles'] as List<dynamic>?) ?? const [];
    final profiles = profilesJson
        .cast<Map<String, dynamic>>()
        .map(DocumentProfileDefinition.fromJson)
        .toList();

    for (final p in profiles) {
      for (final list in p.fieldLabels.values) {
        for (final label in list) {
          final norm = normalizeLabelToken(label);
          if (norm.isNotEmpty) labels.add(norm);
        }
      }
      for (final list in p.columnAnchors.values) {
        for (final label in list) {
          final norm = normalizeLabelToken(label);
          if (norm.isNotEmpty) labels.add(norm);
        }
      }
    }

    return DocumentProfilesConfig(
      version: (map['version'] as int?) ?? 1,
      knownLabelsNormalized: labels,
      nonStationWords: {
        for (final w in strList('nonStationWords')) w.trim().toUpperCase(),
      },
      knownAirports: [
        for (final a in strList('knownAirports')) a.trim().toUpperCase(),
      ],
      emptyBlockMarkers: [
        for (final m in strList('emptyBlockMarkers'))
          normalizeLabelToken(m),
      ],
      sameItemMarkers: [
        for (final m in strList('sameItemMarkers'))
          normalizeLabelToken(m),
      ],
      ignoredDatePrefixes: [
        for (final p in strList('ignoredDatePrefixes'))
          normalizeLabelToken(p),
      ],
      profiles: profiles,
    );
  }

  /// Metin parçasını etiket eşleştirme için normalize eder:
  /// Türkçe İ/Ş/Ğ/Ü/Ö/Ç dönüşümü, noktalama temizliği ve tek boşluk.
  static String normalizeLabelToken(String raw) {
    final folded = raw
        .replaceAll('İ', 'I')
        .replaceAll('ı', 'i')
        .replaceAll('Ş', 'S')
        .replaceAll('ş', 's')
        .replaceAll('Ğ', 'G')
        .replaceAll('ğ', 'g')
        .replaceAll('Ü', 'U')
        .replaceAll('ü', 'u')
        .replaceAll('Ö', 'O')
        .replaceAll('ö', 'o')
        .replaceAll('Ç', 'C')
        .replaceAll('ç', 'c')
        .toUpperCase();
    return folded
        .replaceAll(RegExp(r'[:=\-.,;|_()\[\]{}]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Verilen metin bilinen bir form etiketi / başlığı ise true döner.
  /// Örneğin "ATA", "/ İŞ TANIMI", "P/N On: S/N On:" hiçbir alana değer olamaz.
  bool isKnownLabelText(String raw) {
    final norm = normalizeLabelToken(raw);
    if (norm.isEmpty) return true;
    if (knownLabelsNormalized.contains(norm)) return true;

    // Birden fazla etiket aynı hücrede bitişik olabilir: "P/N On: S/N On:"
    final strippedNoSlash =
        norm.replaceAll('/', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (strippedNoSlash.isNotEmpty &&
        knownLabelsNormalized.contains(strippedNoSlash)) {
      return true;
    }

    // Tüm kelimeler/ikili öbekler bilinen etiketlerden oluşuyorsa reddet.
    final tokens = norm.split(' ').where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return true;
    var i = 0;
    while (i < tokens.length) {
      var matched = false;
      for (var span = 3; span >= 1; span--) {
        if (i + span <= tokens.length) {
          final gram = tokens.sublist(i, i + span).join(' ');
          if (knownLabelsNormalized.contains(gram)) {
            i += span;
            matched = true;
            break;
          }
        }
      }
      if (!matched) return false;
    }
    return true;
  }

  DocumentProfileDefinition detectProfile(String normalizedUpperText) {
    final folded = normalizeLabelToken(normalizedUpperText);
    for (final profile in profiles) {
      if (profile.anchors.isEmpty) continue;
      for (final anchor in profile.anchors) {
        final normAnchor = normalizeLabelToken(anchor);
        if (normAnchor.isNotEmpty && folded.contains(normAnchor)) {
          return profile;
        }
      }
    }
    return profiles.firstWhere(
      (p) => p.documentType == ScanDocumentType.generic,
      orElse: () => const DocumentProfileDefinition(
        id: 'GENERIC',
        documentType: ScanDocumentType.generic,
      ),
    );
  }
}

/// JSON belge profillerini yükleyen ve önbellekte tutan kayıt defteri.
class DocumentProfileRegistry {
  static const String assetPath = 'assets/catalogs/document_profiles.json';
  static DocumentProfilesConfig? _cached;

  static Future<DocumentProfilesConfig> ensureLoaded() async {
    if (_cached != null) return _cached!;
    try {
      final raw = await rootBundle.loadString(assetPath);
      _cached = DocumentProfilesConfig.fromJsonString(raw);
      return _cached!;
    } catch (_) {
      return current;
    }
  }

  static DocumentProfilesConfig get current {
    if (_cached != null) return _cached!;
    // Headless test ortamlarında dosya sisteminden doğrudan JSON'ı oku.
    final f = File(assetPath);
    if (f.existsSync()) {
      _cached = DocumentProfilesConfig.fromJsonString(f.readAsStringSync());
      return _cached!;
    }
    _cached = DocumentProfilesConfig.fromJsonString(_emergencyFallbackJson);
    return _cached!;
  }

  static void loadFromJsonString(String jsonStr) {
    _cached = DocumentProfilesConfig.fromJsonString(jsonStr);
  }

  static const String _emergencyFallbackJson = '''
{
  "version": 1,
  "knownLabels": ["ATA", "STATION", "A/C REG", "A/C TYPE", "DATE", "M/H", "DESCRIPTION", "İŞ TANIMI", "P/N ON", "S/N ON", "RELEASE", "STAMP"],
  "nonStationWords": ["ATA", "LOG", "REF", "CAT", "OIL", "AMM", "IPC", "NIL", "N/A"],
  "knownAirports": ["IST", "SAW", "ESB", "AYT", "ADB"],
  "emptyBlockMarkers": ["NIL", "NO DEFECTS", "NONE", "N/A", "VOID"],
  "sameItemMarkers": ["SAME ITEM", "SAME AS ITEM", "SEE ITEM"],
  "ignoredDatePrefixes": ["REV DATE", "PRINT DATE", "FORM DATE"],
  "profiles": [
    {"id": "ATL", "documentType": "atl", "anchors": ["TECHNICAL LOG", "CORRECTIVE ACTION"]},
    {"id": "TASK_CARD", "documentType": "taskCard", "anchors": ["TASK CARD", "WORK CARD", "JOB CARD"]},
    {"id": "GENERIC", "documentType": "generic", "anchors": []}
  ]
}
''';
}

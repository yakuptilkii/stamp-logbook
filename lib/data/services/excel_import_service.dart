import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import '../../core/utils/turkish_search.dart';
import '../../domain/models/experience_models.dart';
import '../../domain/models/progress_models.dart';

enum ExcelMatchDecision {
  approved,
  skipped,
  pending,
}

class ExcelImportedRow {
  final int rowNumber;
  final String sheetName;
  final DateTime? parsedDate;
  final String rawDate;
  final String ataCode;
  final String location;
  final String acType;
  final String registration;
  final String maintenanceType;
  final double? durationHours;
  final String recordRef;
  final String taskDescription;
  final String supervisor;
  final List<String> missingFields;

  const ExcelImportedRow({
    required this.rowNumber,
    this.sheetName = 'Sheet1',
    this.parsedDate,
    this.rawDate = '',
    this.ataCode = '',
    this.location = '',
    this.acType = '',
    this.registration = '',
    this.maintenanceType = 'Line',
    this.durationHours,
    this.recordRef = '',
    required this.taskDescription,
    this.supervisor = '',
    this.missingFields = const [],
  });

  bool get hasMissingFields => missingFields.isNotEmpty;

  /// Logbook kaydı için zorunlu alanların eksik listesi.
  List<String> get missingLogbookFields {
    final out = <String>[];
    if (parsedDate == null && rawDate.trim().isEmpty) out.add('Tarih (Date)');
    if (location.trim().isEmpty) out.add('İstasyon (Location)');
    if (acType.trim().isEmpty) out.add('Uçak Tipi (A/C Type)');
    if (registration.trim().isEmpty) out.add('Tescil (Registration)');
    if (supervisor.trim().isEmpty) out.add('Onaylayıcı (Supervisor)');
    return out;
  }

  ExcelImportedRow copyWith({
    int? rowNumber,
    String? sheetName,
    DateTime? parsedDate,
    String? rawDate,
    String? ataCode,
    String? location,
    String? acType,
    String? registration,
    String? maintenanceType,
    double? durationHours,
    String? recordRef,
    String? taskDescription,
    String? supervisor,
    List<String>? missingFields,
  }) {
    final nextDate = parsedDate ?? this.parsedDate;
    final nextRawDate = rawDate ?? this.rawDate;
    final nextLoc = location ?? this.location;
    final nextAc = acType ?? this.acType;
    final nextReg = registration ?? this.registration;
    final nextRef = recordRef ?? this.recordRef;
    final nextDesc = taskDescription ?? this.taskDescription;
    final nextSup = supervisor ?? this.supervisor;

    final recomputedMissing = missingFields ??
        ExcelImportService.computeMissingFields(
          parsedDate: nextDate,
          rawDate: nextRawDate,
          location: nextLoc,
          acType: nextAc,
          registration: nextReg,
          recordRef: nextRef,
          taskDescription: nextDesc,
          supervisor: nextSup,
        );

    return ExcelImportedRow(
      rowNumber: rowNumber ?? this.rowNumber,
      sheetName: sheetName ?? this.sheetName,
      parsedDate: nextDate,
      rawDate: nextRawDate,
      ataCode: ataCode ?? this.ataCode,
      location: nextLoc,
      acType: nextAc,
      registration: nextReg,
      maintenanceType: maintenanceType ?? this.maintenanceType,
      durationHours: durationHours ?? this.durationHours,
      recordRef: nextRef,
      taskDescription: nextDesc,
      supervisor: nextSup,
      missingFields: recomputedMissing,
    );
  }
}

class CatalogMatchCandidate {
  final TaskWithStatus taskWithStatus;
  final double score;
  final String normalizedQueryCore;
  final String normalizedCatalogCore;

  const CatalogMatchCandidate({
    required this.taskWithStatus,
    required this.score,
    required this.normalizedQueryCore,
    required this.normalizedCatalogCore,
  });

  int get scorePercent => (score * 100).round().clamp(0, 100);
}

class ExcelRowImportMatch {
  ExcelImportedRow row;
  final ExperienceItemModel? createdExperienceItem;
  final List<CatalogMatchCandidate> candidates;
  TaskWithStatus? selectedTask;
  ExcelMatchDecision decision;

  ExcelRowImportMatch({
    required this.row,
    this.createdExperienceItem,
    required this.candidates,
    TaskWithStatus? selectedTask,
    ExcelMatchDecision? decision,
  })  : selectedTask = selectedTask ??
            (candidates.isNotEmpty ? candidates.first.taskWithStatus : null),
        decision = decision ??
            (candidates.isNotEmpty
                ? ExcelMatchDecision.approved
                : ExcelMatchDecision.skipped);

  bool get hasMatch => selectedTask != null;
  bool get hasMultipleCandidates => candidates.length > 1;
}

class ExcelImportSummary {
  final List<ExcelImportedRow> rows;
  final List<ExperienceItemModel> importedExperienceItems;
  final List<ExcelImportedRow> rowsWithMissingFields;
  final List<ExcelRowImportMatch> logbookMatches;

  const ExcelImportSummary({
    required this.rows,
    required this.importedExperienceItems,
    required this.rowsWithMissingFields,
    required this.logbookMatches,
  });

  int get totalImportedCount => importedExperienceItems.length;
  int get missingRowCount => rowsWithMissingFields.length;
  int get matchedRowCount =>
      logbookMatches.where((m) => m.candidates.isNotEmpty).length;
}

class ExcelImportService {
  static const int maxExcelFileBytes = 30 * 1024 * 1024;
  static const int maxDecompressedXmlBytes = 60 * 1024 * 1024;

  static const Set<String> _noisePrefixTokens = {
    'new',
    'old',
    'lh',
    'rh',
    'l/h',
    'r/h',
    'left',
    'right',
    'fwd',
    'aft',
    'upper',
    'lower',
    'inner',
    'outer',
    'inbd',
    'outbd',
    'no',
    'num',
    'item',
    'pos',
    'position',
  };

  static const Set<String> _noiseSuffixTokens = {
    'new',
    'one',
    'old',
    'lh',
    'rh',
    'l/h',
    'r/h',
    'assy',
    'assembly',
    'unit',
    'done',
    'completed',
    'performed',
    'cw',
    'c/w',
    'ok',
    'test',
    'check',
    'checked',
    'serviceable',
    'unserviceable',
  };

  static const Set<String> _stopWords = {
    'of',
    'the',
    'and',
    'or',
    'a',
    'an',
    'to',
    'in',
    'on',
    'for',
    'with',
    'by',
    'at',
    'from',
  };

  /// Excel dosyasındaki (`.xlsx` veya metin/tablo tabanlı `.xls`) iş satırlarını ayrıştırır.
  static List<ExcelImportedRow> parseExcelBytes(Uint8List bytes) {
    if (bytes.isEmpty) return const [];
    if (bytes.length > maxExcelFileBytes) {
      throw const FormatException(
        'Excel dosyası izin verilen maksimum boyutu (30 MB) aşıyor.',
      );
    }

    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final sheetFiles = archive.files
          .where(
            (f) =>
                f.isFile &&
                f.name.startsWith('xl/worksheets/sheet') &&
                f.name.endsWith('.xml'),
          )
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));

      if (sheetFiles.isNotEmpty) {
        var totalXmlBytes = 0;
        final sharedStringsFile = archive.findFile('xl/sharedStrings.xml');
        if (sharedStringsFile != null) {
          if (sharedStringsFile.size > maxDecompressedXmlBytes) {
            throw const FormatException(
              'Excel sharedStrings boyutu güvenli sınırı aşıyor.',
            );
          }
          final ssContent = sharedStringsFile.content as List<int>;
          totalXmlBytes += ssContent.length;
          if (totalXmlBytes > maxDecompressedXmlBytes) {
            throw const FormatException(
              'Açılan Excel XML boyutu güvenli sınırı (60 MB) aşıyor.',
            );
          }
        }

        final sharedStrings = _parseSharedStrings(archive);
        final allRows = <ExcelImportedRow>[];
        for (final sheetFile in sheetFiles) {
          if (sheetFile.size > maxDecompressedXmlBytes) {
            throw const FormatException(
              'Excel çalışma sayfası güvenli boyutu aşıyor.',
            );
          }
          final sheetBytes = sheetFile.content as List<int>;
          totalXmlBytes += sheetBytes.length;
          if (totalXmlBytes > maxDecompressedXmlBytes) {
            throw const FormatException(
              'Açılan Excel XML boyutu güvenli sınırı (60 MB) aşıyor.',
            );
          }
          final xmlStr = utf8.decode(
            sheetBytes,
            allowMalformed: true,
          );
          final sheetName = sheetFile.name
              .replaceAll('xl/worksheets/', '')
              .replaceAll('.xml', '');
          final parsedSheetRows = _parseWorksheetXml(
            xmlStr,
            sharedStrings: sharedStrings,
            sheetName: sheetName,
          );
          allRows.addAll(parsedSheetRows);
        }
        return allRows;
      }
    } on FormatException {
      rethrow;
    } catch (_) {
      // ZIP değilse metin / TSV / CSV / HTML tablo (.xls) yedek ayrıştırıcısına geç
    }

    return _parseFallbackTextOrHtmlXls(bytes);
  }

  /// Faz B: İş açıklamasındaki değişken ekleri (`#4`, `1.`, parantez içi notlar,
  /// `New One`, `RH/LH`, `IAW AMM...`) temizleyerek çekirdek iş tanımını döndürür.
  /// Örn: `"#4 Main Wheel Replacement New One"` -> `"main wheel replacement"`
  static String normalizeCoreTaskDescription(String raw) {
    if (raw.trim().isEmpty) return '';
    var text = TurkishSearch.normalize(raw);

    // 1. Parantez ve köşeli parantez içi yan notları kaldır: "(LH)", "[#2]", "(NEW ONE)"
    text = text.replaceAll(RegExp(r'\([^)]*\)'), ' ');
    text = text.replaceAll(RegExp(r'\[[^\]]*\]'), ' ');

    // 2. IAW AMM / PER AMM / REF AMM ve sonrasındaki referans numaralarını kaldır
    text = text.replaceAll(
      RegExp(r'\b(?:iaw|per|ref)\s+(?:amm|tsm|fim|ipc|srm|cmm)\b.*$'),
      ' ',
    );
    text = text.replaceAll(
      RegExp(r'\b(?:amm|tsm|fim|ipc)\s*\d{2}[\-\.\s]\d{2}.*$'),
      ' ',
    );

    // 3. Baştaki sıra / pozisyon öneklerini temizle: "#4", "# 1", "1.", "2)", "NO.1", "ITEM 2:"
    text = text.replaceAll(
      RegExp(
        r'^(?:(?:#\s*\d+|no\.?\s*\d+|item\s*\d+|\d+[\.\)\-:])\s*)+',
      ),
      ' ',
    );

    // 4. Noktalama işaretlerini boşluğa çevir
    text = text
        .replaceAll(RegExp(r'[#/_:;,\.\-\+\*]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (text.isEmpty) return '';

    final tokens = text.split(' ').where((t) => t.isNotEmpty).toList();

    // Baştaki saf sayı veya pozisyon belirteçlerini kırp (#4 -> 4, LH, RH)
    while (tokens.isNotEmpty) {
      final first = tokens.first;
      if (RegExp(r'^\d+$').hasMatch(first) ||
          _noisePrefixTokens.contains(first)) {
        tokens.removeAt(0);
      } else {
        break;
      }
    }

    // Sondaki "new one", "old one", "lh", "rh", "#4" gibi değişken ekleri kırp
    while (tokens.length > 1) {
      final last = tokens.last;
      if (RegExp(r'^\d+$').hasMatch(last) ||
          _noiseSuffixTokens.contains(last)) {
        tokens.removeLast();
      } else {
        break;
      }
    }

    return tokens.join(' ').trim();
  }

  /// Excel satırını katalogdaki işlerle karşılaştırır; çoklu eşleşme adaylarını puan sırasıyla döndürür.
  static List<CatalogMatchCandidate> findCatalogMatchesForRow({
    required ExcelImportedRow row,
    required List<TaskWithStatus> catalogTasks,
    int maxCandidates = 6,
  }) {
    if (catalogTasks.isEmpty || row.taskDescription.trim().isEmpty) {
      return const [];
    }

    final queryCore = normalizeCoreTaskDescription(row.taskDescription);
    if (queryCore.isEmpty) return const [];

    final queryTokens = queryCore
        .split(' ')
        .where((t) => t.length >= 2 && !_stopWords.contains(t))
        .toSet();
    if (queryTokens.isEmpty) return const [];

    final rowAtaNorm = _normalizeAta2Digit(row.ataCode);

    final candidates = <CatalogMatchCandidate>[];

    for (final tws in catalogTasks) {
      final taskCore = normalizeCoreTaskDescription(tws.task.aciklama);
      if (taskCore.isEmpty) continue;

      final taskTokens = taskCore
          .split(' ')
          .where((t) => t.length >= 2 && !_stopWords.contains(t))
          .toSet();
      if (taskTokens.isEmpty) continue;

      double score = 0.0;

      if (queryCore == taskCore) {
        score = 0.96;
      } else if (queryCore.contains(taskCore) || taskCore.contains(queryCore)) {
        final lenRatio = (queryCore.length < taskCore.length
                ? queryCore.length / taskCore.length
                : taskCore.length / queryCore.length)
            .clamp(0.45, 1.0);
        score = 0.82 + (0.12 * lenRatio);
      } else {
        // Kelime kesişimi ve kök/önek benzerliği
        var exactTokenMatches = 0;
        var prefixTokenMatches = 0.0;

        for (final tt in taskTokens) {
          if (queryTokens.contains(tt)) {
            exactTokenMatches++;
          } else if (tt.length >= 4 &&
              queryTokens.any(
                (qt) =>
                    qt.length >= 4 &&
                    (qt.startsWith(tt.substring(0, 4)) ||
                        tt.startsWith(qt.substring(0, 4))),
              )) {
            prefixTokenMatches += 0.7;
          }
        }

        final effectiveMatches = exactTokenMatches + prefixTokenMatches;
        if (effectiveMatches <= 0) continue;

        final taskCoverage = effectiveMatches / taskTokens.length;
        final queryCoverage = effectiveMatches / queryTokens.length;
        score = (taskCoverage * 0.68) + (queryCoverage * 0.32);
      }

      // Excel satırında ATA Chapter varsa ve katalog işinin chapter'ı ile eşleşiyorsa öncelik ver
      final taskAtaNorm = _normalizeAta2Digit(tws.chapter.ataNo);
      if (rowAtaNorm.isNotEmpty) {
        if (rowAtaNorm == taskAtaNorm) {
          score += 0.14;
        } else {
          // Tam çekirdek eşleşmesi değilse farklı chapter'ı hafif kırp
          if (queryCore != taskCore && !queryCore.contains(taskCore)) {
            score -= 0.08;
          }
        }
      }

      if (score >= 0.40) {
        candidates.add(
          CatalogMatchCandidate(
            taskWithStatus: tws,
            score: score.clamp(0.0, 1.0),
            normalizedQueryCore: queryCore,
            normalizedCatalogCore: taskCore,
          ),
        );
      }
    }

    candidates.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      // Aynı puanda ise tamamlanmamış işi veya ATA sırasını öne al
      if (a.taskWithStatus.isCompleted != b.taskWithStatus.isCompleted) {
        return a.taskWithStatus.isCompleted ? 1 : -1;
      }
      return a.taskWithStatus.chapter.sira
          .compareTo(b.taskWithStatus.chapter.sira);
    });

    return candidates.take(maxCandidates).toList();
  }

  static List<String> computeMissingFields({
    required DateTime? parsedDate,
    required String rawDate,
    required String location,
    required String acType,
    required String registration,
    required String recordRef,
    required String taskDescription,
    required String supervisor,
  }) {
    final missing = <String>[];
    if (parsedDate == null && rawDate.trim().isEmpty) {
      missing.add('Date (Tarih)');
    }
    if (location.trim().isEmpty) {
      missing.add('Location (İstasyon)');
    }
    if (acType.trim().isEmpty) {
      missing.add('A/C Type (Uçak Tipi)');
    }
    if (registration.trim().isEmpty) {
      missing.add('Registration (Tescil)');
    }
    if (recordRef.trim().isEmpty) {
      missing.add('Maintenance Record Reference (Kayıt Ref)');
    }
    if (taskDescription.trim().isEmpty) {
      missing.add('Task Description (İş Açıklaması)');
    }
    if (supervisor.trim().isEmpty) {
      missing.add('Supervisor (Onaylayıcı)');
    }
    return missing;
  }

  /// Testler ve örnek şablon üretimi için verilen satırlardan geçerli bir `.xlsx` dosyası üretir.
  static Uint8List buildSampleExcelBytes(List<Map<String, String>> rows) {
    final headers = <String>[
      'Date',
      'ATA',
      'Location',
      'A/C Type',
      'Registration',
      'Maintenance Record Reference',
      'Task Description',
      'Supervisor',
      'Duration',
    ];
    final grid = <List<Object?>>[
      for (final m in rows)
        [
          m['Date'] ?? m['date'] ?? '',
          m['ATA'] ?? m['ata'] ?? '',
          m['Location'] ?? m['location'] ?? '',
          m['A/C Type'] ?? m['acType'] ?? '',
          m['Registration'] ?? m['registration'] ?? '',
          m['Maintenance Record Reference'] ?? m['recordRef'] ?? '',
          m['Task Description'] ?? m['taskDescription'] ?? '',
          m['Supervisor'] ?? m['supervisor'] ?? '',
          m['Duration'] ?? m['duration'] ?? '',
        ],
    ];
    return buildSampleExcelBytesWithCustomHeaders(
      headers: headers,
      rows: grid,
    );
  }

  /// Özel sütun başlıkları ve sayısal/tarih seri hücreleriyle (ör. `num` seri tarih)
  /// geçerli bir `.xlsx` test dosyası üretir.
  static Uint8List buildSampleExcelBytesWithCustomHeaders({
    required List<String> headers,
    required List<List<Object?>> rows,
  }) {
    final sb = StringBuffer();
    sb.write(
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<sheetData>',
    );

    void writeRow(int rIdx, List<Object?> values) {
      sb.write('<row r="$rIdx">');
      for (var cIdx = 0; cIdx < values.length; cIdx++) {
        final colLetter = _indexToColumnLetters(cIdx);
        final v = values[cIdx];
        if (v == null) continue;
        if (v is num) {
          sb.write('<c r="$colLetter$rIdx"><v>$v</v></c>');
        } else {
          final escaped = _escapeXml(v.toString());
          sb.write(
            '<c r="$colLetter$rIdx" t="inlineStr"><is><t>$escaped</t></is></c>',
          );
        }
      }
      sb.write('</row>');
    }

    writeRow(1, headers);
    for (var i = 0; i < rows.length; i++) {
      writeRow(i + 2, rows[i]);
    }

    sb.write('</sheetData></worksheet>');

    final archive = Archive();
    final sheetBytes = utf8.encode(sb.toString());
    archive.addFile(
      ArchiveFile('xl/worksheets/sheet1.xml', sheetBytes.length, sheetBytes),
    );
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  static String _indexToColumnLetters(int index) {
    var n = index;
    var result = '';
    while (n >= 0) {
      result = String.fromCharCode(65 + (n % 26)) + result;
      n = (n ~/ 26) - 1;
    }
    return result;
  }

  static String _escapeXml(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String _unescapeXml(String s) => s
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');

  static List<String> _parseSharedStrings(Archive archive) {
    final file = archive.findFile('xl/sharedStrings.xml');
    if (file == null) return const [];
    try {
      final xmlStr = utf8.decode(
        file.content as List<int>,
        allowMalformed: true,
      );
      final out = <String>[];
      final siMatches = RegExp(
        r'<si\b[^>]*>(.*?)</si>',
        dotAll: true,
      ).allMatches(xmlStr);
      final tRegex = RegExp(r'<t\b[^>]*>(.*?)</t>', dotAll: true);
      for (final si in siMatches) {
        final siBody = si.group(1) ?? '';
        final parts = tRegex
            .allMatches(siBody)
            .map((m) => _unescapeXml(m.group(1) ?? ''));
        out.add(parts.join());
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  static List<ExcelImportedRow> _parseWorksheetXml(
    String xmlStr, {
    required List<String> sharedStrings,
    required String sheetName,
  }) {
    final rawRows = <({int rowNum, Map<int, String> cells})>[];

    final rowRegex = RegExp(r'<row\b([^>]*)>(.*?)</row>', dotAll: true);
    final cellRegex = RegExp(
      r'<c\b([^>]*?)(?:/>|>(.*?)</c>)',
      dotAll: true,
    );
    final rAttrRegex = RegExp(r'\br="([^"]+)"');
    final tAttrRegex = RegExp(r'\bt="([^"]+)"');
    final vTagRegex = RegExp(r'<v\b[^>]*>(.*?)</v>', dotAll: true);
    final tTagRegex = RegExp(r'<t\b[^>]*>(.*?)</t>', dotAll: true);

    for (final rowMatch in rowRegex.allMatches(xmlStr)) {
      final rowAttrs = rowMatch.group(1) ?? '';
      final rowBody = rowMatch.group(2) ?? '';
      final rAttrStr = rAttrRegex.firstMatch(rowAttrs)?.group(1) ?? '';
      final rAttr = int.tryParse(rAttrStr) ?? (rawRows.length + 1);

      final cellMap = <int, String>{};
      var nextColIdx = 0;

      for (final cMatch in cellRegex.allMatches(rowBody)) {
        final cAttrs = cMatch.group(1) ?? '';
        final cBody = cMatch.group(2) ?? '';
        if (cBody.isEmpty) continue;

        final rRef = rAttrRegex.firstMatch(cAttrs)?.group(1) ?? '';
        final colIdx = _columnLettersToIndex(rRef) ?? nextColIdx;
        nextColIdx = colIdx + 1;

        final cType = tAttrRegex.firstMatch(cAttrs)?.group(1) ?? '';
        var value = '';
        if (cType == 's') {
          final vText =
              _unescapeXml(vTagRegex.firstMatch(cBody)?.group(1) ?? '').trim();
          final sIdx = int.tryParse(vText);
          if (sIdx != null && sIdx >= 0 && sIdx < sharedStrings.length) {
            value = sharedStrings[sIdx];
          }
        } else if (cType == 'inlineStr') {
          value = tTagRegex
              .allMatches(cBody)
              .map((m) => _unescapeXml(m.group(1) ?? ''))
              .join();
        } else {
          final vMatch = vTagRegex.firstMatch(cBody);
          if (vMatch != null) {
            value = _unescapeXml(vMatch.group(1) ?? '');
          } else {
            value = tTagRegex
                .allMatches(cBody)
                .map((m) => _unescapeXml(m.group(1) ?? ''))
                .join();
          }
        }

        final trimmed = value.trim();
        if (trimmed.isNotEmpty) {
          cellMap[colIdx] = trimmed;
        }
      }

      if (cellMap.isNotEmpty) {
        rawRows.add((rowNum: rAttr, cells: cellMap));
      }
    }

    return _convertGridRowsToImportedRows(rawRows, sheetName: sheetName);
  }

  static List<ExcelImportedRow> _parseFallbackTextOrHtmlXls(Uint8List bytes) {
    final text = utf8.decode(bytes, allowMalformed: true).trim();
    if (text.isEmpty) return const [];

    final rawRows = <({int rowNum, Map<int, String> cells})>[];

    // HTML tablo biçimli .xls kontrolü
    if (text.toLowerCase().contains('<tr')) {
      final trMatches = RegExp(
        r'<tr[^>]*>(.*?)</tr>',
        caseSensitive: false,
        dotAll: true,
      ).allMatches(text);
      var rNum = 1;
      for (final tr in trMatches) {
        final rowHtml = tr.group(1) ?? '';
        final cellMatches = RegExp(
          r'<t[dh][^>]*>(.*?)</t[dh]>',
          caseSensitive: false,
          dotAll: true,
        ).allMatches(rowHtml);
        final cellMap = <int, String>{};
        var cIdx = 0;
        for (final cm in cellMatches) {
          final clean = (cm.group(1) ?? '')
              .replaceAll(RegExp(r'<[^>]+>'), ' ')
              .replaceAll('&nbsp;', ' ')
              .replaceAll('&amp;', '&')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          if (clean.isNotEmpty) {
            cellMap[cIdx] = clean;
          }
          cIdx++;
        }
        if (cellMap.isNotEmpty) {
          rawRows.add((rowNum: rNum, cells: cellMap));
        }
        rNum++;
      }
      return _convertGridRowsToImportedRows(rawRows, sheetName: 'XLS');
    }

    // TSV / CSV kontrolü
    final lines = const LineSplitter().convert(text);
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      final sep = line.contains('\t')
          ? '\t'
          : (line.contains(';') ? ';' : ',');
      final parts = line.split(sep);
      final cellMap = <int, String>{};
      for (var c = 0; c < parts.length; c++) {
        final val = parts[c].replaceAll(RegExp(r'^"|"$'), '').trim();
        if (val.isNotEmpty) cellMap[c] = val;
      }
      if (cellMap.isNotEmpty) {
        rawRows.add((rowNum: i + 1, cells: cellMap));
      }
    }

    return _convertGridRowsToImportedRows(rawRows, sheetName: 'XLS');
  }

  static List<ExcelImportedRow> _convertGridRowsToImportedRows(
    List<({int rowNum, Map<int, String> cells})> rawRows, {
    required String sheetName,
  }) {
    if (rawRows.isEmpty) return const [];

    int? headerIdx;
    Map<String, int>? colMap;
    var isShgm17ColTemplate = false;

    for (var i = 0; i < rawRows.length && i < 25; i++) {
      final cells = rawRows[i].cells;
      final detected = _tryDetectHeaderColumns(cells);
      if (detected != null) {
        headerIdx = i;
        colMap = Map<String, int>.from(detected);

        // Alt başlık satırı varsa (örn. SHGM B1.1 şablonunda 2 satırlı başlık) birleştir
        if (i + 1 < rawRows.length) {
          final subDetected = _extractHeaderKeysRaw(rawRows[i + 1].cells);
          if (subDetected.length >= 2) {
            for (final e in subDetected.entries) {
              colMap[e.key] = e.value;
            }
            headerIdx = i + 1;
          }
        }

        // SHGM B1.1 17 sütunlu şablon mu? (B sütunu açıklama, J..Q sütunları kayıt detayları)
        if (colMap['description'] == 1 &&
            (colMap['date'] == 9 || cells.containsKey(9))) {
          isShgm17ColTemplate = true;
        }
        break;
      }
    }

    // Başlık satırı bulunamayan sayfa kapak / içindekiler (Cover/TOC) ise veriyi kirletmemek için atla
    if (headerIdx == null && _looksLikeCoverOrTocSheet(rawRows)) {
      return const [];
    }

    // Başlık satırı bulunamadıysa varsayılan sütun eşlemesi
    colMap ??= {
      'date': 0,
      'location': 1,
      'acType': 2,
      'registration': 3,
      'recordRef': 4,
      'description': 5,
      'supervisor': 6,
    };

    final startIndex = headerIdx != null ? headerIdx + 1 : 0;
    final out = <ExcelImportedRow>[];
    var currentSectionAta = '';

    for (var i = startIndex; i < rawRows.length; i++) {
      final rNum = rawRows[i].rowNum;
      final cells = rawRows[i].cells;

      String readCol(String key) {
        final idx = colMap![key];
        if (idx == null) return '';
        return (cells[idx] ?? '').trim();
      }

      final colA = (cells[0] ?? '').trim();
      // B1.1 şablonunda bölüm başlığı satırı (Örn: "ATA 32 - LANDING GEAR" veya "32. LANDING GEAR")
      final sectionMatch = RegExp(
        r'^(?:ATA\s*)?(\d{2})(?:\s*[-–.]|\s+[A-Z])',
        caseSensitive: false,
      ).firstMatch(colA);
      if (sectionMatch != null && cells.length <= 3) {
        currentSectionAta = sectionMatch.group(1)!;
        continue;
      }

      var desc = readCol('description');
      var rawDate = readCol('date');
      var loc = readCol('location').toUpperCase();
      var acType = readCol('acType').toUpperCase();
      var reg = readCol('registration').toUpperCase();
      var ref = readCol('recordRef');
      var sup = readCol('supervisor');
      var ata = readCol('ata');
      var maint = readCol('maintenanceType');
      var rawDur = readCol('duration');

      // Tekrarlayan başlık veya imza/kapak satırlarını atla
      if (_isHeaderOrFooterRow(
        desc: desc,
        rawDate: rawDate,
        loc: loc,
        acType: acType,
        reg: reg,
        sup: sup,
        colA: colA,
      )) {
        continue;
      }

      // SHGM 17 sütunlu tam defter şablonunda kullanıcı tarafından doldurulmamış boş katalog satırlarını atla
      if (isShgm17ColTemplate) {
        final hasAnyEntryData = rawDate.isNotEmpty ||
            loc.isNotEmpty ||
            acType.isNotEmpty ||
            reg.isNotEmpty ||
            ref.isNotEmpty ||
            sup.isNotEmpty;
        if (!hasAnyEntryData) {
          continue;
        }
      }

      // Eğer tüm alanlar boşsa atla
      if (desc.isEmpty &&
          rawDate.isEmpty &&
          loc.isEmpty &&
          acType.isEmpty &&
          reg.isEmpty &&
          ref.isEmpty &&
          sup.isEmpty) {
        continue;
      }

      // ATA kodu belirleme
      if (ata.isEmpty) {
        final ataFromColA = RegExp(r'^(\d{2})').firstMatch(colA);
        if (ataFromColA != null) {
          ata = ataFromColA.group(1)!;
        } else if (currentSectionAta.isNotEmpty) {
          ata = currentSectionAta;
        } else {
          final ataFromDesc = RegExp(
            r'\bATA\s*(\d{2})\b',
            caseSensitive: false,
          ).firstMatch(desc);
          if (ataFromDesc != null) {
            ata = ataFromDesc.group(1)!;
          }
        }
      } else {
        ata = _normalizeAta2Digit(ata);
      }

      final parsedDate = parseExcelDate(rawDate);
      final durationHours = _parseDurationHours(rawDur);
      if (maint.isEmpty) maint = 'Line';

      final missing = computeMissingFields(
        parsedDate: parsedDate,
        rawDate: rawDate,
        location: loc,
        acType: acType,
        registration: reg,
        recordRef: ref,
        taskDescription: desc,
        supervisor: sup,
      );

      out.add(
        ExcelImportedRow(
          rowNumber: rNum,
          sheetName: sheetName,
          parsedDate: parsedDate,
          rawDate: rawDate,
          ataCode: ata,
          location: loc,
          acType: acType,
          registration: reg,
          maintenanceType: maint,
          durationHours: durationHours,
          recordRef: ref,
          taskDescription: desc,
          supervisor: sup,
          missingFields: missing,
        ),
      );
    }

    return out;
  }

  static Map<String, int> _extractHeaderKeysRaw(Map<int, String> cells) {
    final map = <String, int>{};

    for (final entry in cells.entries) {
      final col = entry.key;
      final norm = TurkishSearch.normalize(entry.value);
      if (norm.isEmpty) continue;

      if (!map.containsKey('date') &&
          (norm.contains('date') || norm.contains('tarih')) &&
          !norm.contains('birth') &&
          !norm.contains('dogum')) {
        map['date'] = col;
      } else if (!map.containsKey('ata') &&
          (norm == 'ata' ||
              norm == 'chapter' ||
              norm == 'ata chapter' ||
              norm == 'ata no' ||
              norm == 'bolum')) {
        map['ata'] = col;
      } else if (!map.containsKey('location') &&
          (norm == 'location' ||
              norm.contains('location') ||
              norm.contains('station') ||
              norm.contains('istasyon') ||
              norm.contains('meydan') ||
              norm == 'yer')) {
        map['location'] = col;
      } else if (!map.containsKey('acType') &&
          (norm.contains('a/c type') ||
              norm.contains('aircraft type') ||
              norm.contains('ac type') ||
              norm.contains('ac model') ||
              norm.contains('ucak tipi'))) {
        map['acType'] = col;
      } else if (!map.containsKey('registration') &&
          (norm.contains('registration') ||
              norm.contains('a/c reg') ||
              norm.contains('ac reg') ||
              norm == 'reg' ||
              norm.contains('tescil') ||
              norm.contains('tail'))) {
        map['registration'] = col;
      } else if (!map.containsKey('recordRef') &&
          (norm.contains('maintenance record') ||
              norm.contains('record ref') ||
              norm.contains('work order') ||
              norm.contains('kayit ref') ||
              norm.contains('referans') ||
              norm == 'ref' ||
              norm == 'ref no' ||
              norm == 'w/o')) {
        map['recordRef'] = col;
      } else if (!map.containsKey('description') &&
          (norm.contains('task description') ||
              norm.contains('basic maintenance task') ||
              norm == 'description' ||
              norm == 'task' ||
              norm.contains('is aciklamasi') ||
              norm.contains('yapilan is') ||
              norm == 'aciklama')) {
        map['description'] = col;
      } else if (!map.containsKey('supervisor') &&
          (norm.contains('supervisor') ||
              norm.contains('onaylayici') ||
              norm.contains('certifying') ||
              norm.contains('approver'))) {
        map['supervisor'] = col;
      } else if (!map.containsKey('duration') &&
          (norm.contains('duration') ||
              norm.contains('hours') ||
              norm == 'm/h' ||
              norm.contains('sure') ||
              norm.contains('saat'))) {
        map['duration'] = col;
      } else if (!map.containsKey('maintenanceType') &&
          (norm.contains('type of maintenance') ||
              norm.contains('maintenance type') ||
              norm.contains('bakim tipi'))) {
        map['maintenanceType'] = col;
      }
    }

    return map;
  }

  static Map<String, int>? _tryDetectHeaderColumns(Map<int, String> cells) {
    if (cells.length < 2) return null;
    final map = _extractHeaderKeysRaw(cells);

    if (map.containsKey('description') || map.length >= 3) {
      // SHGM B1.1 17 sütunlu şablonda J..Q sütunları alt satırda tanımlanmış olabilir
      if (map['description'] == 1 && !map.containsKey('date')) {
        map['date'] = 9;
        map['location'] = 10;
        map['acType'] = 11;
        map['registration'] = 12;
        map['maintenanceType'] = 13;
        map['duration'] = 14;
        map['recordRef'] = 15;
        map['supervisor'] = 16;
      }
      return map;
    }
    return null;
  }

  static bool _looksLikeCoverOrTocSheet(
    List<({int rowNum, Map<int, String> cells})> rawRows,
  ) {
    for (var i = 0; i < rawRows.length && i < 25; i++) {
      for (final val in rawRows[i].cells.values) {
        final norm = TurkishSearch.normalize(val);
        if (norm.contains('chapter name') ||
            norm.contains('license no') ||
            norm.contains('licence no') ||
            norm.contains('date of birth') ||
            norm.contains('table of contents')) {
          return true;
        }
      }
    }
    return false;
  }

  static bool _isHeaderOrFooterRow({
    required String desc,
    required String rawDate,
    required String loc,
    required String acType,
    required String reg,
    required String sup,
    required String colA,
  }) {
    final normDesc = TurkishSearch.normalize(desc);
    final normDate = TurkishSearch.normalize(rawDate);
    final normLoc = TurkishSearch.normalize(loc);
    final normAc = TurkishSearch.normalize(acType);
    final normReg = TurkishSearch.normalize(reg);
    final normSup = TurkishSearch.normalize(sup);

    if (normDesc == 'task description' ||
        normDesc == 'basic maintenance task' ||
        normDesc == 'is aciklamasi' ||
        normDesc == 'chapter name' ||
        normDate == 'date' ||
        normDate == 'tarih' ||
        normDate.startsWith('date (') ||
        normLoc == 'location' ||
        normLoc == 'station' ||
        normAc == 'a/c type' ||
        normReg == 'registration' ||
        normReg.contains('license no') ||
        normReg.contains('licence no') ||
        normSup == 'supervisor') {
      return true;
    }
    if (normDesc.startsWith('1.for aircraft') ||
        normDesc.startsWith('2.types of maintenance')) {
      return true;
    }
    return false;
  }

  static int? _columnLettersToIndex(String cellRef) {
    if (cellRef.isEmpty) return null;
    var col = 0;
    var foundLetter = false;
    for (var i = 0; i < cellRef.length; i++) {
      final cu = cellRef.codeUnitAt(i);
      if (cu >= 65 && cu <= 90) {
        foundLetter = true;
        col = col * 26 + (cu - 64);
      } else if (cu >= 97 && cu <= 122) {
        foundLetter = true;
        col = col * 26 + (cu - 96);
      } else {
        break;
      }
    }
    return foundLetter ? col - 1 : null;
  }

  static const Map<String, int> _monthNameMap = {
    'jan': 1,
    'january': 1,
    'oca': 1,
    'ocak': 1,
    'feb': 2,
    'february': 2,
    'sub': 2,
    'subat': 2,
    'mar': 3,
    'march': 3,
    'mart': 3,
    'apr': 4,
    'april': 4,
    'nis': 4,
    'nisan': 4,
    'may': 5,
    'mayis': 5,
    'jun': 6,
    'june': 6,
    'haz': 6,
    'haziran': 6,
    'jul': 7,
    'july': 7,
    'tem': 7,
    'temmuz': 7,
    'aug': 8,
    'august': 8,
    'agu': 8,
    'agustos': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'eyl': 9,
    'eylul': 9,
    'oct': 10,
    'october': 10,
    'eki': 10,
    'ekim': 10,
    'nov': 11,
    'november': 11,
    'kas': 11,
    'kasim': 11,
    'dec': 12,
    'december': 12,
    'ara': 12,
    'aralik': 12,
  };

  static DateTime? _validatedCalendarDate(int y, int m, int d) {
    if (y < 1980 || y > 2100 || m < 1 || m > 12 || d < 1 || d > 31) {
      return null;
    }
    final dt = DateTime(y, m, d);
    if (dt.year != y || dt.month != m || dt.day != d) return null;
    return dt;
  }

  /// Rapor 4 Böl. 2.4: Çok katmanlı Excel tarih çözümleyici.
  /// - Sayısal (`int` / `double` veya sayısal string `46348` / `46348.54`) Excel Serial Date,
  /// - Metin tarihleri (`DD/MM/YY`, `DD/MM/YYYY`, `DD.MM.YYYY`, `DD-MM-YYYY`, `DD-MMM-YYYY`, `YYYY-MM-DD`).
  static DateTime? parseExcelDate(Object? rawInput) {
    if (rawInput == null) return null;
    if (rawInput is DateTime) {
      return DateTime(rawInput.year, rawInput.month, rawInput.day);
    }
    if (rawInput is num) {
      if (rawInput > 20000 && rawInput < 80000) {
        final utc = DateTime.utc(1899, 12, 30)
            .add(Duration(days: rawInput.floor()));
        return DateTime(utc.year, utc.month, utc.day);
      }
      return null;
    }

    final cleaned = rawInput
        .toString()
        .replaceAll('\u00A0', ' ')
        .trim()
        .replaceAll(RegExp(r"^'+"), '')
        .replaceAll('"', '')
        .trim();
    if (cleaned.isEmpty) return null;

    // 1. Excel seri gün numarası (Örn: 46348 veya saat bilgisiyle 46348.54 / 46348,54)
    final serialCandidate = cleaned.replaceAll(',', '.');
    if (RegExp(r'^\d{5}(?:\.\d+)?$').hasMatch(serialCandidate)) {
      final serial = double.tryParse(serialCandidate);
      if (serial != null && serial > 20000 && serial < 80000) {
        final utc = DateTime.utc(1899, 12, 30)
            .add(Duration(days: serial.floor()));
        return DateTime(utc.year, utc.month, utc.day);
      }
    }

    // 2. ISO 8601 (YYYY-MM-DD veya saat ekli YYYY-MM-DD HH:MM:SS)
    final isoMatch = RegExp(
      r'^(\d{4})[\-/.](\d{1,2})[\-/.](\d{1,2})(?:[T\s].*)?$',
    ).firstMatch(cleaned);
    if (isoMatch != null) {
      final dt = _validatedCalendarDate(
        int.parse(isoMatch.group(1)!),
        int.parse(isoMatch.group(2)!),
        int.parse(isoMatch.group(3)!),
      );
      if (dt != null) return dt;
    }

    // 3. DD.MM.YYYY, DD/MM/YY, DD-MM-YYYY, MM/DD/YYYY (isteğe bağlı saat ekli)
    final dmyMatch = RegExp(
      r'^(\d{1,2})[./\-\s](\d{1,2})[./\-\s](\d{2,4})(?:\s+\d{1,2}:\d{2}(?::\d{2})?)?$',
    ).firstMatch(cleaned);
    if (dmyMatch != null) {
      var d = int.parse(dmyMatch.group(1)!);
      var m = int.parse(dmyMatch.group(2)!);
      var y = int.parse(dmyMatch.group(3)!);
      if (y < 100) y += (y >= 70 ? 1900 : 2000);
      if (m > 12 && d <= 12) {
        final tmp = d;
        d = m;
        m = tmp;
      }
      final dt = _validatedCalendarDate(y, m, d);
      if (dt != null) return dt;
    }

    // 4. Ay adı içeren tarihler: 22-NOV-2026, 22 NOV 26, 22-Kas-2026, NOV 22 2026
    final namedDayFirst = RegExp(
      r'^(\d{1,2})[\s\-/.]+([a-zA-ZçğıöşüÇĞİÖŞÜ]{3,12})[\s\-/.]+(\d{2,4})(?:\s+.*)?$',
    ).firstMatch(cleaned);
    if (namedDayFirst != null) {
      final d = int.parse(namedDayFirst.group(1)!);
      final m = _monthNameMap[
          TurkishSearch.normalize(namedDayFirst.group(2)!)];
      var y = int.parse(namedDayFirst.group(3)!);
      if (y < 100) y += (y >= 70 ? 1900 : 2000);
      if (m != null) {
        final dt = _validatedCalendarDate(y, m, d);
        if (dt != null) return dt;
      }
    }

    final namedMonthFirst = RegExp(
      r'^([a-zA-ZçğıöşüÇĞİÖŞÜ]{3,12})[\s\-/.]+(\d{1,2}),?[\s\-/.]+(\d{2,4})(?:\s+.*)?$',
    ).firstMatch(cleaned);
    if (namedMonthFirst != null) {
      final m = _monthNameMap[
          TurkishSearch.normalize(namedMonthFirst.group(1)!)];
      final d = int.parse(namedMonthFirst.group(2)!);
      var y = int.parse(namedMonthFirst.group(3)!);
      if (y < 100) y += (y >= 70 ? 1900 : 2000);
      if (m != null) {
        final dt = _validatedCalendarDate(y, m, d);
        if (dt != null) return dt;
      }
    }

    final fallback = DateTime.tryParse(cleaned);
    if (fallback != null && fallback.year >= 1980 && fallback.year <= 2100) {
      return DateTime(fallback.year, fallback.month, fallback.day);
    }
    return null;
  }

  static double? _parseDurationHours(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final cleaned = trimmed
        .replaceAll(',', '.')
        .replaceAll(RegExp(r'[^0-9.]'), '');
    final val = double.tryParse(cleaned);
    return (val != null && val > 0) ? val : null;
  }

  static String _normalizeAta2Digit(String raw) {
    final m = RegExp(r'(\d{1,2})').firstMatch(raw.trim());
    if (m == null) return '';
    return m.group(1)!.padLeft(2, '0');
  }
}

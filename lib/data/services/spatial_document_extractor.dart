import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'document_profile_registry.dart';
import 'ocr_service.dart';
import 'task_card_extractor.dart';

class _IndexedLine {
  final int rowIndex;
  final OcrLine ocr;
  final String text;

  const _IndexedLine({
    required this.rowIndex,
    required this.ocr,
    required this.text,
  });

  ui.Rect get box => ocr.box;
}

class _CandidateCell {
  final String text;
  final ui.Rect box;
  final String? labelMatched;
  final bool sameRow;

  const _CandidateCell({
    required this.text,
    required this.box,
    this.labelMatched,
    this.sameRow = false,
  });
}

/// Faz 1–3 konumsal ayıklama ve belge profili motoru.
///
/// ML Kit'in döndürdüğü her satırın (left, top, right, bottom) koordinatını
/// kullanarak:
/// - Etiketlerin değer olarak kabul edilmesini engeller (Faz 1)
/// - Önce aynı satırda sağdaki hücreye, yoksa aynı sütunda alttaki hücreye bakar
/// - ATL sayfalarında Report / Corrective Action / Release sütunlarını ve
///   madde bloklarını ayırır; boş / SAME ITEM blokları eler (Faz 2)
/// - Saat, istasyon, tescil, tip ve ATA doğrulama/onarımlarını uygular (Faz 3)
class SpatialDocumentExtractor {
  static DocumentExtractionResult extract({
    required OcrResult ocr,
    required DocumentProfilesConfig config,
    required ExtractionContext context,
  }) {
    final hasRealBoxes = ocr.lines.isNotEmpty;
    final rawNormalized = TaskCardExtractor.normalizeOcrText(
      ocr.rowText.trim().isNotEmpty ? ocr.rowText : ocr.rawText,
    );

    if (rawNormalized.trim().isEmpty && ocr.lines.isEmpty) {
      return const DocumentExtractionResult(
        documentType: ScanDocumentType.generic,
        detectedProfile: 'GENERIC',
        items: [],
      );
    }

    final workingLines = hasRealBoxes
        ? [
            for (final l in ocr.lines)
              OcrLine(TaskCardExtractor.normalizeOcrText(l.text).trim(), l.box),
          ].where((l) => l.text.isNotEmpty).toList()
        : _buildSyntheticLines(rawNormalized);

    final fullUpper = workingLines.map((l) => l.text).join('\n').toUpperCase();
    final profile = config.detectProfile(fullUpper);
    final docType = profile.documentType;

    if (docType == ScanDocumentType.atl) {
      return _extractAtlDocument(
        lines: workingLines,
        hasRealBoxes: hasRealBoxes,
        pageWidth: _inferPageWidth(ocr, workingLines),
        pageHeight: _inferPageHeight(ocr, workingLines),
        profile: profile,
        config: config,
        context: context,
      );
    }

    final item = _extractSingleCard(
      lines: workingLines,
      hasRealBoxes: hasRealBoxes,
      pageWidth: _inferPageWidth(ocr, workingLines),
      profile: profile,
      config: config,
      context: context,
      itemIndex: 1,
    );

    return DocumentExtractionResult(
      documentType: docType,
      detectedProfile: profile.id,
      items: [item],
    );
  }

  static double _inferPageWidth(OcrResult ocr, List<OcrLine> lines) {
    if (ocr.imageWidth > 0) return ocr.imageWidth.toDouble();
    var maxR = 1000.0;
    for (final l in lines) {
      if (l.box.right > maxR) maxR = l.box.right;
    }
    return maxR;
  }

  static double _inferPageHeight(OcrResult ocr, List<OcrLine> lines) {
    if (ocr.imageHeight > 0) return ocr.imageHeight.toDouble();
    var maxB = 1400.0;
    for (final l in lines) {
      if (l.box.bottom > maxB) maxB = l.box.bottom;
    }
    return maxB;
  }

  static List<OcrLine> _buildSyntheticLines(String normalizedText) {
    final textLines = normalizedText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final out = <OcrLine>[];
    for (var i = 0; i < textLines.length; i++) {
      final y = 20.0 + i * 28.0;
      final width = math.max(120.0, textLines[i].length * 9.0);
      out.add(OcrLine(textLines[i], ui.Rect.fromLTWH(20, y, width, 20)));
    }
    return out;
  }

  static List<List<_IndexedLine>> _clusterRows(List<OcrLine> lines) {
    if (lines.isEmpty) return const [];
    final sorted = [...lines]
      ..sort((a, b) => a.box.center.dy.compareTo(b.box.center.dy));

    final rawRows = <List<OcrLine>>[];
    for (final line in sorted) {
      if (rawRows.isNotEmpty) {
        final row = rawRows.last;
        final ref = row.first.box;
        final tolerance =
            math.min(ref.height, line.box.height).clamp(8.0, 60.0) * 0.58;
        if ((line.box.center.dy - ref.center.dy).abs() <= tolerance) {
          row.add(line);
          continue;
        }
      }
      rawRows.add([line]);
    }

    final indexed = <List<_IndexedLine>>[];
    for (var r = 0; r < rawRows.length; r++) {
      final row = rawRows[r]..sort((a, b) => a.box.left.compareTo(b.box.left));
      indexed.add([
        for (final l in row) _IndexedLine(rowIndex: r, ocr: l, text: l.text),
      ]);
    }
    return indexed;
  }

  // ==================== TASK CARD / GENERIC EXTRACTION ====================

  static TaskCardExtractionResult _extractSingleCard({
    required List<OcrLine> lines,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfileDefinition profile,
    required DocumentProfilesConfig config,
    required ExtractionContext context,
    required int itemIndex,
    bool isAtlMode = false,
  }) {
    final rows = _clusterRows(lines);
    final flatLines = [for (final r in rows) ...r];
    final joinedRowText = rows
        .map((r) => r.map((c) => c.text).join('  '))
        .join('\n');

    ScannedFieldResult<T> safe<T>(
      String name,
      ScannedFieldResult<T>? Function() fn,
    ) {
      try {
        return fn() ?? ScannedFieldResult<T>.empty();
      } catch (e) {
        debugPrint('[STAMP-OCR] ayıklayıcı hatası ($name): $e');
        return ScannedFieldResult<T>.empty();
      }
    }

    List<String> labelsFor(String fieldKey, List<String> defaults) {
      final fromProfile = profile.fieldLabels[fieldKey] ?? defaults;
      final learned = [
        for (final entry in context.learnedLabelAliases.entries)
          if (entry.value == fieldKey) entry.key,
      ];
      return [...learned, ...fromProfile];
    }

    var reg = safe(
      'registration',
      () => _extractRegistration(
        rows: rows,
        flatLines: flatLines,
        joinedText: joinedRowText,
        labels: labelsFor('registration', const [
          'A/C REG',
          'AIRCRAFT REG',
          'REGISTRATION',
          'REG NO',
          'REG',
          'TAIL NO',
          'TESCİL',
        ]),
        hasRealBoxes: hasRealBoxes,
        pageWidth: pageWidth,
        config: config,
      ),
    );
    reg = OcrRepairHelper.checkRegistrationHistory(
      reg,
      context.knownRegistrations,
    );

    var acType = safe(
      'ac_type',
      () => _extractAcType(
        rows: rows,
        flatLines: flatLines,
        joinedText: joinedRowText,
        labels: labelsFor('acType', const [
          'A/C TYPE',
          'AIRCRAFT TYPE',
          'AIRCRAFT MODEL',
          'MODEL',
          'TYPE',
        ]),
        hasRealBoxes: hasRealBoxes,
        pageWidth: pageWidth,
        config: config,
      ),
    );
    acType = OcrRepairHelper.checkAcTypeHistory(acType, context.knownAcTypes);

    final ata = safe(
      'ata',
      () => _extractAta(
        rows: rows,
        flatLines: flatLines,
        joinedText: joinedRowText,
        labels: labelsFor('ata', const [
          'ATA CHAPTER',
          'ATA NO',
          'ATA',
          'CHAPTER',
          'CH NO',
        ]),
        hasRealBoxes: hasRealBoxes,
        pageWidth: pageWidth,
        config: config,
        validAtaChapters: context.validAtaChapters,
      ),
    );

    final ref = safe(
      'record_ref',
      () => _extractRecordRef(
        rows: rows,
        flatLines: flatLines,
        joinedText: joinedRowText,
        labels: labelsFor('recordRef', const [
          'W/O NO',
          'WO NO',
          'WORK ORDER NO',
          'WORK ORDER',
          'W/O',
          'WO',
          'TASK CARD NO',
          'TASK CARD',
          'CARD NO',
          'NRC NO',
          'NRC',
          'TLB NO',
          'TLB',
          'ATL NO',
          'ATL',
          'REF NO',
          'REF',
        ]),
        hasRealBoxes: hasRealBoxes,
        pageWidth: pageWidth,
        config: config,
      ),
    );

    final loc = safe(
      'location',
      () => _extractLocation(
        rows: rows,
        flatLines: flatLines,
        joinedText: joinedRowText,
        labels: labelsFor('location', const [
          'STATION',
          'LOCATION',
          'LOC',
          'STN',
          'BASE',
          'AIRPORT',
          'MEYDAN',
          'İSTASYON',
          'ISTASYON',
        ]),
        hasRealBoxes: hasRealBoxes,
        pageWidth: pageWidth,
        config: config,
        knownLocations: context.mergedLocations(config.knownAirports),
        allowUnlabeledFallback: !isAtlMode,
      ),
    );

    final dt = safe(
      'date',
      () => _extractDate(
        rows: rows,
        flatLines: flatLines,
        joinedText: joinedRowText,
        labels: labelsFor('date', const [
          'RELEASE DATE',
          'COMPLETION DATE',
          'WORK DATE',
          'SIGN DATE',
          'SIGNED DATE',
          'DATE',
          'TARİH',
          'TARIH',
          'SIGNED',
        ]),
        hasRealBoxes: hasRealBoxes,
        pageWidth: pageWidth,
        config: config,
        allowUnlabeledFallback: !isAtlMode,
      ),
    );

    final dur = safe(
      'duration',
      () => isAtlMode
          ? const ScannedFieldResult<double>.empty()
          : _extractDuration(
              rows: rows,
              flatLines: flatLines,
              joinedText: joinedRowText,
              labels: labelsFor('duration', const [
                'MAN HOURS',
                'MAN HOUR',
                'M/H',
                'M.H.',
                'MH',
                'DURATION',
                'TOTAL TIME',
                'WORK TIME',
                'HOURS',
                'SÜRE',
                'SURE',
                'ZAMAN',
              ]),
              hasRealBoxes: hasRealBoxes,
              pageWidth: pageWidth,
              config: config,
            ),
    );

    final desc = safe(
      'description',
      () => _extractDescription(
        rows: rows,
        labels: labelsFor('description', const [
          'TASK DESCRIPTION',
          'WORK DESCRIPTION',
          'JOB DESCRIPTION',
          'İŞ TANIMI',
          'IS TANIMI',
          'YAPILAN İŞ',
          'YAPILAN IS',
          'WORK PERFORMED',
          'CORRECTIVE ACTION',
          'ACTION TAKEN',
          'RECTIFICATION',
          'DEFECT DESCRIPTION',
          'DESCRIPTION',
          'TASK TITLE',
          'SUBJECT',
          'TASK',
        ]),
        hasRealBoxes: hasRealBoxes,
        pageWidth: pageWidth,
        config: config,
      ),
    );

    final stamp = safe(
      'approver_stamp',
      () => _extractApproverStamp(
        rows: rows,
        flatLines: flatLines,
        labels: labelsFor('stamp', const [
          'STAMP/SIGN',
          'SIGN/STAMP',
          'STAMP',
          'AUTH NO',
          'AUTH',
          'CRS',
          'RELEASE',
          'INSPECTOR',
          'SUPERVISOR',
          'MECH',
          'SIGNED',
          'SIGNATURE',
          'SIGN',
          'ONAY',
        ]),
        hasRealBoxes: hasRealBoxes,
        pageWidth: pageWidth,
        config: config,
        knownSupervisors: context.knownSupervisors,
      ),
    );

    ScannedFieldResult<T> applyQualityWarning<T>(ScannedFieldResult<T> f) {
      if (!context.hasQualityWarning || f.value == null) return f;
      if (f.confidence < 0.90) {
        return f.copyWith(forceReview: true);
      }
      return f;
    }

    return TaskCardExtractionResult(
      detectedProfile: profile.id,
      documentType: profile.documentType,
      itemIndex: itemIndex,
      registration: applyQualityWarning(reg),
      date: applyQualityWarning(dt),
      acType: applyQualityWarning(acType),
      ataChapter: applyQualityWarning(ata),
      recordRef: applyQualityWarning(ref),
      description: applyQualityWarning(desc),
      location: applyQualityWarning(loc),
      durationHours: applyQualityWarning(dur),
      approverStamp: applyQualityWarning(stamp),
    );
  }

  // ==================== ATL MULTI-ITEM LAYOUT ENGINE ====================

  static DocumentExtractionResult _extractAtlDocument({
    required List<OcrLine> lines,
    required bool hasRealBoxes,
    required double pageWidth,
    required double pageHeight,
    required DocumentProfileDefinition profile,
    required DocumentProfilesConfig config,
    required ExtractionContext context,
  }) {
    final rows = _clusterRows(lines);
    final flatLines = [for (final r in rows) ...r];
    final joinedText = rows.map((r) => r.map((c) => c.text).join('  ')).join('\n');

    // 1. Sütun başlıklarını ve tablo üst sınırını bul.
    final reportAnchors =
        profile.columnAnchors['report'] ??
        const ['REPORT', 'DEFECT', 'DEFECTS', 'DISCREPANCY'];
    final actionAnchors =
        profile.columnAnchors['action'] ??
        const ['CORRECTIVE ACTION', 'ACTION TAKEN', 'RECTIFICATION'];
    final releaseAnchors =
        profile.columnAnchors['release'] ??
        const ['RELEASE', 'CRS', 'CERTIFICATION', 'STAMP'];

    _IndexedLine? reportHdr;
    _IndexedLine? actionHdr;
    _IndexedLine? releaseHdr;

    for (final line in flatLines) {
      final norm = DocumentProfilesConfig.normalizeLabelToken(line.text);
      if (reportHdr == null &&
          reportAnchors.any((a) => norm == DocumentProfilesConfig.normalizeLabelToken(a) || norm.startsWith('${DocumentProfilesConfig.normalizeLabelToken(a)} '))) {
        reportHdr = line;
      }
      if (actionHdr == null &&
          actionAnchors.any((a) => norm.contains(DocumentProfilesConfig.normalizeLabelToken(a)))) {
        actionHdr = line;
      }
      if (releaseHdr == null &&
          releaseAnchors.any((a) => norm.contains(DocumentProfilesConfig.normalizeLabelToken(a)))) {
        releaseHdr = line;
      }
    }

    var actionMinX = pageWidth * 0.34;
    var releaseMinX = pageWidth * 0.70;
    if (hasRealBoxes) {
      if (reportHdr != null && actionHdr != null) {
        actionMinX = (reportHdr.box.right + actionHdr.box.left) * 0.5;
      } else if (actionHdr != null) {
        actionMinX = math.max(pageWidth * 0.25, actionHdr.box.left - 24);
      }
      if (actionHdr != null && releaseHdr != null) {
        releaseMinX = (actionHdr.box.right + releaseHdr.box.left) * 0.5;
      } else if (releaseHdr != null) {
        releaseMinX = math.max(actionMinX + 80, releaseHdr.box.left - 24);
      }
    }

    // 2. Sayfa üst bilgisi (tescil, tip, ATL sayfa no)
    final headerMaxY = [
      if (reportHdr != null) reportHdr.box.bottom,
      if (actionHdr != null) actionHdr.box.bottom,
      if (releaseHdr != null) releaseHdr.box.bottom,
    ].fold<double>(0.0, math.max);

    final headerLines = headerMaxY > 0
        ? [
            for (final l in flatLines)
              if (l.box.top <= headerMaxY + 8) l.ocr,
          ]
        : [
            for (final l in flatLines)
              if (l.box.top <= pageHeight * 0.38) l.ocr,
          ];

    final headerRows = _clusterRows(
      headerLines.isNotEmpty ? headerLines : lines,
    );
    final headerFlat = [for (final r in headerRows) ...r];

    var sharedReg = _extractRegistration(
      rows: headerRows,
      flatLines: headerFlat,
      joinedText: headerRows.map((r) => r.map((c) => c.text).join('  ')).join('\n'),
      labels: const ['A/C REG', 'AIRCRAFT REG', 'REGISTRATION', 'REG NO', 'REG'],
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
    );
    if (sharedReg == null || sharedReg.value == null) {
      sharedReg = _extractRegistration(
        rows: rows,
        flatLines: flatLines,
        joinedText: joinedText,
        labels: const ['A/C REG', 'AIRCRAFT REG', 'REGISTRATION', 'REG NO', 'REG'],
        hasRealBoxes: hasRealBoxes,
        pageWidth: pageWidth,
        config: config,
      );
    }
    if (sharedReg != null) {
      sharedReg = OcrRepairHelper.checkRegistrationHistory(
        sharedReg,
        context.knownRegistrations,
      );
    }

    var sharedAcType = _extractAcType(
      rows: headerRows,
      flatLines: headerFlat,
      joinedText: headerRows.map((r) => r.map((c) => c.text).join('  ')).join('\n'),
      labels: const ['A/C TYPE', 'AIRCRAFT TYPE', 'AIRCRAFT MODEL', 'MODEL', 'TYPE'],
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
    );
    sharedAcType ??= _extractAcType(
      rows: rows,
      flatLines: flatLines,
      joinedText: joinedText,
      labels: const ['A/C TYPE', 'AIRCRAFT TYPE', 'AIRCRAFT MODEL', 'MODEL', 'TYPE'],
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
    );
    if (sharedAcType != null) {
      sharedAcType = OcrRepairHelper.checkAcTypeHistory(
        sharedAcType,
        context.knownAcTypes,
      );
    }

    final sharedAtlRef = _extractAtlPageRef(
      lines: headerFlat.isNotEmpty ? headerFlat : flatLines,
      allLines: flatLines,
      pageHeight: pageHeight,
      profile: profile,
    );

    // 3. Düz metin (kutu koordinatı olmayan) ATL bölme desteği
    if (!hasRealBoxes) {
      return _extractAtlFromPlainText(
        lines: lines,
        config: config,
        context: context,
        profile: profile,
        sharedReg: sharedReg ?? const ScannedFieldResult.empty(),
        sharedAcType: sharedAcType ?? const ScannedFieldResult.empty(),
        sharedAtlRef: sharedAtlRef ?? const ScannedFieldResult.empty(),
      );
    }

    // 4. Tablo gövdesi satırlarını madde bloklarına ayır.
    final bodyTopY = headerMaxY > 0 ? headerMaxY + 4 : pageHeight * 0.16;
    final bodyLines = [
      for (final l in flatLines)
        if (l.box.center.dy > bodyTopY) l,
    ];
    if (bodyLines.isEmpty) {
      return DocumentExtractionResult(
        documentType: ScanDocumentType.atl,
        detectedProfile: profile.id,
        items: const [],
        ignoredBlockReasons: const ['Belge tablosunda işlenecek satır bulunamadı.'],
      );
    }

    final bands = _segmentAtlBands(
      bodyLines: bodyLines,
      actionMinX: actionMinX,
      pageHeight: pageHeight,
    );

    final validItems = <TaskCardExtractionResult>[];
    final ignoredReasons = <String>[];

    for (var bIdx = 0; bIdx < bands.length; bIdx++) {
      final bandLines = bands[bIdx];
      final itemNo = bIdx + 1;

      final reportCols = <OcrLine>[];
      final actionCols = <OcrLine>[];
      final releaseCols = <OcrLine>[];
      for (final l in bandLines) {
        final cx = l.box.center.dx;
        if (cx < actionMinX) {
          reportCols.add(l.ocr);
        } else if (cx < releaseMinX) {
          actionCols.add(l.ocr);
        } else {
          releaseCols.add(l.ocr);
        }
      }

      // Boş veya SAME ITEM / NIL blok kontrolü
      final blockStatus = _classifyAtlBlockContent(
        reportCols: reportCols,
        actionCols: actionCols,
        releaseCols: releaseCols,
        config: config,
      );
      if (blockStatus.shouldSkip) {
        ignoredReasons.add('Madde $itemNo: ${blockStatus.reason}');
        continue;
      }

      final bandRows = _clusterRows([for (final l in bandLines) l.ocr]);
      final bandFlat = [for (final r in bandRows) ...r];

      // ATA: öncelikle blok içinde ara
      final ata = _extractAta(
            rows: bandRows,
            flatLines: bandFlat,
            joinedText: bandRows.map((r) => r.map((c) => c.text).join('  ')).join('\n'),
            labels: const ['ATA CHAPTER', 'ATA NO', 'ATA', 'CHAPTER', 'CH NO'],
            hasRealBoxes: true,
            pageWidth: pageWidth,
            config: config,
            validAtaChapters: context.validAtaChapters,
          ) ??
          const ScannedFieldResult<String>.empty();

      // Açıklama: Action sütunundan, el yazısı şüphesiyle (Kontrol et)
      var desc = _extractAtlActionDescription(
        actionCols: actionCols,
        reportCols: reportCols,
        config: config,
      );

      // Tarih, istasyon, mühür: Release sütunundan
      final releaseRows = _clusterRows(releaseCols);
      final releaseFlat = [for (final r in releaseRows) ...r];
      final releaseText = releaseRows
          .map((r) => r.map((c) => c.text).join('  '))
          .join('\n');

      var date = _extractDate(
            rows: releaseRows,
            flatLines: releaseFlat,
            joinedText: releaseText,
            labels: const [
              'RELEASE DATE',
              'SIGN DATE',
              'SIGNED DATE',
              'DATE',
              'TARİH',
              'SIGNED',
            ],
            hasRealBoxes: true,
            pageWidth: pageWidth,
            config: config,
            allowUnlabeledFallback: true,
          ) ??
          const ScannedFieldResult<DateTime>.empty();
      if (date.value != null) {
        // ATL release tarihleri çoğu kez el yazılı olduğundan kontrol işaretiyle gelir.
        date = date.copyWith(forceReview: true);
      }

      var location = _extractLocation(
            rows: releaseRows,
            flatLines: releaseFlat,
            joinedText: releaseText,
            labels: const [
              'STATION',
              'STN',
              'LOC',
              'LOCATION',
              'BASE',
              'AIRPORT',
              'MEYDAN',
            ],
            hasRealBoxes: true,
            pageWidth: pageWidth,
            config: config,
            knownLocations: context.mergedLocations(config.knownAirports),
            allowUnlabeledFallback: true,
          ) ??
          const ScannedFieldResult<String>.empty();
      if (location.value == null) {
        // Bazen istasyon aynı blok içinde Release sol sınırında olabilir
        location = _extractLocation(
              rows: bandRows,
              flatLines: bandFlat,
              joinedText: bandRows.map((r) => r.map((c) => c.text).join('  ')).join('\n'),
              labels: const ['STATION', 'STN', 'LOC', 'LOCATION'],
              hasRealBoxes: true,
              pageWidth: pageWidth,
              config: config,
              knownLocations: context.mergedLocations(config.knownAirports),
              allowUnlabeledFallback: false,
            ) ??
            const ScannedFieldResult<String>.empty();
      }

      final stamp = _extractApproverStamp(
            rows: releaseRows.isNotEmpty ? releaseRows : bandRows,
            flatLines: releaseFlat.isNotEmpty ? releaseFlat : bandFlat,
            labels: const [
              'STAMP/SIGN',
              'SIGN/STAMP',
              'STAMP',
              'AUTH NO',
              'AUTH',
              'RELEASE',
              'CRS',
              'MECH',
              'SIGN',
            ],
            hasRealBoxes: true,
            pageWidth: pageWidth,
            config: config,
            knownSupervisors: context.knownSupervisors,
            preferAnyStampToken: releaseCols.isNotEmpty,
          ) ??
          const ScannedFieldResult<String>.empty();

      // Anlamlı bir bakım maddesi yoksa (sadece rastgele rakam/etiket) ekleme.
      if (desc.value == null && ata.value == null && stamp.value == null) {
        ignoredReasons.add('Madde $itemNo: yeterli bakım verisi yok');
        continue;
      }

      validItems.add(
        TaskCardExtractionResult(
          detectedProfile: profile.id,
          documentType: ScanDocumentType.atl,
          itemIndex: itemNo,
          registration: sharedReg ?? const ScannedFieldResult.empty(),
          acType: sharedAcType ?? const ScannedFieldResult.empty(),
          recordRef: sharedAtlRef ?? const ScannedFieldResult.empty(),
          ataChapter: ata,
          description: desc,
          date: date,
          location: location,
          durationHours: const ScannedFieldResult.empty(),
          approverStamp: stamp,
        ),
      );
    }

    return DocumentExtractionResult(
      documentType: ScanDocumentType.atl,
      detectedProfile: profile.id,
      items: validItems,
      ignoredBlockReasons: ignoredReasons,
    );
  }

  static DocumentExtractionResult _extractAtlFromPlainText({
    required List<OcrLine> lines,
    required DocumentProfilesConfig config,
    required ExtractionContext context,
    required DocumentProfileDefinition profile,
    required ScannedFieldResult<String> sharedReg,
    required ScannedFieldResult<String> sharedAcType,
    required ScannedFieldResult<String> sharedAtlRef,
  }) {
    // Metinde "ITEM 1" / "ITEM 2" işaretleri varsa böl
    final chunks = <List<OcrLine>>[];
    List<OcrLine>? current;
    final itemHeaderRegex = RegExp(r'^(?:ITEM\s*(?:NO\.?\s*)?#?\d+\b)', caseSensitive: false);
    for (final l in lines) {
      if (itemHeaderRegex.hasMatch(l.text.trim())) {
        if (current != null && current.isNotEmpty) {
          chunks.add(current);
        }
        current = [l];
      } else {
        current ??= [];
        current.add(l);
      }
    }
    if (current != null && current.isNotEmpty) {
      chunks.add(current);
    }
    if (chunks.isEmpty) chunks.add(lines);

    final items = <TaskCardExtractionResult>[];
    final ignored = <String>[];
    for (var i = 0; i < chunks.length; i++) {
      final chunk = chunks[i];
      final blockText = chunk.map((e) => e.text).join(' ');
      final norm = DocumentProfilesConfig.normalizeLabelToken(blockText);
      final hasSameItem = config.sameItemMarkers.any(norm.contains);
      if (hasSameItem && !norm.contains('CORRECTIVE ACTION')) {
        ignored.add('Madde ${i + 1}: SAME ITEM atıfı');
        continue;
      }
      final res = _extractSingleCard(
        lines: chunk,
        hasRealBoxes: false,
        pageWidth: 1000,
        profile: profile,
        config: config,
        context: context,
        itemIndex: i + 1,
        isAtlMode: true,
      );
      if (res.description.value == null &&
          res.ataChapter.value == null &&
          res.approverStamp.value == null) {
        ignored.add('Madde ${i + 1}: boş / NIL');
        continue;
      }
      items.add(
        TaskCardExtractionResult(
          detectedProfile: profile.id,
          documentType: ScanDocumentType.atl,
          itemIndex: i + 1,
          registration: res.registration.value != null ? res.registration : sharedReg,
          acType: res.acType.value != null ? res.acType : sharedAcType,
          recordRef: res.recordRef.value != null ? res.recordRef : sharedAtlRef,
          ataChapter: res.ataChapter,
          description: res.description.copyWith(isHandwrittenSuspect: true),
          date: res.date.value != null
              ? res.date.copyWith(forceReview: true)
              : res.date,
          location: res.location,
          durationHours: const ScannedFieldResult.empty(),
          approverStamp: res.approverStamp,
        ),
      );
    }

    return DocumentExtractionResult(
      documentType: ScanDocumentType.atl,
      detectedProfile: profile.id,
      items: items,
      ignoredBlockReasons: ignored,
    );
  }

  static List<List<_IndexedLine>> _segmentAtlBands({
    required List<_IndexedLine> bodyLines,
    required double actionMinX,
    required double pageHeight,
  }) {
    final anchorYs = <double>[];
    final itemStartRegex = RegExp(
      r'^(?:ITEM\s*(?:NO\.?\s*)?#?\s*[1-9]|NO\.?\s*[1-9]\b|[1-9][.)]$)',
      caseSensitive: false,
    );

    for (final l in bodyLines) {
      if (l.box.left <= actionMinX * 0.65 && itemStartRegex.hasMatch(l.text.trim())) {
        if (anchorYs.isEmpty || (l.box.top - anchorYs.last).abs() > pageHeight * 0.08) {
          anchorYs.add(l.box.top);
        }
      }
    }

    // Açık ITEM 1/2 etiketi yoksa tekrarlayan "CORRECTIVE ACTION" veya "P/N ON"
    // blok başlangıçlarına ya da büyük dikey boşluklara bak.
    if (anchorYs.length < 2) {
      final repeatedAnchors = <double>[];
      for (final l in bodyLines) {
        final norm = DocumentProfilesConfig.normalizeLabelToken(l.text);
        if (norm == 'ATA' || norm == 'P N ON' || norm == 'CORRECTIVE ACTION') {
          if (repeatedAnchors.isEmpty ||
              (l.box.top - repeatedAnchors.last).abs() > pageHeight * 0.16) {
            repeatedAnchors.add(l.box.top - 40);
          }
        }
      }
      if (repeatedAnchors.length >= 2) {
        anchorYs
          ..clear()
          ..addAll(repeatedAnchors);
      }
    }

    if (anchorYs.length < 2) {
      return [bodyLines];
    }

    anchorYs.sort();
    final bands = List.generate(anchorYs.length, (_) => <_IndexedLine>[]);
    for (final l in bodyLines) {
      var target = 0;
      for (var i = 1; i < anchorYs.length; i++) {
        if (l.box.center.dy >= anchorYs[i] - 12) {
          target = i;
        }
      }
      bands[target].add(l);
    }
    return bands.where((b) => b.isNotEmpty).toList();
  }

  static ({bool shouldSkip, String reason}) _classifyAtlBlockContent({
    required List<OcrLine> reportCols,
    required List<OcrLine> actionCols,
    required List<OcrLine> releaseCols,
    required DocumentProfilesConfig config,
  }) {
    bool isMeaningfulLine(String raw) {
      final cleaned = raw
          .trim()
          .replaceAll(RegExp(r'^[/:\-_.,|]+|[/:\-_.,|]+$'), '')
          .trim();
      if (cleaned.isEmpty) return false;
      if (config.isKnownLabelText(cleaned)) return false;
      if (RegExp(r'^(?:ITEM\s*)?[1-9][.)]?$', caseSensitive: false)
          .hasMatch(cleaned)) {
        return false;
      }
      return true;
    }

    final reportMeaningful =
        reportCols.where((l) => isMeaningfulLine(l.text)).toList();
    final actionMeaningful =
        actionCols.where((l) => isMeaningfulLine(l.text)).toList();
    final releaseMeaningful =
        releaseCols.where((l) => isMeaningfulLine(l.text)).toList();

    final workCombined = [
      ...reportMeaningful.map((l) => l.text),
      ...actionMeaningful.map((l) => l.text),
    ].join(' ');
    final workNorm = DocumentProfilesConfig.normalizeLabelToken(workCombined);

    if (reportMeaningful.isEmpty &&
        actionMeaningful.isEmpty &&
        releaseMeaningful.isEmpty) {
      return (shouldSkip: true, reason: 'boş blok');
    }

    // "SAME ITEM" / "SAME AS ITEM 1" atıfları madde üretmez.
    if (config.sameItemMarkers.any(workNorm.contains) &&
        actionMeaningful.length <= 1 &&
        workNorm.split(' ').length <= 8) {
      return (shouldSkip: true, reason: 'SAME ITEM atıfı');
    }

    // "NIL" / "NO DEFECTS" / "VOID" kontrolü ("NO DEFECTS" içindeki "NO" korunur).
    final stripItemWords = workNorm
        .replaceAll(RegExp(r'\bITEM(?:\s+NO)?\b|\b[1-9]\b'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (stripItemWords.isEmpty ||
        config.emptyBlockMarkers.contains(workNorm) ||
        config.emptyBlockMarkers.contains(stripItemWords)) {
      return (shouldSkip: true, reason: 'boş / NIL blok');
    }

    if (actionMeaningful.isEmpty && reportMeaningful.isEmpty) {
      return (shouldSkip: true, reason: 'yalnızca basılı etiketler mevcut');
    }

    return (shouldSkip: false, reason: '');
  }

  static ScannedFieldResult<String> _extractAtlActionDescription({
    required List<OcrLine> actionCols,
    required List<OcrLine> reportCols,
    required DocumentProfilesConfig config,
  }) {
    List<OcrLine> usableLines(List<OcrLine> input) {
      final rows = _clusterRows(input);
      final out = <OcrLine>[];
      for (final r in rows) {
        final lineText = r.map((e) => e.text).join(' ').trim();
        final stripped = _stripDescriptionLabelPrefix(lineText, config);
        if (stripped.isEmpty) continue;
        if (config.isKnownLabelText(stripped)) continue;
        if (_looksLikeComponentOrMetaLine(stripped)) continue;
        if (stripped.length < 4) continue;
        final unionBox = _unionRect(r.map((e) => e.box));
        out.add(OcrLine(stripped, unionBox));
      }
      return out;
    }

    var candidates = usableLines(actionCols);
    if (candidates.isEmpty) {
      candidates = usableLines(reportCols);
    }
    if (candidates.isEmpty) {
      return const ScannedFieldResult.empty();
    }

    final joinedRaw = candidates.map((c) => c.text).join(' ');
    final repaired = OcrRepairHelper.repairClockTimes(joinedRaw);
    return ScannedFieldResult<String>(
      value: repaired,
      confidence: 0.78,
      sourceBox: _unionRect(candidates.map((c) => c.box)),
      sourceText: joinedRaw,
      repairNote: repaired != joinedRaw ? 'Saat noktalama onarıldı' : null,
      forceReview: true,
      isHandwrittenSuspect: true,
    );
  }

  static ScannedFieldResult<String>? _extractAtlPageRef({
    required List<_IndexedLine> lines,
    required List<_IndexedLine> allLines,
    required double pageHeight,
    required DocumentProfileDefinition profile,
  }) {
    // 1. № 007788 / Ne 007788 / PAGE NO 007788 / ATL 7788
    final atlPageRegex = RegExp(
      r'(?:№|N°|N0|NE|NO\.?|PAGE\s*NO|ATL(?:\s*NO)?|TECH\s*LOG(?:\s*NO)?|TLB(?:\s*NO)?)\s*[:#.\-]?\s*([0-9OIlSB]{3,7})\b',
      caseSensitive: false,
    );
    for (final line in lines) {
      final m = atlPageRegex.firstMatch(line.text);
      if (m != null) {
        final rawDigits = m.group(1)!;
        final fixedDigits = OcrRepairHelper.repairDigits(rawDigits);
        if (RegExp(r'^\d{3,7}$').hasMatch(fixedDigits)) {
          final strippedZeros = fixedDigits.replaceFirst(RegExp(r'^0+'), '');
          final canonicalDigits =
              strippedZeros.isEmpty ? fixedDigits : strippedZeros;
          final prefix =
              line.text.toUpperCase().contains('TLB') ? 'TLB-' : 'ATL ';
          final value = '$prefix$canonicalDigits';
          final wasRepaired = fixedDigits != rawDigits;
          return ScannedFieldResult<String>(
            value: value,
            confidence: wasRepaired ? 0.78 : 0.92,
            sourceBox: line.box,
            sourceText: m.group(0),
            repairNote: wasRepaired ? '$rawDigits → $canonicalDigits' : null,
            forceReview: wasRepaired,
          );
        }
      }
    }

    // 2. Üst bölgede tek başına duran "007788" veya prefixed ATL-XXXX
    for (final line in allLines) {
      if (line.box.top > pageHeight * 0.25) break;
      final standaloneZeroPadded =
          RegExp(r'^(0\d{4,6})$').firstMatch(line.text.trim());
      if (standaloneZeroPadded != null) {
        final raw = standaloneZeroPadded.group(1)!;
        final numPart = raw.replaceFirst(RegExp(r'^0+'), '');
        return ScannedFieldResult<String>(
          value: 'ATL $numPart',
          confidence: 0.85,
          sourceBox: line.box,
          sourceText: raw,
        );
      }
    }
    return null;
  }

  // ==================== SPATIAL CELL NEIGHBOR SEARCH (FAZ 1) ====================

  /// Etiketin önce aynı satırdaki devamını (inline veya sağdaki hücre),
  /// sonra aynı sütunda hemen alttaki hücreyi döndürür.
  /// Sağdaki veya alttaki hücre bilinen başka bir etikettir ise atlanır/durur.
  static List<_CandidateCell> _findLabelCandidates({
    required List<List<_IndexedLine>> rows,
    required List<String> labels,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfilesConfig config,
    int maxBelowRows = 2,
  }) {
    final sortedLabels = [...labels]
      ..sort((a, b) => b.length.compareTo(a.length));
    final normLabels = [
      for (final l in sortedLabels)
        (raw: l, norm: DocumentProfilesConfig.normalizeLabelToken(l)),
    ].where((e) => e.norm.isNotEmpty).toList();

    final results = <_CandidateCell>[];

    for (var rIdx = 0; rIdx < rows.length; rIdx++) {
      final row = rows[rIdx];
      for (var cIdx = 0; cIdx < row.length; cIdx++) {
        final cell = row[cIdx];
        final lineText = cell.text;
        final foldedLine = _foldTurkish1to1(lineText);

        for (final entry in normLabels) {
          final foldedLabel = _foldTurkish1to1(entry.raw);
          final escaped = RegExp.escape(foldedLabel)
              .replaceAll(r'\ ', r'\s*')
              .replaceAll(r'\/', r'[/\\]?');
          // Etiket tam sınırda olmalı (Türkçe karakterler 1:1 katlandığı için indeksler korunur).
          final pattern = RegExp(
            '(?<=^|[^A-Za-z0-9])$escaped(?![A-Za-z0-9])\\s*([:=\\-#]?)(.*)\$',
            caseSensitive: false,
          );
          final m = pattern.firstMatch(foldedLine);
          if (m == null) continue;

          final matchedSuffix = m.group(2) ?? '';
          final rawSuffix = matchedSuffix.isEmpty
              ? ''
              : lineText.substring(lineText.length - matchedSuffix.length);
          final inlineAfter = rawSuffix.trim();
          final normCell = DocumentProfilesConfig.normalizeLabelToken(lineText);

          // 1. Aynı satır içi devam (inline)
          if (inlineAfter.isNotEmpty && !config.isKnownLabelText(inlineAfter)) {
            results.add(
              _CandidateCell(
                text: inlineAfter,
                box: cell.box,
                labelMatched: entry.raw,
                sameRow: true,
              ),
            );
          }

          // Etiketin bulunduğu yatay sütun sınırlarını hesapla
          final matchRatioStart =
              lineText.isEmpty ? 0.0 : m.start / lineText.length;
          final estLeft = hasRealBoxes
              ? cell.box.left + cell.box.width * matchRatioStart * 0.8
              : cell.box.left;
          final estRight = cell.box.right;

          final _IndexedLine? prevInRow = cIdx > 0 ? row[cIdx - 1] : null;
          final _IndexedLine? nextInRow =
              cIdx + 1 < row.length ? row[cIdx + 1] : null;

          // 2. Aynı görsel satırda sağdaki hücre (ancak sağdaki hücre BAŞKA bir
          //    etiket değilse!). TC-04'te "STATION" sağında "ATA" durduğu için durur!
          if (nextInRow != null) {
            final rightIsLabel = config.isKnownLabelText(nextInRow.text) ||
                _startsWithKnownLabel(nextInRow.text, config);
            if (!rightIsLabel && inlineAfter.isEmpty) {
              results.add(
                _CandidateCell(
                  text: nextInRow.text,
                  box: nextInRow.box,
                  labelMatched: entry.raw,
                  sameRow: true,
                ),
              );
            }
          }

          // 3. Aynı sütunda hemen alttaki hücre (en fazla maxBelowRows aşağı).
          if (hasRealBoxes &&
              (inlineAfter.isEmpty ||
                  normCell == entry.norm ||
                  _startsWithKnownLabel(inlineAfter, config) ||
                  config.isKnownLabelText(inlineAfter))) {
            final colLeft = prevInRow != null
                ? (prevInRow.box.right + estLeft) * 0.5
                : math.max(0.0, estLeft - 45);
            final colRight = nextInRow != null
                ? (estRight + nextInRow.box.left) * 0.5
                : math.min(pageWidth, estRight + 95);

            final belowCandidates = <_IndexedLine>[];
            final maxYBottom =
                cell.box.bottom + math.max(30.0, cell.box.height) * (maxBelowRows + 1.8);

            for (var rr = rIdx + 1; rr < rows.length; rr++) {
              final nextRow = rows[rr];
              if (nextRow.first.box.top > maxYBottom) break;
              var foundInRow = false;
              for (final below in nextRow) {
                if (below.box.center.dy <= cell.box.center.dy + 2) continue;
                final horizOverlap = math.min(below.box.right, colRight) -
                    math.max(below.box.left, colLeft);
                final centerInside = below.box.center.dx >= colLeft &&
                    below.box.center.dx <= colRight;
                if (horizOverlap > 8 || centerInside) {
                  foundInRow = true;
                  if (config.isKnownLabelText(below.text)) {
                    // Başka bir başlık satırına denk geldiyse aramayı kes.
                    rr = rows.length;
                    break;
                  }
                  belowCandidates.add(below);
                }
              }
              if (foundInRow && belowCandidates.length >= maxBelowRows) break;
            }

            if (belowCandidates.isNotEmpty) {
              results.add(
                _CandidateCell(
                  text: belowCandidates.map((e) => e.text).join(' '),
                  box: _unionRect(belowCandidates.map((e) => e.box)),
                  labelMatched: entry.raw,
                  sameRow: false,
                ),
              );
            }
          } else if (!hasRealBoxes &&
              inlineAfter.isEmpty &&
              rIdx + 1 < rows.length) {
            final nextText = rows[rIdx + 1].map((e) => e.text).join(' ');
            if (!config.isKnownLabelText(nextText)) {
              results.add(
                _CandidateCell(
                  text: nextText,
                  box: rows[rIdx + 1].first.box,
                  labelMatched: entry.raw,
                  sameRow: false,
                ),
              );
            }
          }
          break; // İlk eşleşen en uzun etiket yeterli
        }
      }
    }
    return results;
  }

  static bool _startsWithKnownLabel(String text, DocumentProfilesConfig config) {
    final colonIdx = text.indexOf(':');
    if (colonIdx > 0 && colonIdx <= 24) {
      final prefix = text.substring(0, colonIdx).trim();
      if (config.isKnownLabelText(prefix)) return true;
    }
    final upper = DocumentProfilesConfig.normalizeLabelToken(text);
    for (final lbl in const [
      'ATA',
      'STATION',
      'DATE',
      'A C REG',
      'A C TYPE',
      'M H',
      'MAN HOURS',
      'W O',
      'REF',
    ]) {
      if (upper == lbl || upper.startsWith('$lbl ')) return true;
    }
    return false;
  }

  // ==================== FIELD EXTRACTORS WITH FORMAT VALIDATION ====================

  static ScannedFieldResult<String>? _extractRegistration({
    required List<List<_IndexedLine>> rows,
    required List<_IndexedLine> flatLines,
    required String joinedText,
    required List<String> labels,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfilesConfig config,
  }) {
    final strictTc = RegExp(r'\b(TC-[A-Z]{3})\b');
    final spacedTc = RegExp(r'\bTC\s+([A-Z]{3})\b(?!\s*[:#])');
    final intlReg = RegExp(
      r'\b((?:[A-Z]{1,2}-[A-Z0-9]{3,5}|N[0-9]{1,5}[A-Z]{0,2}))\b',
    );

    final candidates = _findLabelCandidates(
      rows: rows,
      labels: labels,
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
      maxBelowRows: 1,
    );

    for (final c in candidates) {
      if (config.isKnownLabelText(c.text)) continue;
      final upper = c.text.toUpperCase();
      final mTc = strictTc.firstMatch(upper);
      if (mTc != null) {
        return ScannedFieldResult<String>(
          value: mTc.group(1)!,
          confidence: 0.96,
          sourceBox: c.box,
          sourceText: c.text,
        );
      }
      final mSpaced = spacedTc.firstMatch(c.text);
      if (mSpaced != null) {
        final suffix = mSpaced.group(1)!;
        if (!const {'NOS', 'REF', 'NUM'}.contains(suffix)) {
          return ScannedFieldResult<String>(
            value: 'TC-$suffix',
            confidence: 0.84,
            sourceBox: c.box,
            sourceText: c.text,
            repairNote: 'TC $suffix → TC-$suffix',
            forceReview: true,
          );
        }
      }
      final mIntl = intlReg.firstMatch(upper);
      if (mIntl != null) {
        final val = mIntl.group(1)!;
        if (!val.startsWith('WO-') &&
            !val.startsWith('NRC-') &&
            !val.startsWith('TLB-') &&
            !val.startsWith('ATL-')) {
          return ScannedFieldResult<String>(
            value: val,
            confidence: 0.90,
            sourceBox: c.box,
            sourceText: c.text,
          );
        }
      }
    }

    // Yedek tarama: sadece kesin Türk/uluslararası tescil biçimi
    for (final line in flatLines) {
      final mTc = strictTc.firstMatch(line.text.toUpperCase());
      if (mTc != null) {
        return ScannedFieldResult<String>(
          value: mTc.group(1)!,
          confidence: 0.92,
          sourceBox: line.box,
          sourceText: line.text,
        );
      }
    }
    for (final line in flatLines) {
      final mTcS = spacedTc.firstMatch(line.text);
      if (mTcS != null) {
        final suffix = mTcS.group(1)!;
        if (!const {'NOS', 'REF', 'NUM'}.contains(suffix)) {
          return ScannedFieldResult<String>(
            value: 'TC-$suffix',
            confidence: 0.80,
            sourceBox: line.box,
            sourceText: line.text,
            repairNote: 'TC $suffix → TC-$suffix',
            forceReview: true,
          );
        }
      }
    }
    return null;
  }

  static final List<(RegExp, String, double)> _canonicalAcPatterns = [
    (RegExp(r'\bB-?737[\s\-]*800\b', caseSensitive: false), 'B737-800', 0.95),
    (RegExp(r'\b737[\s\-]*800\b', caseSensitive: false), 'B737-800', 0.92),
    (RegExp(r'\bB-?737[\s\-]*900(?:ER)?\b', caseSensitive: false), 'B737-900', 0.94),
    (RegExp(r'\bB-?737[\s\-]*8MAX\b', caseSensitive: false), 'B737-8MAX', 0.95),
    (RegExp(r'\bB-?737[\s\-]*MAX[\s\-]*8\b', caseSensitive: false), 'B737 MAX 8', 0.95),
    (RegExp(r'\bB-?737[\s\-]*MAX\b', caseSensitive: false), 'B737 MAX', 0.92),
    (RegExp(r'\bB-?737\b', caseSensitive: false), 'B737', 0.88),
    (RegExp(r'\bA-?320[\s\-]*232\b', caseSensitive: false), 'A320-232', 0.95),
    (RegExp(r'\bA-?320[\s\-]*214\b', caseSensitive: false), 'A320-214', 0.95),
    (RegExp(r'\bA-?320[\s\-]*200\b', caseSensitive: false), 'A320-200', 0.95),
    (RegExp(r'\bA-?320[\s\-]*NEO\b', caseSensitive: false), 'A320NEO', 0.95),
    (RegExp(r'\bA-?320\b', caseSensitive: false), 'A320', 0.90),
    (RegExp(r'\bA-?321[\s\-]*NEO\b', caseSensitive: false), 'A321NEO', 0.95),
    (RegExp(r'\bA-?321[\s\-]*231\b', caseSensitive: false), 'A321-231', 0.95),
    (RegExp(r'\bA-?321[\s\-]*200\b', caseSensitive: false), 'A321-200', 0.95),
    (RegExp(r'\bA-?321\b', caseSensitive: false), 'A321', 0.90),
    (RegExp(r'\bA-?319\b', caseSensitive: false), 'A319', 0.90),
    (RegExp(r'\bA-?330[\s\-]*300\b', caseSensitive: false), 'A330-300', 0.95),
    (RegExp(r'\bA-?330[\s\-]*200\b', caseSensitive: false), 'A330-200', 0.95),
    (RegExp(r'\bA-?330\b', caseSensitive: false), 'A330', 0.90),
    (RegExp(r'\bA-?350[\s\-]*900\b', caseSensitive: false), 'A350-900', 0.95),
    (RegExp(r'\bA-?350\b', caseSensitive: false), 'A350', 0.90),
    (RegExp(r'\bB-?777[\s\-]*300ER\b', caseSensitive: false), 'B777-300ER', 0.95),
    (RegExp(r'\bB-?777F\b', caseSensitive: false), 'B777F', 0.94),
    (RegExp(r'\bB-?777\b', caseSensitive: false), 'B777', 0.90),
    (RegExp(r'\bB-?787[\s\-]*9\b', caseSensitive: false), 'B787-9', 0.95),
    (RegExp(r'\bB-?787\b', caseSensitive: false), 'B787', 0.90),
    (RegExp(r'\bATR[\s\-]*72\b', caseSensitive: false), 'ATR72', 0.92),
    (RegExp(r'\bE-?190\b', caseSensitive: false), 'E190', 0.90),
    (RegExp(r'\bE-?195\b', caseSensitive: false), 'E195', 0.90),
  ];

  static ScannedFieldResult<String>? _extractAcType({
    required List<List<_IndexedLine>> rows,
    required List<_IndexedLine> flatLines,
    required String joinedText,
    required List<String> labels,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfilesConfig config,
  }) {
    final candidates = _findLabelCandidates(
      rows: rows,
      labels: labels,
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
      maxBelowRows: 1,
    );

    for (final c in candidates) {
      if (config.isKnownLabelText(c.text)) continue;
      for (final (regex, canonical, _) in _canonicalAcPatterns) {
        if (regex.hasMatch(c.text)) {
          return ScannedFieldResult<String>(
            value: canonical,
            confidence: 0.96,
            sourceBox: c.box,
            sourceText: c.text,
          );
        }
      }
      final mStrict = RegExp(
        r'\b([AB]\d{3}(?:-[0-9A-Z]{2,5}|NEO)?)\b',
        caseSensitive: false,
      ).firstMatch(c.text);
      if (mStrict != null) {
        return ScannedFieldResult<String>(
          value: mStrict.group(1)!.toUpperCase(),
          confidence: 0.88,
          sourceBox: c.box,
          sourceText: c.text,
        );
      }
    }

    for (final line in flatLines) {
      for (final (regex, canonical, conf) in _canonicalAcPatterns) {
        if (regex.hasMatch(line.text)) {
          return ScannedFieldResult<String>(
            value: canonical,
            confidence: conf,
            sourceBox: line.box,
            sourceText: line.text,
          );
        }
      }
    }
    return null;
  }

  static ScannedFieldResult<String>? _extractAta({
    required List<List<_IndexedLine>> rows,
    required List<_IndexedLine> flatLines,
    required String joinedText,
    required List<String> labels,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfilesConfig config,
    required Set<String> validAtaChapters,
  }) {
    final candidates = _findLabelCandidates(
      rows: rows,
      labels: labels,
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
      maxBelowRows: 1,
    );

    for (final c in candidates) {
      if (config.isKnownLabelText(c.text)) continue;
      final m = RegExp(
        r'\b(\d{2})(?:[\-\s](\d{2})(?:[\-\s](\d{2}))?)?\b',
      ).firstMatch(c.text);
      if (m != null) {
        final ch = m.group(1)!;
        // Saatle karışmasını önle (11:48)
        if (c.text.contains(':') && m.group(2) == null) {
          final beforeColon = RegExp(r'\b\d{2}:\d{2}\b').hasMatch(c.text);
          if (beforeColon) continue;
        }
        if (validAtaChapters.contains(ch)) {
          return ScannedFieldResult<String>(
            value: ch,
            confidence: 0.94,
            sourceBox: c.box,
            sourceText: c.text,
          );
        }
      }
    }

    // 6 haneli ATA (ör. AMM 32-41-11; tarih 11-11-26 ile karışmayı önle)
    final sixDigit = RegExp(r'\b(\d{2})-(\d{2})-(\d{2})(?:-\d{3})?\b');
    for (final line in flatLines) {
      for (final m in sixDigit.allMatches(line.text)) {
        final ch = m.group(1)!;
        final p2 = int.tryParse(m.group(2)!) ?? 99;
        final p3 = int.tryParse(m.group(3)!) ?? 99;
        if (p2 >= 1 &&
            p2 <= 12 &&
            p3 >= 20 &&
            p3 <= 35 &&
            !joinedText.toUpperCase().contains('ATA')) {
          continue;
        }
        if (validAtaChapters.contains(ch)) {
          return ScannedFieldResult<String>(
            value: ch,
            confidence: 0.88,
            sourceBox: line.box,
            sourceText: m.group(0),
          );
        }
      }
    }

    // 4 haneli tekil ATA (ör. "32-41")
    final fourDigit = RegExp(r'(?<![\w\-/:])(\d{2})-(\d{2})(?![\w\-/:])');
    for (final line in flatLines) {
      for (final m in fourDigit.allMatches(line.text)) {
        final ch = m.group(1)!;
        if (validAtaChapters.contains(ch)) {
          return ScannedFieldResult<String>(
            value: ch,
            confidence: 0.78,
            sourceBox: line.box,
            sourceText: m.group(0),
          );
        }
      }
    }

    return null;
  }

  static final RegExp _dateLikeRefRegex = RegExp(
    r'^\d{1,2}[./\-]\d{1,2}[./\-]\d{2,4}$',
  );

  static ScannedFieldResult<String>? _extractRecordRef({
    required List<List<_IndexedLine>> rows,
    required List<_IndexedLine> flatLines,
    required String joinedText,
    required List<String> labels,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfilesConfig config,
  }) {
    final prefixedRef = RegExp(
      r'\b((?:WO|W/O|NRC|TLB|ATL|JC|WP)-[A-Z0-9][A-Z0-9\-/_]{2,20})\b',
      caseSensitive: false,
    );
    for (final line in flatLines) {
      for (final m in prefixedRef.allMatches(line.text)) {
        final val = m.group(1)!.toUpperCase();
        if (!RegExp(r'\d').hasMatch(val)) continue;
        if (_dateLikeRefRegex.hasMatch(val)) continue;
        return ScannedFieldResult<String>(
          value: val,
          confidence: 0.92,
          sourceBox: line.box,
          sourceText: m.group(0),
        );
      }
    }

    final candidates = _findLabelCandidates(
      rows: rows,
      labels: labels,
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
      maxBelowRows: 1,
    );
    for (final c in candidates) {
      if (config.isKnownLabelText(c.text)) continue;
      final tokenMatch = RegExp(
        r'\b([A-Z]{0,5}[\-/]?[A-Z0-9\-/_]{3,22})\b',
        caseSensitive: false,
      ).firstMatch(c.text);
      if (tokenMatch != null) {
        final val = tokenMatch.group(1)!.trim();
        if (!RegExp(r'\d').hasMatch(val)) continue;
        if (_dateLikeRefRegex.hasMatch(val)) continue;
        if (config.isKnownLabelText(val)) continue;
        return ScannedFieldResult<String>(
          value: val,
          confidence: 0.90,
          sourceBox: c.box,
          sourceText: c.text,
        );
      }
    }

    return null;
  }

  static ScannedFieldResult<String>? _extractLocation({
    required List<List<_IndexedLine>> rows,
    required List<_IndexedLine> flatLines,
    required String joinedText,
    required List<String> labels,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfilesConfig config,
    required List<String> knownLocations,
    required bool allowUnlabeledFallback,
  }) {
    final candidates = _findLabelCandidates(
      rows: rows,
      labels: labels,
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
      maxBelowRows: 1,
    );

    for (final c in candidates) {
      if (config.isKnownLabelText(c.text)) continue;
      final tokens = c.text.split(RegExp(r'\s+'));
      for (final token in tokens) {
        final validated = OcrRepairHelper.validateOrRepairLocation(
          rawToken: token,
          config: config,
          knownLocations: knownLocations,
          hasStationLabel: true,
          sourceBox: c.box,
        );
        if (validated != null) return validated;
      }
    }

    if (!allowUnlabeledFallback) return null;

    // Etiket bulunamazsa sadece BÜYÜK HARF bilinen istasyon kodlarını ara
    // (küçük harf İngilizce "saw"/"van" ile asla karışmaz).
    for (final line in flatLines) {
      if (config.isKnownLabelText(line.text)) continue;
      for (final code in knownLocations) {
        if (RegExp('\\b$code\\b').hasMatch(line.text)) {
          return ScannedFieldResult<String>(
            value: code,
            confidence: 0.78,
            sourceBox: line.box,
            sourceText: line.text,
            forceReview: true,
          );
        }
      }
      // Açık "|" harf karışması (ör. "|ST")
      final pipeMatch = RegExp(r'(?:^|\s)(\|[A-Z]{2})\b').firstMatch(line.text);
      if (pipeMatch != null) {
        final validated = OcrRepairHelper.validateOrRepairLocation(
          rawToken: pipeMatch.group(1)!,
          config: config,
          knownLocations: knownLocations,
          hasStationLabel: false,
          sourceBox: line.box,
        );
        if (validated != null) return validated;
      }
    }

    return null;
  }

  static ScannedFieldResult<DateTime>? _extractDate({
    required List<List<_IndexedLine>> rows,
    required List<_IndexedLine> flatLines,
    required String joinedText,
    required List<String> labels,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfilesConfig config,
    required bool allowUnlabeledFallback,
  }) {
    bool isIgnoredDateLine(String text) {
      final norm = DocumentProfilesConfig.normalizeLabelToken(text);
      return config.ignoredDatePrefixes.any((p) => norm.contains(p));
    }

    final filteredRows = [
      for (final row in rows)
        if (!isIgnoredDateLine(row.map((e) => e.text).join(' '))) row,
    ];

    final candidates = _findLabelCandidates(
      rows: filteredRows,
      labels: labels,
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
      maxBelowRows: 1,
    );

    for (final c in candidates) {
      if (config.isKnownLabelText(c.text)) continue;
      final parsed = _parseDateFromSegment(c.text);
      if (parsed != null) {
        return ScannedFieldResult<DateTime>(
          value: parsed.date,
          confidence: parsed.repaired ? 0.78 : 0.95,
          sourceBox: c.box,
          sourceText: c.text,
          repairNote: parsed.repaired ? '${c.text} → tarih onarıldı' : null,
          forceReview: parsed.repaired,
        );
      }
    }

    if (!allowUnlabeledFallback) return null;

    for (final line in flatLines) {
      if (isIgnoredDateLine(line.text)) continue;
      final parsed = _parseDateFromSegment(line.text);
      if (parsed != null) {
        return ScannedFieldResult<DateTime>(
          value: parsed.date,
          confidence: parsed.repaired ? 0.75 : 0.85,
          sourceBox: line.box,
          sourceText: line.text,
          forceReview: parsed.repaired,
        );
      }
    }
    return null;
  }

  static ({DateTime date, bool repaired})? _parseDateFromSegment(String text) {
    final now = DateTime.now();

    DateTime? validate(int y, int mo, int d) {
      if (mo < 1 || mo > 12 || d < 1 || d > 31 || y < 2015) return null;
      final dt = DateTime(y, mo, d);
      if (dt.year != y || dt.month != mo || dt.day != d) return null;
      if (dt.isAfter(DateTime(now.year, now.month, now.day + 1))) return null;
      return dt;
    }

    final isoRegex = RegExp(
      r'\b(20\d{2})[-./](0?[1-9]|1[0-2])[-./](0?[1-9]|[12]\d|3[01])\b',
    );
    final mIso = isoRegex.firstMatch(text);
    if (mIso != null) {
      final dt = validate(
        int.parse(mIso.group(1)!),
        int.parse(mIso.group(2)!),
        int.parse(mIso.group(3)!),
      );
      if (dt != null) return (date: dt, repaired: false);
    }

    final numRegex = RegExp(
      r'\b(0?[1-9]|[12][0-9]|3[01])[./\-](0?[1-9]|1[0-2])[./\-](20\d{2}|\d{2})\b',
    );
    final mNum = numRegex.firstMatch(text);
    if (mNum != null) {
      final d = int.parse(mNum.group(1)!);
      final mo = int.parse(mNum.group(2)!);
      var y = int.parse(mNum.group(3)!);
      if (y < 100) y += 2000;
      final dt = validate(y, mo, d);
      if (dt != null) return (date: dt, repaired: false);
    }

    final avRegex = RegExp(
      r'\b(0?[1-9]|[12][0-9]|3[01])[\s\-]?(JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC|OCA|SUB|ŞUB|NIS|NİS|HAZ|TEM|AGU|AĞU|EYL|EKI|EKİ|KAS|ARA)[\s\-]?(20\d{2}|\d{2})\b',
      caseSensitive: false,
    );
    final mAv = avRegex.firstMatch(text);
    if (mAv != null) {
      final d = int.parse(mAv.group(1)!);
      final monKey = mAv.group(2)!.toUpperCase();
      final mo = TaskCardExtractor.monthMap[monKey];
      var y = int.parse(mAv.group(3)!);
      if (y < 100) y += 2000;
      if (mo != null) {
        final dt = validate(y, mo, d);
        if (dt != null) return (date: dt, repaired: false);
      }
    }

    // Sayısal karışmalar (ör. "1O.11.2026")
    final repairedSeg = OcrRepairHelper.repairDigits(
      text.replaceAll(RegExp(r'[^0-9OIlS./\- ]'), ''),
    );
    if (repairedSeg != text) {
      final mRep = numRegex.firstMatch(repairedSeg);
      if (mRep != null) {
        final d = int.parse(mRep.group(1)!);
        final mo = int.parse(mRep.group(2)!);
        var y = int.parse(mRep.group(3)!);
        if (y < 100) y += 2000;
        final dt = validate(y, mo, d);
        if (dt != null) return (date: dt, repaired: true);
      }
    }

    return null;
  }

  static ScannedFieldResult<double>? _extractDuration({
    required List<List<_IndexedLine>> rows,
    required List<_IndexedLine> flatLines,
    required String joinedText,
    required List<String> labels,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfilesConfig config,
  }) {
    final candidates = _findLabelCandidates(
      rows: rows,
      labels: labels,
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
      maxBelowRows: 1,
    );

    for (final c in candidates) {
      if (config.isKnownLabelText(c.text)) continue;
      // Saat formatını (11:48 / 11;48) süre sanma.
      if (RegExp(r'\b\d{1,2}[:;]\d{2}\b').hasMatch(c.text)) continue;

      final rawMatch = RegExp(
        r'\b([0-9OIlS]{1,2}(?:[.,][0-9OIlS]{1,2})?)\s*(?:H|HRS?|SAAT)?\b',
        caseSensitive: false,
      ).firstMatch(c.text);
      if (rawMatch != null) {
        final rawNum = rawMatch.group(1)!;
        final fixedNum = OcrRepairHelper.repairDigits(rawNum);
        final val = double.tryParse(fixedNum);
        if (val != null && val > 0 && val <= 99.5) {
          final wasRepaired =
              fixedNum.replaceAll('.', ',') != rawNum.replaceAll('.', ',');
          return ScannedFieldResult<double>(
            value: val,
            confidence: wasRepaired ? 0.78 : 0.90,
            sourceBox: c.box,
            sourceText: c.text,
            repairNote: wasRepaired ? '$rawNum → $val' : null,
            forceReview: wasRepaired,
          );
        }
      }
    }
    return null;
  }

  static ScannedFieldResult<String>? _extractDescription({
    required List<List<_IndexedLine>> rows,
    required List<String> labels,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfilesConfig config,
  }) {
    final candidates = _findLabelCandidates(
      rows: rows,
      labels: labels,
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
      maxBelowRows: 3,
    );

    for (final c in candidates) {
      final cleaned = _stripDescriptionLabelPrefix(c.text, config);
      if (cleaned.length < 6) continue;
      if (config.isKnownLabelText(cleaned)) continue;
      if (_looksLikeComponentOrMetaLine(cleaned)) continue;
      final repaired = OcrRepairHelper.repairClockTimes(cleaned);
      return ScannedFieldResult<String>(
        value: repaired,
        confidence: c.sameRow ? 0.88 : 0.85,
        sourceBox: c.box,
        sourceText: c.text,
        repairNote: repaired != cleaned ? 'Saat noktalama onarıldı' : null,
        forceReview: repaired != cleaned,
      );
    }
    return null;
  }

  static String _stripDescriptionLabelPrefix(
    String raw,
    DocumentProfilesConfig config,
  ) {
    var s = raw.trim().replaceAll(RegExp(r'^[/:\-_.,|]+'), '').trim();
    // Başlangıçtaki "/ İŞ TANIMI" veya "TASK DESCRIPTION:" gibi ön ekleri ayıkla.
    final prefixRegex = RegExp(
      r'^(?:TASK\s*DESCRIPTION|WORK\s*DESCRIPTION|JOB\s*DESCRIPTION|DESCRIPTION|TASK\s*TITLE|WORK\s*PERFORMED|SUBJECT|DEFECT\s*DESCRIPTION|ACTION\s*TAKEN|CORRECTIVE\s*ACTION|RECTIFICATION|İŞ\s*TANIMI|IS\s*TANIMI|YAPILAN\s*İŞ|YAPILAN\s*IS)\s*[:=\-/]*\s*',
      caseSensitive: false,
    );
    for (var i = 0; i < 2; i++) {
      s = s.replaceFirst(prefixRegex, '').trim();
      s = s.replaceFirst(RegExp(r'^[/:\-_.,|]+'), '').trim();
    }
    if (config.isKnownLabelText(s)) return '';
    return s;
  }

  static bool _looksLikeComponentOrMetaLine(String line) {
    final upper = line.toUpperCase().trim();
    return upper.startsWith('DATE:') ||
        upper.startsWith('A/C REG') ||
        upper.startsWith('REGISTRATION') ||
        upper.startsWith('STATION:') ||
        upper.startsWith('LOCATION:') ||
        upper.startsWith('SIGN') ||
        upper.startsWith('STAMP') ||
        RegExp(r'^P/N\s*(?:ON|OFF)?\s*:?.*S/N\s*(?:ON|OFF)?\s*:?$')
            .hasMatch(upper) ||
        RegExp(r'^(?:P/N|S/N)\s*(?:ON|OFF)?\s*[:=]?$').hasMatch(upper);
  }

  static ScannedFieldResult<String>? _extractApproverStamp({
    required List<List<_IndexedLine>> rows,
    required List<_IndexedLine> flatLines,
    required List<String> labels,
    required bool hasRealBoxes,
    required double pageWidth,
    required DocumentProfilesConfig config,
    required List<String> knownSupervisors,
    bool preferAnyStampToken = false,
  }) {
    final stampTokenRegex = RegExp(
      r'\b([A-Z]{2,5}[\s\-]?\d{3,6})\b',
    );
    const excludedPrefixes = {
      'ATA', 'B73', 'B77', 'B78', 'A31', 'A32', 'A33', 'A35', 'ATR',
      'WO', 'W/O', 'NRC', 'TLB', 'ATL', 'AMM', 'IPC', 'MEL', 'REV',
      'PAGE', 'ITEM', 'UTC', 'GMT', 'FLT',
    };

    ScannedFieldResult<String>? tryMatchStamp(String text, ui.Rect box) {
      if (config.isKnownLabelText(text)) return null;

      // 1. Kullanıcının kayıtlı onaylayıcı listesinde tam ad veya mühür kodu geçiyorsa
      final upper = text.toUpperCase();
      for (final sup in knownSupervisors) {
        final supUp = sup.trim().toUpperCase();
        if (supUp.length >= 4 && upper.contains(supUp)) {
          return ScannedFieldResult<String>(
            value: sup.trim(),
            confidence: 0.84,
            sourceBox: box,
            sourceText: text,
            forceReview: true,
            isHandwrittenSuspect: true,
          );
        }
      }

      // 2. Standart mühür kodu (ör. "DMO 4239", "TRS-112")
      for (final m in stampTokenRegex.allMatches(upper)) {
        final candidate = m.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim();
        final prefix = candidate.split(RegExp(r'[\s\-\d]')).first;
        if (excludedPrefixes.any((p) => candidate.startsWith(p))) continue;
        if (prefix.length < 2) continue;
        // ATL sayfa numarasını mühür sanma (007788)
        if (RegExp(r'^(?:NE|NO)\s+\d+$').hasMatch(candidate)) continue;
        return ScannedFieldResult<String>(
          value: candidate,
          confidence: 0.78,
          sourceBox: box,
          sourceText: text,
          forceReview: true,
          isHandwrittenSuspect: true,
        );
      }

      // 3. Mühür okuma gürültüsü ("MO h239") yalnızca etiket altındayken ve
      //    kayıtlı onaylayıcılarda eşleşen numara varsa uyarılı öneri ver.
      final noisyMatch = RegExp(r'\b([A-Z]{2,4})\s+([A-Za-z0-9]{4,5})\b')
          .firstMatch(text);
      if (noisyMatch != null) {
        final rawCand = '${noisyMatch.group(1)} ${noisyMatch.group(2)}';
        final digitsOnly =
            OcrRepairHelper.repairDigits(noisyMatch.group(2)!.replaceAll('h', '4'));
        for (final sup in knownSupervisors) {
          if (digitsOnly.length >= 3 && sup.contains(digitsOnly)) {
            return ScannedFieldResult<String>(
              value: sup,
              confidence: 0.72,
              sourceBox: box,
              sourceText: text,
              repairNote: '$rawCand → $sup (kontrol et)',
              forceReview: true,
              isHandwrittenSuspect: true,
            );
          }
        }
      }

      return null;
    }

    final candidates = _findLabelCandidates(
      rows: rows,
      labels: labels,
      hasRealBoxes: hasRealBoxes,
      pageWidth: pageWidth,
      config: config,
      maxBelowRows: 2,
    );
    for (final c in candidates) {
      final matched = tryMatchStamp(c.text, c.box);
      if (matched != null) return matched;
    }

    if (preferAnyStampToken) {
      for (final line in flatLines) {
        final matched = tryMatchStamp(line.text, line.box);
        if (matched != null) return matched;
      }
    }

    return null;
  }

  static ui.Rect _unionRect(Iterable<ui.Rect> rects) {
    final iter = rects.iterator;
    if (!iter.moveNext()) return ui.Rect.zero;
    var left = iter.current.left;
    var top = iter.current.top;
    var right = iter.current.right;
    var bottom = iter.current.bottom;
    while (iter.moveNext()) {
      left = math.min(left, iter.current.left);
      top = math.min(top, iter.current.top);
      right = math.max(right, iter.current.right);
      bottom = math.max(bottom, iter.current.bottom);
    }
    return ui.Rect.fromLTRB(left, top, right, bottom);
  }

  static String _foldTurkish1to1(String s) {
    return s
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
        .replaceAll('ç', 'c');
  }
}

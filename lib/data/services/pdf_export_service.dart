import 'dart:io';
import 'dart:isolate';
import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../../core/utils/date_formatter.dart';
import '../../domain/models/catalog_models.dart';
import '../../domain/models/followup_models.dart';
import '../../domain/models/logbook_models.dart';
import 'excel_export_service.dart';

class PdfExportInput {
  final String catalogCode; // 'B1' or 'B1.1'
  final ProfileModel profile;
  final List<ChapterModel> chapters;
  final List<TaskModel> tasks;
  final List<EntryModel> activeEntries;
  final List<ExtraTaskModel> extraTasks;
  final Map<String, String> supervisorNamesById;
  final bool includeExtraTasks;
  final DateTime exportDate;

  PdfExportInput({
    required this.catalogCode,
    required this.profile,
    required this.chapters,
    required this.tasks,
    required this.activeEntries,
    required this.extraTasks,
    required this.supervisorNamesById,
    this.includeExtraTasks = true,
    DateTime? exportDate,
  }) : exportDate = exportDate ?? DateTime.now();
}

class PdfExportResult {
  final Uint8List bytes;
  final String fileName;
  final int exportedTasksCount;
  final int exportedExtraTasksCount;
  final int totalPages;

  const PdfExportResult({
    required this.bytes,
    required this.fileName,
    required this.exportedTasksCount,
    required this.exportedExtraTasksCount,
    required this.totalPages,
  });
}

class PdfExportService {
  static const double pageWidth = 841.92;
  static const double pageHeight = 595.32;
  static const double rowHeight = 21.24;

  // Exact column horizontal boundaries from original PDF vector layout
  static const double colJLeft = 392.57; // Tarih
  static const double colJWidth = 45.24;

  static const double colKLeft = 437.81; // Yer
  static const double colKWidth = 47.06;

  static const double colLLeft = 484.87; // Uçak Tipi
  static const double colLWidth = 35.88;

  static const double colMLeft = 520.75; // Kuyruk/Seri No
  static const double colMWidth = 28.80;

  static const double colNLeft = 549.55; // Bakımın Tipi
  static const double colNWidth = 35.88;

  static const double colOLeft = 585.43; // Zaman (Saat)
  static const double colOWidth = 37.68;

  static const double colPLeft = 623.11; // Kayıt Referansı
  static const double colPWidth = 74.79;

  static const double colQLeft = 697.90; // Onaylayıcı
  static const double colQWidth = 74.40;

  static String buildFileName({
    required String catalogCode,
    required String fullName,
    required DateTime date,
  }) {
    final cleanName = ExcelExportService.sanitizeNameForFile(fullName);
    final stamp = DateFormatter.toFileStamp(date);
    final cat = catalogCode.toUpperCase().startsWith('B1')
        ? 'B1.1'
        : catalogCode.toUpperCase();
    return 'STAMP_${cat}_Logbook_${cleanName}_$stamp.pdf';
  }

  Future<PdfExportResult> generatePdf(
    PdfExportInput input, {
    Uint8List? templateBytes,
    Uint8List? fontBytes,
  }) async {
    final Uint8List resolvedTemplateBytes;
    if (templateBytes != null && templateBytes.isNotEmpty) {
      resolvedTemplateBytes = templateBytes;
    } else {
      final file = File(
        'assets/templates/B1.1_Temel_Bakim_Deneyimi_Kayit_Defteri_sablon.pdf',
      );
      if (await file.exists()) {
        resolvedTemplateBytes = await file.readAsBytes();
      } else {
        final byteData = await rootBundle.load(
          'assets/templates/B1.1_Temel_Bakim_Deneyimi_Kayit_Defteri_sablon.pdf',
        );
        resolvedTemplateBytes = byteData.buffer.asUint8List();
      }
    }

    final Uint8List resolvedFontBytes;
    if (fontBytes != null && fontBytes.isNotEmpty) {
      resolvedFontBytes = fontBytes;
    } else {
      final file = File('assets/fonts/Roboto-Regular.ttf');
      if (await file.exists()) {
        resolvedFontBytes = await file.readAsBytes();
      } else {
        final byteData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
        resolvedFontBytes = byteData.buffer.asUint8List();
      }
    }

    return Isolate.run(
      () => _generatePdfSync(
        input: input,
        resolvedTemplateBytes: resolvedTemplateBytes,
        resolvedFontBytes: resolvedFontBytes,
      ),
    );
  }

  static PdfExportResult _generatePdfSync({
    required PdfExportInput input,
    required Uint8List resolvedTemplateBytes,
    required Uint8List resolvedFontBytes,
  }) {
    final doc = PdfDocument(inputBytes: resolvedTemplateBytes);

    // Prepare fonts
    final font7 = PdfTrueTypeFont(resolvedFontBytes, 7);
    final font6 = PdfTrueTypeFont(resolvedFontBytes, 6);
    final font5 = PdfTrueTypeFont(resolvedFontBytes, 5);
    final font45 = PdfTrueTypeFont(resolvedFontBytes, 4.5);
    final font75 = PdfTrueTypeFont(resolvedFontBytes, 7.5);
    final font9Bold = PdfTrueTypeFont(
      resolvedFontBytes,
      9,
      style: PdfFontStyle.bold,
    );
    final font7Bold = PdfTrueTypeFont(
      resolvedFontBytes,
      7,
      style: PdfFontStyle.bold,
    );

    final blackBrush = PdfSolidBrush(PdfColor(0, 0, 0));
    final whiteBrush = PdfSolidBrush(PdfColor(255, 255, 255));
    final borderPen = PdfPen(PdfColor(180, 180, 180), width: 0.5);

    // Map tasks by id
    final taskMap = <String, TaskModel>{};
    for (final t in input.tasks) {
      taskMap[t.id] = t;
    }

    var exportedTasksCount = 0;

    // Fill active entries on original 27 pages
    for (final entry in input.activeEntries) {
      if (!entry.aktifMi) continue;
      final task = taskMap[entry.taskId];
      if (task == null || task.pdfPage == null || task.pdfYCenter == null) {
        continue;
      }

      final pageIdx = task.pdfPage! - 1;
      if (pageIdx < 0 || pageIdx >= doc.pages.count) continue;

      final page = doc.pages[pageIdx];
      final top = task.pdfYCenter! - (rowHeight / 2);

      // J: Date (GG/AA/YY)
      final dateStr = DateFormatter.toExcelDisplay(entry.tarih);
      _drawCenteredText(
        page.graphics,
        dateStr,
        font7,
        blackBrush,
        Rect.fromLTWH(colJLeft, top, colJWidth, rowHeight),
      );

      // K: Location (Uppercase)
      _drawCenteredText(
        page.graphics,
        entry.location.toUpperCase(),
        font7,
        blackBrush,
        Rect.fromLTWH(colKLeft, top, colKWidth, rowHeight),
      );

      // L: A/C Type
      _drawCenteredText(
        page.graphics,
        entry.acType,
        font7,
        blackBrush,
        Rect.fromLTWH(colLLeft, top, colLWidth, rowHeight),
      );

      // M: Registration (Uppercase)
      _drawCenteredText(
        page.graphics,
        entry.registration.toUpperCase(),
        font7,
        blackBrush,
        Rect.fromLTWH(colMLeft, top, colMWidth, rowHeight),
      );

      // N: Maintenance Type
      final maintType = entry.bakimTipi;
      _drawCenteredText(
        page.graphics,
        maintType,
        font7,
        blackBrush,
        Rect.fromLTWH(colNLeft, top, colNWidth, rowHeight),
      );

      // O: Man-Hours (comma decimal)
      final hoursStr = entry.sureSaat != null
          ? entry.sureSaat!.toString().replaceAll('.', ',')
          : '';
      _drawCenteredText(
        page.graphics,
        hoursStr,
        font7,
        blackBrush,
        Rect.fromLTWH(colOLeft, top, colOWidth, rowHeight),
      );

      // P: Record Reference (left-aligned, font scaling 7pt -> 4.5pt, word wrap)
      final refStr = entry.kayitRef;
      _drawRefText(
        page.graphics,
        refStr,
        font7,
        font6,
        font5,
        font45,
        blackBrush,
        Rect.fromLTWH(colPLeft + 2, top + 1, colPWidth - 4, rowHeight - 2),
      );

      // Q: Supervisor (top-aligned, 6pt font - preserves space below for stamp/signature)
      final supName = entry.supervisorName ??
          input.supervisorNamesById[entry.supervisorId] ??
          '';
      page.graphics.drawString(
        supName,
        font6,
        brush: blackBrush,
        bounds: Rect.fromLTWH(
          colQLeft + 2,
          top + 1.5,
          colQWidth - 4,
          rowHeight - 3,
        ),
        format: PdfStringFormat(
          alignment: PdfTextAlignment.left,
          lineAlignment: PdfVerticalAlignment.top,
          wordWrap: PdfWordWrapType.word,
        ),
      );

      exportedTasksCount++;
    }

    // Extra Tasks ("Ek İşler") pages
    var exportedExtraCount = 0;
    final includeExtra = input.includeExtraTasks && input.extraTasks.isNotEmpty;
    if (includeExtra) {
      doc.pageSettings.setMargins(0);
      doc.pageSettings.size = PdfPageSize.a4;
      doc.pageSettings.orientation = PdfPageOrientation.landscape;

      final extraTasks = input.extraTasks;
      const rowsPerPage = 18;
      final numExtraPages = (extraTasks.length / rowsPerPage).ceil();

      for (var pageNum = 0; pageNum < numExtraPages; pageNum++) {
        final startIdx = pageNum * rowsPerPage;
        final endIdx = (startIdx + rowsPerPage > extraTasks.length)
            ? extraTasks.length
            : startIdx + rowsPerPage;
        final pageTasks = extraTasks.sublist(startIdx, endIdx);

        final extraPage = doc.pages.add();

        _drawExtraTasksPage(
          page: extraPage,
          pageTasks: pageTasks,
          startTaskNo: startIdx + 1,
          font9Bold: font9Bold,
          font7Bold: font7Bold,
          font7: font7,
          font6: font6,
          font5: font5,
          font45: font45,
          blackBrush: blackBrush,
          borderPen: borderPen,
          supervisorNamesById: input.supervisorNamesById,
        );

        exportedExtraCount += pageTasks.length;
      }
    }

    final totalPages = doc.pages.count;

    // Page numbering update
    if (includeExtra) {
      for (var i = 0; i < totalPages; i++) {
        final page = doc.pages[i];
        if (i < 27) {
          // Cover the pre-printed "Sayfa X / 27" with a white rectangle
          page.graphics.drawRectangle(
            brush: whiteBrush,
            bounds: const Rect.fromLTWH(380, 560, 100, 20),
          );
        }
        // Draw updated footer: "Sayfa (i+1) / totalPages"
        page.graphics.drawString(
          'Sayfa ${i + 1} / $totalPages',
          font75,
          brush: blackBrush,
          bounds: const Rect.fromLTWH(380, 568, 100, 14),
          format: PdfStringFormat(
            alignment: PdfTextAlignment.center,
            lineAlignment: PdfVerticalAlignment.middle,
          ),
        );
      }
    }

    final outBytes = Uint8List.fromList(doc.saveSync());
    doc.dispose();

    final fileName = buildFileName(
      catalogCode: input.catalogCode,
      fullName: input.profile.adSoyad,
      date: input.exportDate,
    );

    return PdfExportResult(
      bytes: outBytes,
      fileName: fileName,
      exportedTasksCount: exportedTasksCount,
      exportedExtraTasksCount: exportedExtraCount,
      totalPages: totalPages,
    );
  }

  Future<File> saveToFile(PdfExportResult result, Directory directory) async {
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }
    final file =
        File('${directory.path}${Platform.pathSeparator}${result.fileName}');
    await file.writeAsBytes(result.bytes, flush: true);
    return file;
  }

  static void _drawCenteredText(
    PdfGraphics graphics,
    String text,
    PdfFont font,
    PdfBrush brush,
    Rect bounds,
  ) {
    if (text.isEmpty) return;
    graphics.drawString(
      text,
      font,
      brush: brush,
      bounds: bounds,
      format: PdfStringFormat(
        alignment: PdfTextAlignment.center,
        lineAlignment: PdfVerticalAlignment.middle,
      ),
    );
  }

  static void _drawRefText(
    PdfGraphics graphics,
    String text,
    PdfFont font7,
    PdfFont font6,
    PdfFont font5,
    PdfFont font45,
    PdfBrush brush,
    Rect bounds,
  ) {
    if (text.isEmpty) return;

    // Pick font based on measurement to fit neatly
    PdfFont chosenFont = font7;
    final w7 = font7.measureString(text).width;
    if (w7 > bounds.width) {
      final w6 = font6.measureString(text).width;
      if (w6 <= bounds.width) {
        chosenFont = font6;
      } else {
        final w5 = font5.measureString(text).width;
        if (w5 <= bounds.width) {
          chosenFont = font5;
        } else {
          chosenFont = font45;
        }
      }
    }

    graphics.drawString(
      text,
      chosenFont,
      brush: brush,
      bounds: bounds,
      format: PdfStringFormat(
        alignment: PdfTextAlignment.left,
        lineAlignment: PdfVerticalAlignment.middle,
        wordWrap: PdfWordWrapType.word,
      ),
    );
  }

  static void _drawExtraTasksPage({
    required PdfPage page,
    required List<ExtraTaskModel> pageTasks,
    required int startTaskNo,
    required PdfFont font9Bold,
    required PdfFont font7Bold,
    required PdfFont font7,
    required PdfFont font6,
    required PdfFont font5,
    required PdfFont font45,
    required PdfBrush blackBrush,
    required PdfPen borderPen,
    required Map<String, String> supervisorNamesById,
  }) {
    final g = page.graphics;

    // Header dimensions matching original table bounds
    const leftMargin = 50.76;
    const rightMargin = 772.30;
    const tableWidth = rightMargin - leftMargin;

    // Title
    g.drawString(
      'Tablo 1: B1.1 Temel Bakım Deneyimi Kayıt Defteri - Ek İşler',
      font9Bold,
      brush: blackBrush,
      bounds: const Rect.fromLTWH(leftMargin, 46, tableWidth, 18),
      format: PdfStringFormat(alignment: PdfTextAlignment.left),
    );

    // Columns coordinates
    // A: No [50.76 - 69.36] (18.6)
    // B: Ch [69.36 - 95.18] (25.82)
    // C: Desc [95.18 - 300.41] (205.23)
    // D..I: Types (each 15.36) [300.41, 315.77, 331.13, 346.49, 361.85, 377.21, 392.57]
    // J..Q: [392.57 - 772.30]
    final colX = [
      50.76, // A left
      69.36, // B left
      95.18, // C left
      300.41, // D
      315.77, // E
      331.13, // F
      346.49, // G
      361.85, // H
      377.21, // I
      colJLeft, // J
      colKLeft, // K
      colLLeft, // L
      colMLeft, // M
      colNLeft, // N
      colOLeft, // O
      colPLeft, // P
      colQLeft, // Q
      rightMargin, // Right border
    ];

    const headerTop = 72.0;
    const headerHeight = 70.0;
    final headerRect = Rect.fromLTWH(leftMargin, headerTop, tableWidth, headerHeight);

    // Fill header background
    final headerBrush = PdfSolidBrush(PdfColor(217, 217, 217));
    g.drawRectangle(brush: headerBrush, pen: borderPen, bounds: headerRect);

    // Draw header divider lines
    for (var i = 1; i < colX.length - 1; i++) {
      g.drawLine(borderPen, Offset(colX[i], headerTop), Offset(colX[i], headerTop + headerHeight));
    }

    // Header labels
    _drawCenteredText(g, 'İşlem\nSayısı', font7Bold, blackBrush, Rect.fromLTWH(colX[0], headerTop, colX[1] - colX[0], headerHeight));
    _drawCenteredText(g, 'Chapter\nNo', font7Bold, blackBrush, Rect.fromLTWH(colX[1], headerTop, colX[2] - colX[1], headerHeight));
    _drawCenteredText(g, 'Yapılan Temel Bakım İşlemi', font7Bold, blackBrush, Rect.fromLTWH(colX[2], headerTop, colX[3] - colX[2], headerHeight));
    _drawCenteredText(g, 'Söküm\nTakım', font6, blackBrush, Rect.fromLTWH(colX[3], headerTop, colX[4] - colX[3], headerHeight));
    _drawCenteredText(g, 'Kontrol', font6, blackBrush, Rect.fromLTWH(colX[4], headerTop, colX[5] - colX[4], headerHeight));
    _drawCenteredText(g, 'Test\nAyar', font6, blackBrush, Rect.fromLTWH(colX[5], headerTop, colX[6] - colX[5], headerHeight));
    _drawCenteredText(g, 'Yer\nİşl.', font6, blackBrush, Rect.fromLTWH(colX[6], headerTop, colX[7] - colX[6], headerHeight));
    _drawCenteredText(g, 'Arıza\nGid.', font6, blackBrush, Rect.fromLTWH(colX[7], headerTop, colX[8] - colX[7], headerHeight));
    _drawCenteredText(g, 'Tamir\nMEL', font6, blackBrush, Rect.fromLTWH(colX[8], headerTop, colX[9] - colX[8], headerHeight));
    _drawCenteredText(g, 'Tarih\n(GG/AA/YY)', font7Bold, blackBrush, Rect.fromLTWH(colX[9], headerTop, colX[10] - colX[9], headerHeight));
    _drawCenteredText(g, 'Yer', font7Bold, blackBrush, Rect.fromLTWH(colX[10], headerTop, colX[11] - colX[10], headerHeight));
    _drawCenteredText(g, 'Hava Aracı\nTipi', font7Bold, blackBrush, Rect.fromLTWH(colX[11], headerTop, colX[12] - colX[11], headerHeight));
    _drawCenteredText(g, 'Tescil\nNo', font7Bold, blackBrush, Rect.fromLTWH(colX[12], headerTop, colX[13] - colX[12], headerHeight));
    _drawCenteredText(g, 'Bakımın\nTipi', font7Bold, blackBrush, Rect.fromLTWH(colX[13], headerTop, colX[14] - colX[13], headerHeight));
    _drawCenteredText(g, 'Zaman\n(Saat)', font7Bold, blackBrush, Rect.fromLTWH(colX[14], headerTop, colX[15] - colX[14], headerHeight));
    _drawCenteredText(g, 'Kayıt Referansı', font7Bold, blackBrush, Rect.fromLTWH(colX[15], headerTop, colX[16] - colX[15], headerHeight));
    _drawCenteredText(g, 'Onaylayıcı\nPersonel', font7Bold, blackBrush, Rect.fromLTWH(colX[16], headerTop, colX[17] - colX[16], headerHeight));

    // Data rows
    var currentTop = headerTop + headerHeight;
    const totalRowsOnPage = 18;

    for (var r = 0; r < totalRowsOnPage; r++) {
      final rowRect = Rect.fromLTWH(leftMargin, currentTop, tableWidth, rowHeight);
      g.drawRectangle(pen: borderPen, bounds: rowRect);

      for (var i = 1; i < colX.length - 1; i++) {
        g.drawLine(borderPen, Offset(colX[i], currentTop), Offset(colX[i], currentTop + rowHeight));
      }

      if (r < pageTasks.length) {
        final task = pageTasks[r];
        final taskNumber = startTaskNo + r;

        // A: No
        _drawCenteredText(g, '$taskNumber', font7, blackBrush, Rect.fromLTWH(colX[0], currentTop, colX[1] - colX[0], rowHeight));

        // B: Chapter
        _drawCenteredText(g, task.chapterNo, font7, blackBrush, Rect.fromLTWH(colX[1], currentTop, colX[2] - colX[1], rowHeight));

        // C: Description
        g.drawString(
          task.aciklama,
          font7,
          brush: blackBrush,
          bounds: Rect.fromLTWH(colX[2] + 3, currentTop + 1, (colX[3] - colX[2]) - 6, rowHeight - 2),
          format: PdfStringFormat(alignment: PdfTextAlignment.left, lineAlignment: PdfVerticalAlignment.middle, wordWrap: PdfWordWrapType.word),
        );

        // D..I: Task Type mark 'x'
        if (task.isTipi != TaskType.none) {
          final type = task.isTipi;
          int? markCol;
          switch (type) {
            case TaskType.removeInstall:
              markCol = 3;
              break;
            case TaskType.inspect:
              markCol = 4;
              break;
            case TaskType.testAdjust:
              markCol = 5;
              break;
            case TaskType.ground:
              markCol = 6;
              break;
            case TaskType.troubleshoot:
              markCol = 7;
              break;
            case TaskType.repairMel:
              markCol = 8;
              break;
            default:
              break;
          }
          if (markCol != null) {
            _drawCenteredText(g, 'x', font7Bold, blackBrush, Rect.fromLTWH(colX[markCol], currentTop, colX[markCol + 1] - colX[markCol], rowHeight));
          }
        }

        // J: Date
        _drawCenteredText(g, DateFormatter.toExcelDisplay(task.tarih), font7, blackBrush, Rect.fromLTWH(colX[9], currentTop, colX[10] - colX[9], rowHeight));

        // K: Location
        _drawCenteredText(g, task.location.toUpperCase(), font7, blackBrush, Rect.fromLTWH(colX[10], currentTop, colX[11] - colX[10], rowHeight));

        // L: A/C Type
        _drawCenteredText(g, task.acType, font7, blackBrush, Rect.fromLTWH(colX[11], currentTop, colX[12] - colX[11], rowHeight));

        // M: Reg
        _drawCenteredText(g, task.registration.toUpperCase(), font7, blackBrush, Rect.fromLTWH(colX[12], currentTop, colX[13] - colX[12], rowHeight));

        // N: Maintenance Type
        _drawCenteredText(g, task.bakimTipi, font7, blackBrush, Rect.fromLTWH(colX[13], currentTop, colX[14] - colX[13], rowHeight));

        // O: Man-Hours
        final hStr = task.sureSaat != null ? task.sureSaat!.toString().replaceAll('.', ',') : '';
        _drawCenteredText(g, hStr, font7, blackBrush, Rect.fromLTWH(colX[14], currentTop, colX[15] - colX[14], rowHeight));

        // P: Record Reference
        _drawRefText(g, task.kayitRef, font7, font6, font5, font45, blackBrush, Rect.fromLTWH(colX[15] + 2, currentTop + 1, colX[16] - colX[15] - 4, rowHeight - 2));

        // Q: Supervisor (top-aligned, 6pt font)
        final sup = task.supervisorName ?? supervisorNamesById[task.supervisorId] ?? '';
        g.drawString(
          sup,
          font6,
          brush: blackBrush,
          bounds: Rect.fromLTWH(colX[16] + 2, currentTop + 1.5, colX[17] - colX[16] - 4, rowHeight - 3),
          format: PdfStringFormat(alignment: PdfTextAlignment.left, lineAlignment: PdfVerticalAlignment.top, wordWrap: PdfWordWrapType.word),
        );
      }

      currentTop += rowHeight;
    }
  }

  // ===========================================================================
  // FOLLOW-UP (ARIZA DEFTERİ) METİN VE PDF DIŞA AKTARMA (FAZ 6)
  // ===========================================================================

  /// "Tescilleri gizle" seçiliyken tescil alanını ve metin içindeki TC-XXX benzeri
  /// kuyruk tescillerini temizler.
  static String redactRegistrations(
    String input, {
    required bool hideRegistrations,
    String? explicitReg,
  }) {
    if (!hideRegistrations || input.isEmpty) return input;
    var out = input;
    if (explicitReg != null && explicitReg.trim().isNotEmpty) {
      out = out.replaceAll(
        RegExp(RegExp.escape(explicitReg.trim()), caseSensitive: false),
        '[---]',
      );
    }
    out = out.replaceAll(
      RegExp(
        r'\b(?:TC|N|G|D|F|PH|OO|OE|HB|EC|I|EI|YL|SP|OK|HA|YR|LZ|SX|9H|A6|A7|HZ)-[A-Z0-9]{2,5}\b',
        caseSensitive: false,
      ),
      '[---]',
    );
    return out;
  }

  static String formatFollowUpNoteText(
    FollowUpNoteModel note, {
    bool hideRegistrations = false,
    bool isTr = true,
  }) {
    String clean(String s) => redactRegistrations(
          s,
          hideRegistrations: hideRegistrations,
          explicitReg: note.registration,
        );

    final sb = StringBuffer();
    sb.writeln('=== STAMP FOLLOW-UP ===');
    sb.writeln(clean(note.title));
    sb.writeln(
      '${isTr ? "Tür" : "Type"}: ${note.noteType.label(isTr: isTr)}'
      '${note.noteType == FollowUpNoteType.fault ? " · ${isTr ? "Durum" : "Status"}: ${note.status.label(isTr: isTr)}" : ""}',
    );
    sb.writeln('${isTr ? "Tarih" : "Date"}: ${DateFormatter.toUiDate(note.date)}');
    if (note.ataChapter.isNotEmpty) {
      sb.writeln('ATA: ${note.ataChapter}');
    }
    if (note.acType.isNotEmpty) {
      sb.writeln('${isTr ? "Uçak Tipi" : "Aircraft Type"}: ${note.acType}');
    }
    if (!hideRegistrations && note.registration.isNotEmpty) {
      sb.writeln('${isTr ? "Tescil" : "Registration"}: ${note.registration}');
    }
    if (note.station.isNotEmpty) {
      sb.writeln('${isTr ? "İstasyon" : "Station"}: ${note.station}');
    }
    if (note.faultMessages.isNotEmpty) {
      sb.writeln(
        '${isTr ? "Arıza Mesajı/Kodu" : "Fault Message/Code"}: ${clean(note.faultMessages.join(", "))}',
      );
    }
    if (note.symptom.trim().isNotEmpty) {
      sb.writeln('\n[${isTr ? "Belirti" : "Symptom"}]\n${clean(note.symptom)}');
    }
    if (note.cause.trim().isNotEmpty) {
      sb.writeln('\n[${isTr ? "Neden" : "Cause"}]\n${clean(note.cause)}');
    }
    if (note.solution.trim().isNotEmpty) {
      sb.writeln(
        '\n[${isTr ? "Çözüm / Yapılan İş" : "Solution / Action"}]\n${clean(note.solution)}',
      );
    }
    if (note.references.isNotEmpty) {
      sb.writeln(
        '\n${isTr ? "Referanslar" : "References"}: ${note.references.map((r) => r.display).join(", ")}',
      );
    }
    if (note.parts.isNotEmpty) {
      sb.writeln(
        '${isTr ? "Parçalar" : "Parts"}: ${note.parts.map((p) => p.display).join(", ")}',
      );
    }
    if (note.tags.isNotEmpty) {
      sb.writeln(
        '${isTr ? "Etiketler" : "Tags"}: ${note.tags.map((t) => "#$t").join(" ")}',
      );
    }
    return sb.toString().trim();
  }

  Future<Uint8List> _loadPdfFontBytes([Uint8List? override]) async {
    if (override != null && override.isNotEmpty) return override;
    final file = File('assets/fonts/Roboto-Regular.ttf');
    if (await file.exists()) {
      return file.readAsBytes();
    }
    final byteData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
    return byteData.buffer.asUint8List();
  }

  Future<PdfExportResult> exportFollowUpNotePdf({
    required FollowUpNoteModel note,
    bool hideRegistrations = false,
    bool isTr = true,
    Uint8List? fontBytes,
  }) async {
    return exportFollowUpListPdf(
      notes: [note],
      hideRegistrations: hideRegistrations,
      isTr: isTr,
      fontBytes: fontBytes,
    );
  }

  Future<PdfExportResult> exportFollowUpListPdf({
    required List<FollowUpNoteModel> notes,
    bool hideRegistrations = false,
    bool isTr = true,
    Uint8List? fontBytes,
  }) async {
    final resolvedFontBytes = await _loadPdfFontBytes(fontBytes);
    return Isolate.run(
      () => _exportFollowUpListPdfSync(
        notes: notes,
        hideRegistrations: hideRegistrations,
        isTr: isTr,
        resolvedFontBytes: resolvedFontBytes,
      ),
    );
  }

  static PdfExportResult _exportFollowUpListPdfSync({
    required List<FollowUpNoteModel> notes,
    required bool hideRegistrations,
    required bool isTr,
    required Uint8List resolvedFontBytes,
  }) {
    final doc = PdfDocument();
    doc.pageSettings.orientation = PdfPageOrientation.portrait;
    doc.pageSettings.size = PdfPageSize.a4;

    final fontTitle = PdfTrueTypeFont(
      resolvedFontBytes,
      13,
      style: PdfFontStyle.bold,
    );
    final fontBold = PdfTrueTypeFont(
      resolvedFontBytes,
      9.5,
      style: PdfFontStyle.bold,
    );
    final fontBody = PdfTrueTypeFont(resolvedFontBytes, 9);
    final blackBrush = PdfSolidBrush(PdfColor(15, 23, 42));
    final mutedBrush = PdfSolidBrush(PdfColor(71, 85, 105));
    final borderPen = PdfPen(PdfColor(203, 213, 225), width: 0.7);

    var page = doc.pages.add();
    var y = 20.0;
    final pageW = page.getClientSize().width;
    final pageH = page.getClientSize().height;

    final headerTitle = isTr
        ? 'STAMP — Follow-Up Arıza ve Çözüm Notları (${notes.length})'
        : 'STAMP — Follow-Up Fault & Solution Notes (${notes.length})';
    page.graphics.drawString(
      headerTitle,
      fontTitle,
      brush: blackBrush,
      bounds: Rect.fromLTWH(0, y, pageW, 22),
    );
    y += 28;

    for (var i = 0; i < notes.length; i++) {
      final n = notes[i];
      String clean(String s) => redactRegistrations(
            s,
            hideRegistrations: hideRegistrations,
            explicitReg: n.registration,
          );

      final metaParts = <String>[
        DateFormatter.toUiDate(n.date),
        n.noteType.label(isTr: isTr),
        if (n.noteType == FollowUpNoteType.fault) n.status.label(isTr: isTr),
        if (n.ataChapter.isNotEmpty) 'ATA ${n.ataChapter}',
        if (n.acType.isNotEmpty) n.acType,
        if (!hideRegistrations && n.registration.isNotEmpty) n.registration,
        if (n.station.isNotEmpty) n.station,
      ];

      final bodyLines = <String>[
        if (n.faultMessages.isNotEmpty)
          '${isTr ? "Arıza Mesajı" : "Fault Msg"}: ${clean(n.faultMessages.join(", "))}',
        if (n.symptom.trim().isNotEmpty)
          '${isTr ? "Belirti" : "Symptom"}: ${clean(n.symptom.trim())}',
        if (n.cause.trim().isNotEmpty)
          '${isTr ? "Neden" : "Cause"}: ${clean(n.cause.trim())}',
        if (n.solution.trim().isNotEmpty)
          '${isTr ? "Çözüm" : "Solution"}: ${clean(n.solution.trim())}',
        if (n.references.isNotEmpty)
          '${isTr ? "Referanslar" : "Refs"}: ${n.references.map((r) => r.display).join(", ")}',
        if (n.parts.isNotEmpty)
          '${isTr ? "Parçalar" : "Parts"}: ${n.parts.map((p) => p.display).join(", ")}',
        if (n.tags.isNotEmpty)
          '${isTr ? "Etiketler" : "Tags"}: ${n.tags.map((t) => "#$t").join(" ")}',
      ];
      final bodyText = bodyLines.join('\n');
      final estHeight = 42.0 + (bodyLines.length * 16.0).clamp(18.0, 180.0);

      if (y + estHeight > pageH - 24) {
        page = doc.pages.add();
        y = 20.0;
      }

      page.graphics.drawRectangle(
        pen: borderPen,
        bounds: Rect.fromLTWH(0, y, pageW, estHeight),
      );
      page.graphics.drawString(
        '${i + 1}. ${clean(n.title)}',
        fontBold,
        brush: blackBrush,
        bounds: Rect.fromLTWH(8, y + 6, pageW - 16, 16),
      );
      page.graphics.drawString(
        metaParts.join(' · '),
        fontBody,
        brush: mutedBrush,
        bounds: Rect.fromLTWH(8, y + 22, pageW - 16, 14),
      );
      if (bodyText.isNotEmpty) {
        page.graphics.drawString(
          bodyText,
          fontBody,
          brush: blackBrush,
          bounds: Rect.fromLTWH(8, y + 38, pageW - 16, estHeight - 42),
          format: PdfStringFormat(wordWrap: PdfWordWrapType.word),
        );
      }

      y += estHeight + 8;
    }

    final totalPages = doc.pages.count;
    final outBytes = Uint8List.fromList(doc.saveSync());
    doc.dispose();

    final stamp = DateFormatter.toFileStamp(DateTime.now());
    return PdfExportResult(
      bytes: outBytes,
      fileName: 'STAMP_FollowUp_$stamp.pdf',
      exportedTasksCount: notes.length,
      exportedExtraTasksCount: 0,
      totalPages: totalPages,
    );
  }
}

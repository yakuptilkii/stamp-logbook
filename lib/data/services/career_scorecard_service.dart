import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;
import 'package:flutter/services.dart' show rootBundle;
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../../core/utils/date_formatter.dart';
import '../../domain/models/experience_models.dart';
import '../../domain/models/logbook_models.dart';
import 'excel_export_service.dart';

class ScorecardStatRow {
  final String code;
  final String label;
  final int count;
  final double percentage; // 0..100

  const ScorecardStatRow({
    required this.code,
    required this.label,
    required this.count,
    required this.percentage,
  });
}

class CareerScorecardSummary {
  final String fullName;
  final String licenceCategory;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final int totalTasks;
  final int distinctAircraftTypesCount;
  final int distinctRegistrationsCount;
  final int activeChaptersCount;
  final List<ScorecardStatRow> aircraftTypeDistribution;
  final List<ScorecardStatRow> topFiveAtaChapters;
  final DateTime generatedAt;

  const CareerScorecardSummary({
    required this.fullName,
    required this.licenceCategory,
    required this.firstDate,
    required this.lastDate,
    required this.totalTasks,
    required this.distinctAircraftTypesCount,
    required this.distinctRegistrationsCount,
    required this.activeChaptersCount,
    required this.aircraftTypeDistribution,
    required this.topFiveAtaChapters,
    required this.generatedAt,
  });

  String dateRangeLabel({required bool isTr}) {
    if (firstDate == null || lastDate == null) {
      return isTr ? 'Henüz tarih aralığı yok' : 'No date range yet';
    }
    final f = DateFormatter.toUiDate(firstDate!);
    final l = DateFormatter.toUiDate(lastDate!);
    return f == l ? f : '$f – $l';
  }
}

class CareerScorecardService {
  const CareerScorecardService();

  /// Rapor 5 Bölüm 3.2:
  /// Kurum içi hassas iş emri numaralarını (`recordRef`) ve onaylayıcı isimlerini
  /// dahil etmeden yalnızca istatistiksel yetkinlik ve deneyim özetini derler.
  CareerScorecardSummary buildSummary({
    required ProfileModel profile,
    required String fallbackCategory,
    required List<ExperienceItemModel> items,
    required List<AtaChapterModel> ataChapters,
    bool isTr = true,
    DateTime? now,
  }) {
    final resolvedName = profile.adSoyad.trim().isNotEmpty
        ? profile.adSoyad.trim()
        : (isTr ? 'Uçak Bakım Teknisyeni' : 'Aircraft Maintenance Technician');
    final resolvedCat = profile.lisansKategorisi.trim().isNotEmpty
        ? profile.lisansKategorisi.trim()
        : (fallbackCategory.toUpperCase().startsWith('B2') ? 'B2' : 'B1.1');

    DateTime? minDate;
    DateTime? maxDate;
    final acCounts = <String, int>{};
    final regSet = <String>{};
    final ataCounts = <String, int>{};

    for (final item in items) {
      final d = DateTime(item.date.year, item.date.month, item.date.day);
      if (minDate == null || d.isBefore(minDate)) minDate = d;
      if (maxDate == null || d.isAfter(maxDate)) maxDate = d;

      final ac = item.acType.trim().toUpperCase();
      if (ac.isNotEmpty) {
        acCounts[ac] = (acCounts[ac] ?? 0) + 1;
      }

      final reg = item.registration.trim().toUpperCase();
      if (reg.isNotEmpty) {
        regSet.add(reg);
      }

      final ata = item.ataChapter.trim().padLeft(2, '0');
      if (ata.isNotEmpty && ata != '00') {
        ataCounts[ata] = (ataCounts[ata] ?? 0) + 1;
      }
    }

    final total = items.length;
    final ataTitleMap = {
      for (final ch in ataChapters) ch.ataNo.padLeft(2, '0'): ch.ad,
    };

    final acEntries = acCounts.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });
    final acTotal = acEntries.fold<int>(0, (s, e) => s + e.value);
    final acDistribution = acEntries
        .take(8)
        .map(
          (e) => ScorecardStatRow(
            code: e.key,
            label: e.key,
            count: e.value,
            percentage: acTotal > 0 ? (e.value * 100.0) / acTotal : 0,
          ),
        )
        .toList();

    final ataEntries = ataCounts.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });
    final topFiveAta = ataEntries
        .take(5)
        .map(
          (e) => ScorecardStatRow(
            code: 'ATA ${e.key}',
            label: ataTitleMap[e.key] ?? 'ATA ${e.key}',
            count: e.value,
            percentage: total > 0 ? (e.value * 100.0) / total : 0,
          ),
        )
        .toList();

    return CareerScorecardSummary(
      fullName: resolvedName,
      licenceCategory: resolvedCat,
      firstDate: minDate,
      lastDate: maxDate,
      totalTasks: total,
      distinctAircraftTypesCount: acCounts.length,
      distinctRegistrationsCount: regSet.length,
      activeChaptersCount: ataCounts.length,
      aircraftTypeDistribution: acDistribution,
      topFiveAtaChapters: topFiveAta,
      generatedAt: now ?? DateTime.now(),
    );
  }

  static String buildFileName({
    required String fullName,
    required DateTime date,
    required String extension,
  }) {
    final clean = ExcelExportService.sanitizeNameForFile(fullName);
    final stamp = DateFormatter.toFileStamp(date);
    return 'STAMP_Deneyim_Karnesi_${clean}_$stamp.$extension';
  }

  /// A4 dikey tek sayfalık PDF üretir.
  Future<Uint8List> generatePdfBytes({
    required CareerScorecardSummary summary,
    bool isTr = true,
    Uint8List? fontBytes,
    Uint8List? logoBytes,
  }) async {
    final resolvedFont = fontBytes ??
        (await rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
            .buffer
            .asUint8List();
    Uint8List? resolvedLogo = logoBytes;
    if (resolvedLogo == null) {
      try {
        resolvedLogo = (await rootBundle.load('assets/logo/stamp_logo.png'))
            .buffer
            .asUint8List();
      } catch (_) {
        resolvedLogo = null;
      }
    }

    final doc = PdfDocument();
    doc.pageSettings.size = PdfPageSize.a4;
    doc.pageSettings.orientation = PdfPageOrientation.portrait;
    doc.pageSettings.margins.all = 0;

    final page = doc.pages.add();
    final g = page.graphics;
    final pageW = page.getClientSize().width; // 595
    final pageH = page.getClientSize().height; // 842

    final fTitle =
        PdfTrueTypeFont(resolvedFont, 20, style: PdfFontStyle.bold);
    final fSub = PdfTrueTypeFont(resolvedFont, 10.5);
    final fSection =
        PdfTrueTypeFont(resolvedFont, 12, style: PdfFontStyle.bold);
    final fKpiVal =
        PdfTrueTypeFont(resolvedFont, 20, style: PdfFontStyle.bold);
    final fKpiLabel = PdfTrueTypeFont(resolvedFont, 8.5);
    final fBodyBold =
        PdfTrueTypeFont(resolvedFont, 9.5, style: PdfFontStyle.bold);
    final fBody = PdfTrueTypeFont(resolvedFont, 9);
    final fSmall = PdfTrueTypeFont(resolvedFont, 8);

    final navyBrush = PdfSolidBrush(PdfColor(15, 23, 42));
    final skyBrush = PdfSolidBrush(PdfColor(2, 132, 199));
    final emeraldBrush = PdfSolidBrush(PdfColor(16, 185, 129));
    final slateBgBrush = PdfSolidBrush(PdfColor(248, 250, 252));
    final cardBorderPen = PdfPen(PdfColor(226, 232, 240), width: 1);
    final whiteBrush = PdfSolidBrush(PdfColor(255, 255, 255));
    final lightTextBrush = PdfSolidBrush(PdfColor(148, 163, 184));
    final darkTextBrush = PdfSolidBrush(PdfColor(15, 23, 42));
    final mutedTextBrush = PdfSolidBrush(PdfColor(71, 85, 105));
    final trackBrush = PdfSolidBrush(PdfColor(226, 232, 240));

    // Arka plan
    g.drawRectangle(
      brush: PdfSolidBrush(PdfColor(255, 255, 255)),
      bounds: Rect.fromLTWH(0, 0, pageW, pageH),
    );

    // Hafif filigran logo (sayfa ortasında çok düşük opaklıkla)
    if (resolvedLogo != null && resolvedLogo.isNotEmpty) {
      try {
        g.save();
        g.setTransparency(0.04);
        final wmBitmap = PdfBitmap(resolvedLogo);
        g.drawImage(
          wmBitmap,
          Rect.fromLTWH((pageW - 240) / 2, (pageH - 240) / 2 + 40, 240, 240),
        );
        g.restore();
      } catch (_) {}
    }

    // 1. ÜST BİLGİ BANNER (HEADER)
    const headerH = 128.0;
    g.drawRectangle(
      brush: navyBrush,
      bounds: Rect.fromLTWH(0, 0, pageW, headerH),
    );
    g.drawRectangle(
      brush: skyBrush,
      bounds: Rect.fromLTWH(0, headerH - 4, pageW, 4),
    );

    double textLeft = 32;
    if (resolvedLogo != null && resolvedLogo.isNotEmpty) {
      try {
        final logoBmp = PdfBitmap(resolvedLogo);
        g.drawImage(logoBmp, const Rect.fromLTWH(32, 28, 68, 68));
        textLeft = 114;
      } catch (_) {}
    }

    g.drawString(
      isTr
          ? 'STAMP · DENEYİM KARNESİ (KARİYER ÖZETİ)'
          : 'STAMP · EXPERIENCE SCORECARD',
      PdfTrueTypeFont(resolvedFont, 9, style: PdfFontStyle.bold),
      brush: PdfSolidBrush(PdfColor(56, 189, 248)),
      bounds: Rect.fromLTWH(textLeft, 28, pageW - textLeft - 110, 14),
    );

    g.drawString(
      summary.fullName,
      fTitle,
      brush: whiteBrush,
      bounds: Rect.fromLTWH(textLeft, 45, pageW - textLeft - 110, 28),
    );

    g.drawString(
      '${isTr ? "Deneyim Dönemi" : "Experience Span"}: ${summary.dateRangeLabel(isTr: isTr)}',
      fSub,
      brush: lightTextBrush,
      bounds: Rect.fromLTWH(textLeft, 78, pageW - textLeft - 110, 18),
    );

    // Lisans rozeti (sağ üst)
    g.drawRectangle(
      brush: skyBrush,
      bounds: Rect.fromLTWH(pageW - 102, 38, 70, 34),
    );
    g.drawString(
      summary.licenceCategory,
      PdfTrueTypeFont(resolvedFont, 14, style: PdfFontStyle.bold),
      brush: whiteBrush,
      bounds: Rect.fromLTWH(pageW - 102, 38, 70, 34),
      format: PdfStringFormat(
        alignment: PdfTextAlignment.center,
        lineAlignment: PdfVerticalAlignment.middle,
      ),
    );

    // 2. ÖZET METRİK KARTLARI (4 KPI)
    var y = headerH + 24;
    const marginX = 32.0;
    final contentW = pageW - (marginX * 2);
    const gap = 10.0;
    final boxW = (contentW - (gap * 3)) / 4;
    const boxH = 74.0;

    final kpis = [
      (
        val: '${summary.totalTasks}',
        lbl: isTr ? 'Toplam Kayıtlı İş' : 'Total Tasks',
      ),
      (
        val: '${summary.distinctAircraftTypesCount}',
        lbl: isTr ? 'Farklı Uçak Tipi' : 'Aircraft Types',
      ),
      (
        val: '${summary.distinctRegistrationsCount}',
        lbl: isTr ? 'Farklı Tescil' : 'Registrations',
      ),
      (
        val: '${summary.activeChaptersCount}',
        lbl: isTr ? 'Aktif ATA Chapter' : 'Active Chapters',
      ),
    ];

    for (var i = 0; i < kpis.length; i++) {
      final bx = marginX + i * (boxW + gap);
      g.drawRectangle(
        brush: slateBgBrush,
        pen: cardBorderPen,
        bounds: Rect.fromLTWH(bx, y, boxW, boxH),
      );
      g.drawString(
        kpis[i].val,
        fKpiVal,
        brush: i == 0 ? skyBrush : darkTextBrush,
        bounds: Rect.fromLTWH(bx + 8, y + 12, boxW - 16, 28),
        format: PdfStringFormat(alignment: PdfTextAlignment.center),
      );
      g.drawString(
        kpis[i].lbl,
        fKpiLabel,
        brush: mutedTextBrush,
        bounds: Rect.fromLTWH(bx + 6, y + 44, boxW - 12, 24),
        format: PdfStringFormat(alignment: PdfTextAlignment.center),
      );
    }

    y += boxH + 26;

    // 3. ÇALIŞILAN UÇAK TİPLERİ DAĞILIMI
    g.drawString(
      isTr
          ? 'Çalışılan Uçak Tipleri Dağılımı'
          : 'Aircraft Type Distribution',
      fSection,
      brush: darkTextBrush,
      bounds: Rect.fromLTWH(marginX, y, contentW, 18),
    );
    y += 22;

    if (summary.aircraftTypeDistribution.isEmpty) {
      g.drawString(
        isTr
            ? 'Henüz uçak tipi bilgisi içeren kayıt bulunmuyor.'
            : 'No aircraft type data recorded yet.',
        fBody,
        brush: mutedTextBrush,
        bounds: Rect.fromLTWH(marginX, y, contentW, 18),
      );
      y += 26;
    } else {
      for (final row in summary.aircraftTypeDistribution.take(6)) {
        g.drawString(
          row.code,
          fBodyBold,
          brush: darkTextBrush,
          bounds: Rect.fromLTWH(marginX, y, 110, 16),
        );
        final barLeft = marginX + 115;
        final barMaxW = contentW - 210;
        g.drawRectangle(
          brush: trackBrush,
          bounds: Rect.fromLTWH(barLeft, y + 3, barMaxW, 10),
        );
        final fillW = math.max(
          4.0,
          barMaxW * (row.percentage.clamp(0.0, 100.0) / 100.0),
        );
        g.drawRectangle(
          brush: emeraldBrush,
          bounds: Rect.fromLTWH(barLeft, y + 3, fillW, 10),
        );
        g.drawString(
          '${row.count} ${isTr ? "iş" : "tasks"} (%${row.percentage.round()})',
          fBodyBold,
          brush: mutedTextBrush,
          bounds: Rect.fromLTWH(barLeft + barMaxW + 8, y, 88, 16),
          format: PdfStringFormat(alignment: PdfTextAlignment.right),
        );
        y += 22;
      }
      y += 8;
    }

    // 4. EN YOĞUN TECRÜBE KAZANILAN İLK 5 ATA CHAPTER GRAFİĞİ
    y += 8;
    g.drawString(
      isTr
          ? 'En Yoğun Deneyim Kazanılan İlk 5 ATA Bölümü'
          : 'Top 5 Most Experienced ATA Chapters',
      fSection,
      brush: darkTextBrush,
      bounds: Rect.fromLTWH(marginX, y, contentW, 18),
    );
    y += 22;

    if (summary.topFiveAtaChapters.isEmpty) {
      g.drawString(
        isTr
            ? 'Henüz ATA bölümü istatistiği oluşturacak deneyim kaydı bulunmuyor.'
            : 'No ATA chapter experience records yet.',
        fBody,
        brush: mutedTextBrush,
        bounds: Rect.fromLTWH(marginX, y, contentW, 18),
      );
      y += 26;
    } else {
      final maxAtaCount = summary.topFiveAtaChapters.first.count;
      for (final ch in summary.topFiveAtaChapters) {
        g.drawRectangle(
          brush: slateBgBrush,
          pen: cardBorderPen,
          bounds: Rect.fromLTWH(marginX, y, contentW, 44),
        );
        g.drawString(
          '${ch.code} · ${ch.label}',
          fBodyBold,
          brush: darkTextBrush,
          bounds: Rect.fromLTWH(marginX + 12, y + 7, contentW - 130, 15),
        );
        g.drawString(
          '${ch.count} ${isTr ? "iş" : "tasks"} · %${ch.percentage.round()}',
          fBodyBold,
          brush: skyBrush,
          bounds: Rect.fromLTWH(marginX + contentW - 116, y + 7, 104, 15),
          format: PdfStringFormat(alignment: PdfTextAlignment.right),
        );

        final barW = contentW - 24;
        g.drawRectangle(
          brush: trackBrush,
          bounds: Rect.fromLTWH(marginX + 12, y + 27, barW, 8),
        );
        final ratio = maxAtaCount > 0 ? (ch.count / maxAtaCount) : 0.0;
        g.drawRectangle(
          brush: skyBrush,
          bounds: Rect.fromLTWH(
            marginX + 12,
            y + 27,
            math.max(6.0, barW * ratio.clamp(0.0, 1.0)),
            8,
          ),
        );
        y += 52;
      }
    }

    // 5. GİZLİLİK VE ALT BİLGİ ŞERİDİ
    const footerY = 786.0;
    g.drawLine(
      cardBorderPen,
      OffsetHelper.offset(marginX, footerY - 10),
      OffsetHelper.offset(pageW - marginX, footerY - 10),
    );
    g.drawString(
      isTr
          ? 'Gizlilik Notu: Kurum içi iş emri referansları ve onaylayıcı isimleri gizlilik gereği bu özette yer almaz.'
          : 'Privacy Note: Internal work order references and supervisor names are omitted by default.',
      fSmall,
      brush: mutedTextBrush,
      bounds: Rect.fromLTWH(marginX, footerY, contentW, 14),
    );
    g.drawString(
      'STAMP - Logbook Tracker (stamplogbook.app) · ${DateFormatter.toUiDate(summary.generatedAt)}',
      fSmall,
      brush: skyBrush,
      bounds: Rect.fromLTWH(marginX, footerY + 15, contentW, 14),
    );

    final out = Uint8List.fromList(await doc.save());
    doc.dispose();
    return out;
  }
}

class OffsetHelper {
  static Offset offset(double dx, double dy) => Offset(dx, dy);
}

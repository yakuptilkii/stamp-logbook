import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/share_helper.dart';
import '../../../data/services/career_scorecard_service.dart';
import '../../view_models/app_view_model.dart';

class CareerScorecardScreen extends StatefulWidget {
  final AppViewModel viewModel;

  const CareerScorecardScreen({super.key, required this.viewModel});

  @override
  State<CareerScorecardScreen> createState() => _CareerScorecardScreenState();
}

class _CareerScorecardScreenState extends State<CareerScorecardScreen> {
  final GlobalKey _repaintKey = GlobalKey();
  bool _isExporting = false;

  Future<void> _exportPdf(CareerScorecardSummary summary) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final isTr = widget.viewModel.strings.isTr;
      final bytes = await const CareerScorecardService().generatePdfBytes(
        summary: summary,
        isTr: isTr,
      );
      final dir = await getTemporaryDirectory();
      final fileName = CareerScorecardService.buildFileName(
        fullName: summary.fullName,
        date: summary.generatedAt,
        extension: 'pdf',
      );
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes);

      try {
        if (mounted) {
          await shareSafely(
            context: context,
            files: [XFile(file.path)],
            title: fileName,
          );
        }
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deneyim Karnesi PDF hazır: $fileName')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportPng(CareerScorecardSummary summary) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final boundary = _repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final Uint8List pngBytes = byteData.buffer.asUint8List();

      final dir = await getTemporaryDirectory();
      final fileName = CareerScorecardService.buildFileName(
        fullName: summary.fullName,
        date: summary.generatedAt,
        extension: 'png',
      );
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(pngBytes);

      try {
        if (mounted) {
          await shareSafely(
            context: context,
            files: [XFile(file.path)],
            title: fileName,
          );
        }
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deneyim Karnesi PNG hazır: $fileName')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final isTr = vm.strings.isTr;
    final summary = const CareerScorecardService().buildSummary(
      profile: vm.profile,
      fallbackCategory: vm.licenseCategory,
      items: vm.experienceItems,
      ataChapters: vm.ataChapters,
      isTr: isTr,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isTr ? 'Deneyim Karnesi' : 'Experience Scorecard',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: RepaintBoundary(
                    key: _repaintKey,
                    child: _ScorecardSheetWidget(
                      summary: summary,
                      isTr: isTr,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              border: Border(
                top: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('scorecard_share_png_btn'),
                      onPressed:
                          _isExporting ? null : () => _exportPng(summary),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      icon: const Icon(Icons.image_outlined),
                      label: Text(
                        isTr ? 'Görsel (PNG)' : 'Share PNG',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('scorecard_share_pdf_btn'),
                      onPressed:
                          _isExporting ? null : () => _exportPdf(summary),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      icon: const Icon(Icons.picture_as_pdf_rounded),
                      label: Text(
                        isTr ? 'PDF Paylaş' : 'Share PDF',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScorecardSheetWidget extends StatelessWidget {
  final CareerScorecardSummary summary;
  final bool isTr;

  const _ScorecardSheetWidget({
    required this.summary,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    final maxAta = summary.topFiveAtaChapters.isEmpty
        ? 1
        : summary.topFiveAtaChapters.first.count;

    return Container(
      key: const Key('career_scorecard_preview_sheet'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCBD5E1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Hafif filigran logo
          Positioned.fill(
            child: Center(
              child: Opacity(
                opacity: 0.04,
                child: Image.asset(
                  'assets/logo/stamp_logo.png',
                  width: 210,
                  height: 210,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Üst Bilgi (Header)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF0F172A),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFF0284C7), width: 3),
                  ),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/logo/stamp_logo.png',
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF38BDF8),
                          size: 40,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isTr
                                ? 'STAMP · DENEYİM KARNESİ'
                                : 'STAMP · EXPERIENCE SCORECARD',
                            style: const TextStyle(
                              color: Color(0xFF38BDF8),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            summary.fullName,
                            key: const Key('scorecard_full_name_text'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            summary.dateRangeLabel(isTr: isTr),
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0284C7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        summary.licenceCategory,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 2. Özet Metrik Kartları (4 KPI)
                    Row(
                      children: [
                        Expanded(
                          child: _buildKpiTile(
                            value: '${summary.totalTasks}',
                            label: isTr ? 'Kayıtlı İş' : 'Total Tasks',
                            color: const Color(0xFF0284C7),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildKpiTile(
                            value: '${summary.distinctAircraftTypesCount}',
                            label: isTr ? 'Uçak Tipi' : 'A/C Types',
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildKpiTile(
                            value: '${summary.distinctRegistrationsCount}',
                            label: isTr ? 'Farklı Tescil' : 'Tails',
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildKpiTile(
                            value: '${summary.activeChaptersCount}',
                            label: isTr ? 'Aktif Chapter' : 'Chapters',
                            color: const Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 3. Çalışılan Uçak Tipleri Dağılımı
                    Text(
                      isTr
                          ? 'Çalışılan Uçak Tipleri Dağılımı'
                          : 'Aircraft Type Distribution',
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (summary.aircraftTypeDistribution.isEmpty)
                      Text(
                        isTr
                            ? 'Henüz uçak tipi verisi bulunmuyor.'
                            : 'No aircraft type data yet.',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final ac in summary.aircraftTypeDistribution)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: Text(
                                '${ac.code} · ${ac.count} (%${ac.percentage.round()})',
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 20),

                    // 4. İlk 5 ATA Chapter Grafiği
                    Text(
                      isTr
                          ? 'En Yoğun Deneyim Kazanılan İlk 5 ATA Bölümü'
                          : 'Top 5 ATA Chapters',
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (summary.topFiveAtaChapters.isEmpty)
                      Text(
                        isTr
                            ? 'Henüz deneyim kaydı bulunmuyor.'
                            : 'No experience records yet.',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      )
                    else
                      for (final ch in summary.topFiveAtaChapters) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${ch.code} · ${ch.label}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF0F172A),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${ch.count} ${isTr ? "iş" : "tasks"} (%${ch.percentage.round()})',
                                    style: const TextStyle(
                                      color: Color(0xFF0284C7),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: maxAta > 0
                                      ? (ch.count / maxAta).clamp(0.0, 1.0)
                                      : 0.0,
                                  minHeight: 7,
                                  backgroundColor: const Color(0xFFE2E8F0),
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    const SizedBox(height: 12),

                    // 5. Gizlilik Notu & Alt Bilgi
                    const Divider(color: Color(0xFFE2E8F0)),
                    const SizedBox(height: 6),
                    Text(
                      isTr
                          ? 'Gizlilik Koruması: İş emri referans numaraları ve onaylayıcı isimleri bu kariyer özetinde yer almaz.'
                          : 'Privacy Protection: Internal work order references and supervisor names are omitted.',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'STAMP - Logbook Tracker (stamplogbook.app) · ${DateFormatter.toUiDate(summary.generatedAt)}',
                      style: const TextStyle(
                        color: Color(0xFF0284C7),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiTile({
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

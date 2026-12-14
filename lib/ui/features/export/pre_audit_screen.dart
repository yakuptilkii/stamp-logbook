import 'package:flutter/material.dart';
import '../../../domain/models/pre_audit_models.dart';
import '../../core/app_theme.dart';
import '../../view_models/app_view_model.dart';
import '../add_work/entry_form_screen.dart';
import '../settings/settings_screen.dart';

class PreAuditScreen extends StatefulWidget {
  final AppViewModel viewModel;

  const PreAuditScreen({super.key, required this.viewModel});

  @override
  State<PreAuditScreen> createState() => _PreAuditScreenState();
}

class _PreAuditScreenState extends State<PreAuditScreen> {
  PreAuditSeverity? _severityFilter;

  Future<void> _openFindingTarget(PreAuditFinding finding) async {
    final vm = widget.viewModel;
    switch (finding.targetKind) {
      case PreAuditTargetKind.catalogEntry:
        if (finding.entry != null) {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => EntryFormScreen(
                viewModel: vm,
                catalogTask: finding.catalogTask,
                existingEntry: finding.entry,
              ),
            ),
          );
        }
      case PreAuditTargetKind.extraTask:
        if (finding.extraTask != null) {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => EntryFormScreen(
                viewModel: vm,
                existingExtraTask: finding.extraTask,
                isExtraTaskMode: true,
              ),
            ),
          );
        }
      case PreAuditTargetKind.coverSettings:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SettingsScreen(
              viewModel: vm,
              initiallyExpandUserInfo: true,
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final isTr = vm.strings.isTr;
        final theme = Theme.of(context);
        final report = vm.runPreAuditCheck();

        final visibleFindings = _severityFilter == null
            ? report.findings
            : report.findings
                .where((f) => f.severity == _severityFilter)
                .toList();

        final scoreColor = report.isReadyForSubmission
            ? AppTheme.activeGreen
            : (report.readinessPercentage >= 80
                ? AppTheme.warningAmber
                : AppTheme.errorRed);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              isTr ? 'Defter Denetçisi (Pre-Audit)' : 'Pre-Audit Check',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          body: ListView(
            key: const Key('pre_audit_list_view'),
            padding: const EdgeInsets.all(16),
            children: [
              // 1. Üst Özet Kartı & Hazırlık Skoru
              Card(
                key: const Key('pre_audit_summary_card'),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 76,
                            height: 76,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 76,
                                  height: 76,
                                  child: CircularProgressIndicator(
                                    value:
                                        (report.readinessPercentage / 100.0)
                                            .clamp(0.0, 1.0),
                                    strokeWidth: 8,
                                    backgroundColor:
                                        Colors.grey.withValues(alpha: 0.2),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      scoreColor,
                                    ),
                                  ),
                                ),
                                Text(
                                  '%${report.readinessPercentage}',
                                  key: const Key('pre_audit_score_text'),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: scoreColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (report.isReadyForSubmission)
                                  Container(
                                    key: const Key('pre_audit_ready_badge'),
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.activeGreen.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: AppTheme.activeGreen.withValues(
                                          alpha: 0.45,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      isTr
                                          ? 'Defterin teslim için hazır ✓'
                                          : 'Ready for submission ✓',
                                      style: const TextStyle(
                                        color: AppTheme.activeGreen,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                Text(
                                  report.summaryHeadline,
                                  key: const Key('pre_audit_headline_text'),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  report.summaryDetail,
                                  key: const Key('pre_audit_detail_text'),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildMetricPill(
                            label: isTr
                                ? '${report.totalCheckedRecords} Aktif Kayıt Tarandı'
                                : '${report.totalCheckedRecords} Active Records',
                            color: AppTheme.primaryBlue,
                            icon: Icons.fact_check_outlined,
                          ),
                          _buildMetricPill(
                            label: isTr
                                ? '${report.criticalCount} Kritik'
                                : '${report.criticalCount} Critical',
                            color: report.criticalCount > 0
                                ? AppTheme.errorRed
                                : AppTheme.activeGreen,
                            icon: report.criticalCount > 0
                                ? Icons.error_outline_rounded
                                : Icons.check_circle_outline_rounded,
                          ),
                          _buildMetricPill(
                            label: isTr
                                ? '${report.warningCount} Uyarı'
                                : '${report.warningCount} Warning',
                            color: report.warningCount > 0
                                ? AppTheme.warningAmber
                                : AppTheme.activeGreen,
                            icon: Icons.warning_amber_rounded,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. Filtre Çipleri (Eğer bulgu varsa)
              if (report.findings.isNotEmpty) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        key: const Key('pre_audit_filter_all'),
                        label: Text(
                          isTr
                              ? 'Tümü (${report.findings.length})'
                              : 'All (${report.findings.length})',
                        ),
                        selected: _severityFilter == null,
                        onSelected: (_) =>
                            setState(() => _severityFilter = null),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        key: const Key('pre_audit_filter_critical'),
                        label: Text(
                          isTr
                              ? 'Kritik (${report.criticalCount})'
                              : 'Critical (${report.criticalCount})',
                        ),
                        selected: _severityFilter == PreAuditSeverity.critical,
                        onSelected: (_) => setState(
                          () => _severityFilter =
                              _severityFilter == PreAuditSeverity.critical
                                  ? null
                                  : PreAuditSeverity.critical,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        key: const Key('pre_audit_filter_warning'),
                        label: Text(
                          isTr
                              ? 'Uyarı (${report.warningCount})'
                              : 'Warning (${report.warningCount})',
                        ),
                        selected: _severityFilter == PreAuditSeverity.warning,
                        onSelected: (_) => setState(
                          () => _severityFilter =
                              _severityFilter == PreAuditSeverity.warning
                                  ? null
                                  : PreAuditSeverity.warning,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 3. Etkileşimli Bulgu Kontrol Listesi
              if (report.findings.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppTheme.activeGreen.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified_rounded,
                            color: AppTheme.activeGreen,
                            size: 36,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          isTr
                              ? 'Defterin teslim için hazır ✓'
                              : 'Your logbook is ready for submission ✓',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: AppTheme.activeGreen,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isTr
                              ? 'Tarih aralığı, istasyon tutarlılığı, referans numaraları ve kapak alanları eksiksiz görünüyor.'
                              : 'Training dates, station consistency, reference numbers, and cover fields all passed.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final finding in visibleFindings) ...[
                  _buildFindingTile(theme, finding, isTr: isTr),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricPill({
    required String label,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFindingTile(
    ThemeData theme,
    PreAuditFinding finding, {
    required bool isTr,
  }) {
    final accent =
        finding.isCritical ? AppTheme.errorRed : AppTheme.warningAmber;
    final severityText = finding.isCritical
        ? (isTr ? 'KRİTİK' : 'CRITICAL')
        : (isTr ? 'UYARI' : 'WARNING');
    final actionLabel = finding.targetKind == PreAuditTargetKind.coverSettings
        ? (isTr ? 'Ayarlar\'da Düzelt' : 'Fix in Settings')
        : (isTr ? 'Kaydı Düzenle' : 'Edit Record');

    return Card(
      key: Key('pre_audit_finding_${finding.id}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openFindingTarget(finding),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  finding.isCritical
                      ? Icons.gpp_maybe_rounded
                      : Icons.warning_amber_rounded,
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            severityText,
                            style: TextStyle(
                              color: accent,
                              fontWeight: FontWeight.w900,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          actionLabel,
                          style: const TextStyle(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppTheme.primaryBlue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      finding.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      finding.description,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.38),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

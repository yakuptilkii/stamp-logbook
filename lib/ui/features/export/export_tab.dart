import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/share_helper.dart';
import '../../../data/services/excel_export_service.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import '../settings/settings_screen.dart';
import 'pre_audit_screen.dart';

class ExportTab extends StatefulWidget {
  final AppViewModel viewModel;

  const ExportTab({super.key, required this.viewModel});

  @override
  State<ExportTab> createState() => _ExportTabState();
}

class _ExportTabState extends State<ExportTab> {
  bool _isGenerating = false;
  bool _includeExtraTasks = true;
  String? _lastExportedPath;
  String? _lastExportedFileName;

  Future<void> _ensureNamePromptBeforeFirstExcel() async {
    final vm = widget.viewModel;
    if (vm.profile.adSoyad.trim().isNotEmpty) return;

    final s = vm.strings;
    final savedName = await showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        builder: (ctx, ctrls) => AlertDialog(
          title: Text(s.askNameForExportTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.askNameForExportBody),
              const SizedBox(height: 12),
              TextField(
                key: const Key('logbook_export_prompt_name_input'),
                controller: ctrls[0],
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad',
                  hintText: 'Örn: Ad Soyad',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(''),
              child: const Text('Şimdi değil'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
              onPressed: () => Navigator.of(ctx).pop(ctrls[0].text.trim()),
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );

    if (savedName != null && savedName.isNotEmpty) {
      await vm.updateProfile(vm.profile.copyWith(adSoyad: savedName));
    }
  }

  void _openPreAuditScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PreAuditScreen(viewModel: widget.viewModel),
      ),
    );
  }

  /// Rapor 5 Bölüm 1.3.2: Dışa aktarım öncesi akıllı hatırlatma penceresi.
  /// Kullanıcıyı engellemez; "Önce Denetle" seçilirse denetçiyi açar,
  /// "Doğrudan İndir" seçilirse dışa aktarıma devam eder.
  Future<bool> _promptPreAuditBeforeExport({required bool isPdf}) async {
    final isTr = widget.viewModel.strings.isTr;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('export_pre_audit_prompt_dialog'),
        title: Row(
          children: [
            const Icon(
              Icons.fact_check_rounded,
              color: AppTheme.primaryBlue,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isTr ? 'Defter Denetçisi' : 'Pre-Audit Check',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Text(
          isTr
              ? (isPdf
                  ? 'Çıktı almadan önce defterini kontrolden geçirmek ister misin?'
                  : 'Excel çıktısı almadan önce defterini kontrolden geçirmek ister misin?')
              : 'Would you like to run a Pre-Audit check on your logbook before exporting?',
        ),
        actions: [
          TextButton(
            key: const Key('pre_audit_prompt_direct_btn'),
            onPressed: () => Navigator.of(ctx).pop('direct'),
            child: Text(isTr ? 'Doğrudan İndir' : 'Download Directly'),
          ),
          ElevatedButton.icon(
            key: const Key('pre_audit_prompt_inspect_btn'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(130, 44)),
            onPressed: () => Navigator.of(ctx).pop('audit'),
            icon: const Icon(Icons.fact_check_outlined, size: 18),
            label: Text(isTr ? 'Önce Denetle' : 'Run Audit First'),
          ),
        ],
      ),
    );

    if (choice == 'audit') {
      if (mounted) {
        _openPreAuditScreen();
      }
      return false;
    }
    return choice == 'direct';
  }

  Future<void> _handleExportPdf() async {
    if (_isGenerating) return;
    final proceed = await _promptPreAuditBeforeExport(isPdf: true);
    if (!proceed || !mounted) return;
    await _ensureNamePromptBeforeFirstExcel();
    if (!mounted) return;
    setState(() => _isGenerating = true);

    try {
      final result = await widget.viewModel.generatePdfOutput(
        includeExtraTasks: _includeExtraTasks,
      );
      final dir = await getApplicationDocumentsDirectory();
      final savedFile =
          await widget.viewModel.pdfService.saveToFile(result, dir);

      if (mounted) {
        setState(() {
          _lastExportedPath = savedFile.path;
          _lastExportedFileName = result.fileName;
        });
      }

      try {
        if (mounted) {
          await shareSafely(
            context: context,
            files: [XFile(savedFile.path)],
            title: result.fileName,
            text:
                'SHGM B1.1 Temel Bakım Deneyimi Kayıt Defteri (${result.fileName})\n\nBaskı notu: PDF "gerçek boyut" (%100) ayarıyla A4 yatay basılmalı.',
          );
        }
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF hazırlandı: ${result.fileName}'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PDF oluşturulurken beklenmeyen bir hata oluştu.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  Future<void> _handleExport(ExcelExportMode mode) async {
    if (_isGenerating) return;
    final proceed = await _promptPreAuditBeforeExport(isPdf: false);
    if (!proceed || !mounted) return;
    await _ensureNamePromptBeforeFirstExcel();
    if (!mounted) return;
    setState(() => _isGenerating = true);

    try {
      final result = await widget.viewModel.generateExcelOutput(
        mode,
        includeExtraTasks: _includeExtraTasks,
      );
      final dir = await getApplicationDocumentsDirectory();
      final savedFile =
          await widget.viewModel.excelService.saveToFile(result, dir);

      if (mounted) {
        setState(() {
          _lastExportedPath = savedFile.path;
          _lastExportedFileName = result.fileName;
        });
      }

      try {
        if (mounted) {
          await shareSafely(
            context: context,
            files: [XFile(savedFile.path)],
            title: result.fileName,
            text: 'SHGM B1.1 Kayıt Defteri (${result.fileName})',
          );
        }
      } catch (_) {
        // On desktop or test environments where share sheet might not open,
        // the saved file notification is shown below.
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Excel hazırlandı: ${result.fileName}'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Excel oluşturulurken beklenmeyen bir hata oluştu.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final progress = vm.progress;
    final catalogCode = vm.activeLogbook?.catalog ?? 'B1';
    final isB1 = catalogCode.toUpperCase().startsWith('B1');
    final completed = progress?.completedTasks ?? 0;
    final total = progress?.totalTasks ?? (isB1 ? 465 : 441);
    final pct = progress?.percentage ?? 0;
    final extraCount = progress?.extraTasksCount ?? 0;
    final missingFields = vm.missingCoverFields;
    final hasAnyActiveWork = completed > 0 || extraCount > 0;
    final auditReport = vm.runPreAuditCheck();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Summary Header Card (Section 8.10: `B1 · 234 / 465 iş · %53 · 8 ek iş`)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Defter Özeti',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.grey,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$catalogCode · $completed / $total iş · %$pct · $extraCount ek iş',
                        key: const Key('export_summary_text'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Rapor 5 Bölüm 1.3.1: Başvuru Öncesi "Defter Denetçisi (Pre-Audit)" Kartı
              Card(
                key: const Key('export_pre_audit_card'),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: (auditReport.isReadyForSubmission
                                      ? AppTheme.activeGreen
                                      : AppTheme.warningAmber)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              auditReport.isReadyForSubmission
                                  ? Icons.verified_rounded
                                  : Icons.fact_check_rounded,
                              color: auditReport.isReadyForSubmission
                                  ? AppTheme.activeGreen
                                  : AppTheme.warningAmber,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  auditReport.summaryHeadline,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  auditReport.summaryDetail,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        key: const Key('export_open_pre_audit_btn'),
                        onPressed: _openPreAuditScreen,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: auditReport.isReadyForSubmission
                              ? AppTheme.activeGreen
                              : AppTheme.primaryBlue,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        icon: const Icon(Icons.fact_check_outlined),
                        label: const Text(
                          'Defteri Denetle (Pre-Audit)',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Missing cover fields warning (Only for legacy/B2 with custom cover page)
              if (!isB1 && missingFields.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade700),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.amber.shade900,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Kapakta boş kalacak alanlar: ${missingFields.join(", ")}.',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          key: const Key('fill_in_settings_btn'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => SettingsScreen(viewModel: vm),
                              ),
                            );
                          },
                          icon: const Icon(Icons.settings_outlined, size: 18),
                          label: const Text('Ayarlar\'da doldur'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Ek işleri dahil et switch if extraCount > 0
              if (extraCount > 0) ...[
                Card(
                  child: SwitchListTile(
                    key: const Key('include_extra_tasks_switch'),
                    value: _includeExtraTasks,
                    onChanged: (val) =>
                        setState(() => _includeExtraTasks = val),
                    secondary: const Icon(
                      Icons.post_add_rounded,
                      color: AppTheme.primaryBlue,
                    ),
                    title: Text('Ek işleri dahil et ($extraCount ek iş)'),
                    subtitle:
                        const Text('Çıktının sonuna ek iş sayfaları eklenir'),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Primary Button: Deftere Dönüştür (Section 5.3: PDF varsayılan, Excel ikinci seçenek)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isB1) ...[
                        ElevatedButton.icon(
                          key: const Key('export_full_logbook_pdf_btn'),
                          onPressed: _isGenerating ? null : _handleExportPdf,
                          icon: _isGenerating
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.picture_as_pdf_rounded),
                          label: const Text(
                            'Deftere Dönüştür (PDF - Resmi Çıktı)',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Orijinal 27 sayfalık B1.1 defterinin üzerine birebir doldurulmuş resmi PDF çıktısı üretir.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          key: const Key('export_full_logbook_btn'),
                          onPressed: _isGenerating
                              ? null
                              : () =>
                                  _handleExport(ExcelExportMode.fullLogbook),
                          icon: const Icon(Icons.table_view_rounded),
                          label: const Text('Excel Olarak İndir (Yol B)'),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color:
                                AppTheme.primaryBlue.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color:
                                  AppTheme.primaryBlue.withValues(alpha: 0.2),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.print_outlined,
                                size: 18,
                                color: AppTheme.primaryBlue,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Baskı notu: PDF "gerçek boyut" (%100) ayarıyla A4 yatay basılmalı.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        ElevatedButton.icon(
                          key: const Key('export_full_logbook_btn'),
                          onPressed: _isGenerating
                              ? null
                              : () =>
                                  _handleExport(ExcelExportMode.fullLogbook),
                          icon: _isGenerating
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.menu_book_rounded),
                          label: const Text('Deftere Dönüştür'),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Kapak, tüm chapter iş listesi ve ek işleri içeren tam OJT Record Form Excel dosyasını üretir.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Secondary Button: Yapılan İşleri İndir (Section 8.10 / Section 5.3)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton.icon(
                        key: const Key('export_completed_only_btn'),
                        onPressed: (!hasAnyActiveWork || _isGenerating)
                            ? null
                            : () =>
                                _handleExport(ExcelExportMode.completedOnly),
                        icon: const Icon(Icons.download_done_rounded),
                        label: const Text('Yapılan İşleri İndir (Excel)'),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        hasAnyActiveWork
                            ? 'Yalnızca aktif kaydı bulunan chapter ve işleri, orijinal iş numaralarını koruyarak Excel olarak indirir.'
                            : 'Bu çıktıyı alabilmek için en az bir aktif kayıt eklemelisin.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_lastExportedPath != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.check_circle_rounded,
                      color: AppTheme.activeGreen,
                    ),
                    title: Text(
                      _lastExportedFileName ?? 'Excel Dosyası Hazır',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      _lastExportedPath!,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Fixed bottom note (Section 8.10: "Ekranın altında sabit not: 'İmza ve kaşeler çıktı alındıktan sonra elle atılır.'")
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            border: Border(
              top: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
            ),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.draw_outlined, size: 18, color: Colors.grey),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'İmza ve kaşeler çıktı alındıktan sonra elle atılır.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/services/excel_import_service.dart';
import '../../../domain/models/progress_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';

class ExcelImportReviewScreen extends StatefulWidget {
  final AppViewModel viewModel;
  final ExcelImportSummary summary;

  const ExcelImportReviewScreen({
    super.key,
    required this.viewModel,
    required this.summary,
  });

  @override
  State<ExcelImportReviewScreen> createState() =>
      _ExcelImportReviewScreenState();
}

class _ExcelImportReviewScreenState extends State<ExcelImportReviewScreen> {
  bool _isSaving = false;

  int get _approvedCount => widget.summary.logbookMatches
      .where(
        (m) => m.decision == ExcelMatchDecision.approved && m.selectedTask != null,
      )
      .length;

  Future<void> _openCatalogTaskPicker(ExcelRowImportMatch match) async {
    final allTasks = widget.viewModel.allTasksWithStatus;
    String searchQuery = '';

    final picked = await showModalBottomSheet<TaskWithStatus>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final filtered = searchQuery.trim().isEmpty
              ? allTasks
              : widget.viewModel.searchCatalogTasks(searchQuery);

          return SafeArea(
            child: FractionallySizedBox(
              heightFactor: 0.85,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.viewModel.strings.isTr
                          ? 'Logbook Katalog İşi Seç'
                          : 'Select Logbook Catalog Task',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Excel: "${match.row.taskDescription}"',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('excel_catalog_picker_search_input'),
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: widget.viewModel.strings.isTr
                            ? 'ATA kodu veya iş tanımı ara (örn. Main Wheel)...'
                            : 'Search ATA or task description...',
                        prefixIcon: const Icon(Icons.search_rounded),
                      ),
                      onChanged: (val) =>
                          setSheetState(() => searchQuery = val),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final tws = filtered[idx];
                          final isSelected =
                              match.selectedTask?.task.id == tws.task.id;
                          return ListTile(
                            dense: true,
                            selected: isSelected,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor:
                                  AppTheme.primaryBlue.withValues(alpha: 0.14),
                              child: Text(
                                tws.chapter.ataNo,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.primaryBlue,
                                ),
                              ),
                            ),
                            title: Text(
                              tws.task.aciklama,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            subtitle: Text(
                              'ATA ${tws.chapter.ataNo} (${tws.chapter.ad}) · İş #${tws.task.no}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppTheme.activeGreen,
                                  )
                                : null,
                            onTap: () => Navigator.of(ctx).pop(tws),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (picked != null && mounted) {
      setState(() {
        match.selectedTask = picked;
        match.decision = ExcelMatchDecision.approved;
      });
    }
  }

  Future<void> _openCompleteMissingFieldsDialog(
    ExcelRowImportMatch match,
  ) async {
    final row = match.row;
    var selectedDate = row.parsedDate ?? DateTime.now();

    final updatedRow = await showDialog<ExcelImportedRow>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        count: 5,
        initialTexts: [
          row.location,
          row.acType,
          row.registration,
          row.recordRef,
          row.supervisor,
        ],
        builder: (ctx, ctrls) {
          final locCtrl = ctrls[0];
          final acCtrl = ctrls[1];
          final regCtrl = ctrls[2];
          final refCtrl = ctrls[3];
          final supCtrl = ctrls[4];
          return StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
              title: Text(
                widget.viewModel.strings.isTr
                    ? 'Satır #${row.rowNumber} Eksik Alanları Tamamla'
                    : 'Complete Missing Fields (Row #${row.rowNumber})',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(1990),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null && ctx.mounted) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Tarih (Date) *',
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(DateFormatter.toUiDate(selectedDate)),
                            const Icon(Icons.calendar_today_outlined, size: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: locCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'İstasyon (Location - Örn: IST) *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: acCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Uçak Tipi (A/C Type - Örn: A320) *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: regCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Tescil (Registration - Örn: TC-JNA) *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: refCtrl,
                      decoration: const InputDecoration(
                        labelText: 'İş Emri / Kayıt Ref (Record Reference)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: supCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Onaylayıcı (Supervisor) *',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(widget.viewModel.strings.cancelBtn),
                ),
                ElevatedButton(
                  key: const Key('excel_complete_fields_save_btn'),
                  onPressed: () {
                    Navigator.of(ctx).pop(
                      row.copyWith(
                        parsedDate: selectedDate,
                        rawDate: DateFormatter.toUiDate(selectedDate),
                        location: locCtrl.text.trim().toUpperCase(),
                        acType: acCtrl.text.trim().toUpperCase(),
                        registration: regCtrl.text.trim().toUpperCase(),
                        recordRef: refCtrl.text.trim(),
                        supervisor: supCtrl.text.trim(),
                      ),
                    );
                  },
                  child: Text(widget.viewModel.strings.saveBtn),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (updatedRow != null && mounted) {
      setState(() {
        match.row = updatedRow;
      });
    }
  }

  Future<void> _submitApprovedMatches() async {
    if (_isSaving) return;
    final approved = widget.summary.logbookMatches
        .where(
          (m) =>
              m.decision == ExcelMatchDecision.approved &&
              m.selectedTask != null,
        )
        .toList();

    if (approved.isEmpty) {
      Navigator.of(context).pop(0);
      return;
    }

    final incompleteApproved =
        approved.where((m) => m.row.missingLogbookFields.isNotEmpty).toList();
    if (incompleteApproved.isNotEmpty) {
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Eksik Logbook Alanları Uyarısı'),
          content: Text(
            'Onayladığınız ${incompleteApproved.length} kayıtta Logbook formatı için gerekli bazı alanlar (Tarih, Location, A/C Type, Registration veya Supervisor) eksik.\n\n'
            'Örnek: Satır #${incompleteApproved.first.row.rowNumber} (${incompleteApproved.first.row.missingLogbookFields.join(", ")}).\n\n'
            'Eksik alanları tamamlamak mı yoksa mevcut haliyle kaydetmek mi istersiniz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('edit'),
              child: const Text('Geri Dön ve Tamamla'),
            ),
            ElevatedButton(
              key: const Key('excel_import_proceed_with_missing_btn'),
              onPressed: () => Navigator.of(ctx).pop('proceed'),
              child: const Text('Yine de Kaydet'),
            ),
          ],
        ),
      );
      if (action != 'proceed') {
        if (action == 'edit' && mounted) {
          await _openCompleteMissingFieldsDialog(incompleteApproved.first);
        }
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      final savedCount =
          await widget.viewModel.applyApprovedExcelLogbookMatches(approved);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$savedCount iş Logbook katalog görevlerine başarıyla kaydedildi.',
          ),
        ),
      );
      Navigator.of(context).pop(savedCount);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = widget.summary;
    final missingRows = summary.rowsWithMissingFields;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Excel İçe Aktarma & Eşleşme Onayı'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        itemCount: summary.logbookMatches.length + 1,
        itemBuilder: (context, idx) {
          if (idx == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FAZ A ÖZET KARTI (Rapor 4 Böl. 2.1: Üstteki genel "Eksik Veri Raporu" kaldırıldı)
                Card(
                  key: const Key('excel_import_phase_a_summary_card'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.activeGreen.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.check_circle_outline_rounded,
                            color: AppTheme.activeGreen,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Faz A: ${summary.totalImportedCount} İş Experience Bölümüne Eklendi',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                missingRows.isEmpty
                                    ? 'Tüm satırlardaki alanlar eksiksiz okundu.'
                                    : '${missingRows.length} satırdaki eksikler aşağıda satır bazında işaretlendi.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // FAZ B BAŞLIĞI: Logbook Eşleşme Onayı
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Faz B: Logbook Eşleşme Onayı',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${summary.matchedRowCount} eşleşme · $_approvedCount seçili',
                          style: theme.textTheme.bodySmall,
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 34),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            setState(() {
                              for (final m in summary.logbookMatches) {
                                if (m.selectedTask != null) {
                                  m.decision = ExcelMatchDecision.approved;
                                }
                              }
                            });
                          },
                          child: const Text('Tümünü Seç'),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 34),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            setState(() {
                              for (final m in summary.logbookMatches) {
                                m.decision = ExcelMatchDecision.skipped;
                              }
                            });
                          },
                          child: const Text('Tümünü Kaldır'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            );
          }
          return _buildMatchReviewCard(theme, summary.logbookMatches[idx - 1]);
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(0),
                child: const Text(
                  'Yazmadan\nKapat',
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  key: const Key('excel_import_apply_logbook_btn'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 48),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: _isSaving ? null : _submitApprovedMatches,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.playlist_add_check_rounded, size: 18),
                  label: Text(
                    'Onaylananları Logbook\'a Yaz ($_approvedCount)',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMatchReviewCard(ThemeData theme, ExcelRowImportMatch match) {
    final row = match.row;
    final selected = match.selectedTask;
    final isApproved =
        match.decision == ExcelMatchDecision.approved && selected != null;
    final isSkipped = match.decision == ExcelMatchDecision.skipped;
    final missingLogbook = row.missingLogbookFields;

    return Card(
      key: Key('excel_match_card_${row.rowNumber}'),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isApproved
              ? AppTheme.activeGreen.withValues(alpha: 0.6)
              : (isSkipped
                  ? Colors.grey.withValues(alpha: 0.3)
                  : AppTheme.primaryBlue.withValues(alpha: 0.4)),
          width: isApproved ? 1.8 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Üst satır: Seçim Kutusu (Checkbox/Tik) + Excel Satır No + Ham İş Tanımı
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Checkbox(
                  key: Key('excel_match_checkbox_${row.rowNumber}'),
                  activeColor: AppTheme.activeGreen,
                  visualDensity: VisualDensity.compact,
                  value: isApproved,
                  onChanged: (checked) {
                    if (checked == true) {
                      if (match.selectedTask == null) {
                        _openCatalogTaskPicker(match);
                      } else {
                        setState(() {
                          match.decision = ExcelMatchDecision.approved;
                        });
                      }
                    } else {
                      setState(() {
                        match.decision = ExcelMatchDecision.skipped;
                      });
                    }
                  },
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Satır #${row.rowNumber}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    row.taskDescription.isEmpty
                        ? '(Açıklama yok)'
                        : row.taskDescription,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Excel satır detayları
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (row.ataCode.isNotEmpty) _metaChip('ATA ${row.ataCode}'),
                if (row.parsedDate != null)
                  _metaChip(DateFormatter.toUiDate(row.parsedDate!))
                else if (row.rawDate.isNotEmpty)
                  _metaChip(row.rawDate),
                if (row.location.isNotEmpty) _metaChip(row.location),
                if (row.acType.isNotEmpty) _metaChip(row.acType),
                if (row.registration.isNotEmpty) _metaChip(row.registration),
                if (row.recordRef.isNotEmpty) _metaChip('Ref: ${row.recordRef}'),
                if (row.supervisor.isNotEmpty)
                  _metaChip('Onay: ${row.supervisor}'),
              ],
            ),

            // Eksik Logbook alanı uyarısı + Tamamla butonu
            if (missingLogbook.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.errorRed.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.errorRed.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AppTheme.errorRed,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Eksik: ${missingLogbook.join(", ")}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.errorRed,
                        ),
                      ),
                    ),
                    TextButton(
                      key: Key('excel_row_complete_fields_${row.rowNumber}'),
                      onPressed: () => _openCompleteMissingFieldsDialog(match),
                      child: const Text('Tamamla'),
                    ),
                  ],
                ),
              ),
            ],

            const Divider(height: 20),

            // Eşleşen Logbook Katalog İşi Gösterimi
            Row(
              children: [
                const Icon(
                  Icons.compare_arrows_rounded,
                  size: 18,
                  color: AppTheme.primaryBlue,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Eşleşen Logbook Katalog İşi:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (selected != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.activeGreen.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.activeGreen.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ATA ${selected.chapter.ataNo} · İş #${selected.task.no}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.activeGreen,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selected.task.aciklama,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Otomatik katalog eşleşmesi bulunamadı. "Farklı İş Seç" ile katalogdan seçebilirsiniz.',
                  style: TextStyle(fontSize: 12.5),
                ),
              ),

            // Çoklu eşleşme adayları varsa hızlı seçim çipleri
            if (match.candidates.length > 1) ...[
              const SizedBox(height: 8),
              Text(
                'Diğer Benzer Katalog Adayları (${match.candidates.length}):',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 4),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final cand in match.candidates)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            'ATA ${cand.taskWithStatus.chapter.ataNo} #${cand.taskWithStatus.task.no}: '
                            '${cand.taskWithStatus.task.aciklama.length > 34 ? "${cand.taskWithStatus.task.aciklama.substring(0, 34)}…" : cand.taskWithStatus.task.aciklama} '
                            '(%${cand.scorePercent})',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected:
                              selected?.task.id == cand.taskWithStatus.task.id,
                          onSelected: (_) {
                            setState(() {
                              match.selectedTask = cand.taskWithStatus;
                              match.decision = ExcelMatchDecision.approved;
                            });
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 10),

            // Durum etiketi + Farklı İş Seç aksiyonu
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isApproved
                        ? AppTheme.activeGreen.withValues(alpha: 0.12)
                        : Colors.grey.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isApproved ? 'Logbook\'a yazılacak' : 'Atlanacak',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isApproved
                          ? AppTheme.activeGreen
                          : Colors.grey.shade700,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  key: Key('excel_match_pick_task_${row.rowNumber}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => _openCatalogTaskPicker(match),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text(
                    'Farklı İş Seç',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
      ),
    );
  }
}

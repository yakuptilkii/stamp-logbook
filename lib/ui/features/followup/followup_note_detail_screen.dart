import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/share_helper.dart';
import '../../../data/services/pdf_export_service.dart';
import '../../../domain/models/followup_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import 'followup_note_form_screen.dart';
import 'quick_note_form_screen.dart';

class FollowUpNoteDetailScreen extends StatefulWidget {
  final AppViewModel viewModel;
  final String noteId;

  const FollowUpNoteDetailScreen({
    super.key,
    required this.viewModel,
    required this.noteId,
  });

  @override
  State<FollowUpNoteDetailScreen> createState() =>
      _FollowUpNoteDetailScreenState();
}

class _FollowUpNoteDetailScreenState extends State<FollowUpNoteDetailScreen> {
  FollowUpNoteModel? _resolveNote() {
    try {
      return widget.viewModel.followUpNotes
          .firstWhere((n) => n.id == widget.noteId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _addTimelineUpdateDialog(FollowUpNoteModel note) async {
    final s = widget.viewModel.strings;
    FollowUpStatus? newStatus;

    final confirmedText = await showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        builder: (ctx, ctrls) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: Text(s.followUpAddUpdateBtn),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('followup_timeline_text_input'),
                  controller: ctrls[0],
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: s.followUpTimelineHint,
                  ),
                ),
                if (note.type == FollowUpNoteType.fault) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<FollowUpStatus?>(
                    initialValue: newStatus,
                    decoration: InputDecoration(
                      labelText: s.followUpStatusLabel,
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('—')),
                      DropdownMenuItem(
                        value: FollowUpStatus.open,
                        child: Text(s.followUpStatusOpen),
                      ),
                      DropdownMenuItem(
                        value: FollowUpStatus.watching,
                        child: Text(s.followUpStatusWatching),
                      ),
                      DropdownMenuItem(
                        value: FollowUpStatus.resolved,
                        child: Text(s.followUpStatusResolved),
                      ),
                    ],
                    onChanged: (v) => setDialogState(() => newStatus = v),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(s.cancelBtn),
              ),
              ElevatedButton(
                key: const Key('followup_timeline_confirm_btn'),
                style:
                    ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
                onPressed: () => Navigator.of(ctx).pop(ctrls[0].text.trim()),
                child: Text(s.saveBtn),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmedText != null && confirmedText.isNotEmpty) {
      await widget.viewModel.addFollowUpTimelineUpdate(
        noteId: note.id,
        text: confirmedText,
        newStatus: newStatus,
      );
    }
  }

  Future<void> _showExportShareDialog(FollowUpNoteModel note) async {
    final vm = widget.viewModel;
    final s = vm.strings;
    final shareOrigin = computeShareOrigin(context);
    var hideRegs = false;

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(s.followUpExportBtn),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CheckboxListTile(
                key: const Key('followup_export_hide_regs_checkbox'),
                contentPadding: EdgeInsets.zero,
                value: hideRegs,
                onChanged: (v) => setDialogState(() => hideRegs = v ?? false),
                title: Text(
                  s.followUpHideRegistrations,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(s.followUpHideRegistrationsSub),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.cancelBtn),
            ),
            OutlinedButton(
              key: const Key('followup_export_text_btn'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(110, 42)),
              onPressed: () => Navigator.of(ctx).pop('text'),
              child: Text(s.followUpShareTextBtn),
            ),
            ElevatedButton(
              key: const Key('followup_export_pdf_btn'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
              onPressed: () => Navigator.of(ctx).pop('pdf'),
              child: Text(s.followUpExportSinglePdfBtn),
            ),
          ],
        ),
      ),
    );

    if (action == null || !mounted) return;
    if (action == 'text') {
      final text = PdfExportService.formatFollowUpNoteText(
        note,
        hideRegistrations: hideRegs,
      );
      try {
        await shareSafely(
          sharePositionOrigin: shareOrigin,
          text: text,
        );
      } catch (_) {}
    } else if (action == 'pdf') {
      final res = await vm.pdfService.exportFollowUpNotePdf(
        note: note,
        hideRegistrations: hideRegs,
      );
      final tempDir = await getTemporaryDirectory();
      final outFile = File('${tempDir.path}/${res.fileName}');
      await outFile.writeAsBytes(res.bytes);
      try {
        await shareSafely(
          sharePositionOrigin: shareOrigin,
          files: [XFile(outFile.path)],
        );
      } catch (_) {}
    }
  }

  Future<void> _confirmAndDelete(FollowUpNoteModel note) async {
    final vm = widget.viewModel;
    final s = vm.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.followUpDeleteConfirmTitle),
        content: Text(s.followUpDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancelBtn),
          ),
          ElevatedButton(
            key: const Key('followup_confirm_delete_btn'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              minimumSize: const Size(100, 42),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.deleteBtn),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final snap = await vm.deleteFollowUpNote(note.id);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (snap != null) {
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: Text('${s.followUpDeletedSnack}: ${note.title}'),
          action: SnackBarAction(
            label: s.undoBtn,
            onPressed: () {
              vm.undoDeleteFollowUpNote(snap);
            },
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
        final note = _resolveNote();
        final vm = widget.viewModel;
        final s = vm.strings;
        final theme = Theme.of(context);

        if (note == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Not bulunamadı')),
          );
        }

        if (vm.isSimpleQuickNote(note)) {
          return _buildQuickNoteDetailScaffold(context, theme, vm, s, note);
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(
              note.ataChapter.isNotEmpty
                  ? 'ATA ${note.ataChapter}'
                  : s.moduleFollowUpTitle,
            ),
            actions: [
              IconButton(
                key: const Key('followup_detail_pin_btn'),
                icon: Icon(
                  note.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                  color: note.pinned ? AppTheme.followUpLightAmber : Colors.white,
                ),
                onPressed: () => vm.toggleFollowUpPin(note.id),
              ),
              IconButton(
                key: const Key('followup_detail_share_btn'),
                icon: const Icon(Icons.ios_share_rounded),
                tooltip: s.followUpExportBtn,
                onPressed: () => _showExportShareDialog(note),
              ),
              IconButton(
                key: const Key('followup_detail_edit_btn'),
                icon: const Icon(Icons.edit_outlined),
                tooltip: s.editBtn,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => FollowUpNoteFormScreen(
                        viewModel: vm,
                        existingNote: note,
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                key: const Key('followup_detail_delete_btn'),
                icon: const Icon(Icons.delete_outline),
                tooltip: s.deleteBtn,
                onPressed: () => _confirmAndDelete(note),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Üst bilgi kartı
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildTypeChip(note.type, s),
                          const SizedBox(width: 8),
                          if (note.type == FollowUpNoteType.fault)
                            _buildStatusChip(note, vm, s),
                          const Spacer(),
                          Text(
                            DateFormatter.toUiDate(note.occurredDate),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        note.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (note.faultMessage.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.followUpAmber.withValues(
                              alpha: 0.14,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            note.faultMessage,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w800,
                              color: AppTheme.followUpAmber,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (note.ataChapter.isNotEmpty)
                            _metaChip('ATA ${note.ataChapter}'),
                          if (note.aircraftType.isNotEmpty)
                            _metaChip(note.aircraftType),
                          if (note.registration.isNotEmpty)
                            _metaChip(note.registration),
                          if (note.station.isNotEmpty) _metaChip(note.station),
                          if (note.followUpDate != null)
                            _metaChip(
                              '${s.followUpDateLabel}: ${DateFormatter.toUiDate(note.followUpDate!)}',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Belirti / Neden / Çözüm
              if (note.symptom.isNotEmpty)
                _buildSectionCard(theme, s.followUpSymptomLabel, note.symptom),
              if (note.cause.isNotEmpty)
                _buildSectionCard(theme, s.followUpCauseLabel, note.cause),
              if (note.solution.isNotEmpty)
                _buildSectionCard(
                  theme,
                  s.followUpSolutionLabel,
                  note.solution,
                  accent: AppTheme.activeGreen,
                ),

              // Referanslar ve Parçalar
              if (note.references.isNotEmpty)
                _buildSectionCard(
                  theme,
                  s.followUpReferencesLabel,
                  note.references.map((r) => r.displayLabel).join(' · '),
                ),
              if (note.parts.isNotEmpty)
                _buildSectionCard(
                  theme,
                  s.followUpPartsLabel,
                  note.parts
                      .map(
                        (p) =>
                            '${p.action == FollowUpPartAction.removed ? s.followUpPartRemoved : s.followUpPartInstalled}: P/N ${p.pn}${p.snOff.isNotEmpty ? ' (S/N Off: ${p.snOff})' : ''}${p.snOn.isNotEmpty ? ' (S/N On: ${p.snOn})' : ''}',
                      )
                      .join('\n'),
                ),

              // Etiketler
              if (note.tags.isNotEmpty) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: note.tags
                          .map((t) => Chip(label: Text(t)))
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Bağlı Kayıtlar
              if (note.links.isNotEmpty) ...[
                Card(
                  key: const Key('followup_links_section'),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.followUpLinksLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final link in note.links)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: const Icon(
                              Icons.link_rounded,
                              color: AppTheme.primaryBlue,
                            ),
                            title: Text(
                              link.targetLabel.isNotEmpty
                                  ? link.targetLabel
                                  : link.targetId,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Zaman Çizelgesi (Güncellemeler)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.followUpTimelineTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          TextButton.icon(
                            key: const Key('followup_add_timeline_btn'),
                            onPressed: () => _addTimelineUpdateDialog(note),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: Text(s.followUpAddUpdateBtn),
                          ),
                        ],
                      ),
                      if (note.timeline.isEmpty)
                        Text(
                          '—',
                          style: theme.textTheme.bodySmall,
                        )
                      else
                        for (final ev in note.timeline)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: AppTheme.followUpAmber,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        DateFormatter.toUiDate(ev.createdAt),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      Text(ev.text),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickNoteDetailScaffold(
    BuildContext context,
    ThemeData theme,
    AppViewModel vm,
    AppStrings s,
    FollowUpNoteModel note,
  ) {
    final isTr = s.isTr;
    final baseCode = note.ataBaseCode.isNotEmpty
        ? note.ataBaseCode.padLeft(2, '0')
        : '';
    final chapterMatch = baseCode.isEmpty
        ? null
        : vm.ataChapters.where((c) => c.ataCode == baseCode).firstOrNull;
    final chapterDisplay = note.ataChapter.trim().isEmpty
        ? (isTr ? 'Genel (Chapter Seçilmedi)' : 'General')
        : (chapterMatch != null
            ? 'ATA $baseCode - ${chapterMatch.title}'
            : 'ATA ${note.ataChapter}');
    final noteBody = note.solution.trim().isNotEmpty
        ? note.solution.trim()
        : note.symptom.trim();

    void openQuickEdit() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => QuickNoteFormScreen(
            viewModel: vm,
            existingNote: note,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isTr ? 'Hızlı Not' : 'Quick Note'),
        actions: [
          IconButton(
            key: const Key('followup_detail_pin_btn'),
            icon: Icon(
              note.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: note.pinned ? AppTheme.followUpLightAmber : Colors.white,
            ),
            onPressed: () => vm.toggleFollowUpPin(note.id),
          ),
          IconButton(
            key: const Key('followup_detail_share_btn'),
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: s.followUpExportBtn,
            onPressed: () => _showExportShareDialog(note),
          ),
          IconButton(
            key: const Key('followup_detail_edit_btn'),
            icon: const Icon(Icons.edit_outlined),
            tooltip: s.editBtn,
            onPressed: openQuickEdit,
          ),
          IconButton(
            key: const Key('followup_detail_delete_btn'),
            icon: const Icon(Icons.delete_outline),
            tooltip: s.deleteBtn,
            onPressed: () => _confirmAndDelete(note),
          ),
        ],
      ),
      body: ListView(
        key: const Key('quick_note_detail_view'),
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Chapter (+ varsa Uçak Tescili rozeti)
          Card(
            key: const Key('quick_note_detail_chapter'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Chapter',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.followUpAmber,
                        ),
                      ),
                      if (note.registration.trim().isNotEmpty) ...[
                        const Spacer(),
                        Container(
                          key: const Key('quick_note_detail_registration_badge'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppTheme.primaryBlue.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.flight_rounded,
                                size: 13,
                                color: AppTheme.primaryBlue,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                note.registration.trim().toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primaryBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    chapterDisplay,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 2. Alt Başlık
          Card(
            key: const Key('quick_note_detail_subtitle'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isTr ? 'Alt Başlık' : 'Subtitle',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.followUpAmber,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    note.title.isEmpty ? '—' : note.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 3. Notun Kendisi
          Card(
            key: const Key('quick_note_detail_body'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isTr ? 'Notun Kendisi' : 'Note',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.followUpAmber,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    noteBody.isEmpty ? '—' : noteBody,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          ElevatedButton.icon(
            key: const Key('quick_note_detail_inline_edit_btn'),
            onPressed: openQuickEdit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.followUpAmber,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 48),
            ),
            icon: const Icon(Icons.edit_outlined),
            label: Text(
              s.editBtn,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(FollowUpNoteType type, AppStrings s) {
    final label = switch (type) {
      FollowUpNoteType.fault => s.followUpTypeFault,
      FollowUpNoteType.tip => s.followUpTypeTip,
      FollowUpNoteType.procedure => s.followUpTypeProcedure,
      FollowUpNoteType.info => s.followUpTypeInfo,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primaryBlue.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AppTheme.primaryBlue,
        ),
      ),
    );
  }

  Widget _buildStatusChip(
    FollowUpNoteModel note,
    AppViewModel vm,
    AppStrings s,
  ) {
    final (label, color) = switch (note.status) {
      FollowUpStatus.open => (s.followUpStatusOpen, AppTheme.errorRed),
      FollowUpStatus.watching =>
        (s.followUpStatusWatching, AppTheme.followUpAmber),
      FollowUpStatus.resolved =>
        (s.followUpStatusResolved, AppTheme.activeGreen),
    };
    return InkWell(
      key: const Key('followup_detail_status_chip'),
      onTap: () {
        final next = switch (note.status) {
          FollowUpStatus.open => FollowUpStatus.watching,
          FollowUpStatus.watching => FollowUpStatus.resolved,
          FollowUpStatus.resolved => FollowUpStatus.open,
        };
        vm.changeFollowUpStatus(note.id, next);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _metaChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildSectionCard(
    ThemeData theme,
    String title,
    String body, {
    Color? accent,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accent ?? AppTheme.followUpAmber,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/share_helper.dart';
import '../../../domain/models/followup_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import 'followup_note_detail_screen.dart';
import 'followup_note_form_screen.dart';
import 'quick_note_form_screen.dart';

/// Rapor 5 Bölüm 2.2: Follow-Up (Notlar, Arızalar ve Ara sekmelerinde) hızlı
/// Uçak Hafızası (Tail Memory / Tescil Filtresi) şeridi.
class TailMemoryFilterBar extends StatelessWidget {
  final AppViewModel viewModel;

  const TailMemoryFilterBar({super.key, required this.viewModel});

  Future<void> _promptCustomTailDialog(BuildContext context) async {
    final vm = viewModel;
    final isTr = vm.strings.isTr;
    final entered = await showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        initialTexts: [vm.selectedTailMemoryRegistration],
        builder: (ctx, ctrls) => AlertDialog(
          title: Text(
            isTr ? 'Uçak Hafızası (Tescil Seç)' : 'Tail Memory (Select Tail)',
          ),
          content: TextField(
            key: const Key('followup_tail_memory_dialog_input'),
            controller: ctrls[0],
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Registration',
              hintText: 'TC-JNA',
              prefixIcon: Icon(Icons.flight_rounded),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(vm.strings.cancelBtn),
            ),
            ElevatedButton(
              key: const Key('followup_tail_memory_dialog_confirm'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
              onPressed: () =>
                  Navigator.of(ctx).pop(ctrls[0].text.trim().toUpperCase()),
              child: Text(isTr ? 'Uygula' : 'Apply'),
            ),
          ],
        ),
      ),
    );
    if (entered != null) {
      vm.setTailMemoryRegistration(entered);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final isTr = vm.strings.isTr;
    final theme = Theme.of(context);
    final selectedReg = vm.selectedTailMemoryRegistration;
    final regCounts = vm.followUpRegistrationCounts;

    final allRegs = <String>{
      ...vm.availableQuickPickRegistrations,
      ...regCounts.keys,
      if (selectedReg.isNotEmpty) selectedReg,
    }.toList()
      ..sort((a, b) {
        final ca = regCounts[a] ?? 0;
        final cb = regCounts[b] ?? 0;
        if (cb != ca) return cb.compareTo(ca);
        return a.compareTo(b);
      });

    return Container(
      key: const Key('followup_tail_memory_bar'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        border: Border(
          bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.22)),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Icon(
              Icons.flight_rounded,
              size: 17,
              color: AppTheme.primaryBlue,
            ),
            const SizedBox(width: 6),
            Text(
              isTr ? 'Uçak Hafızası:' : 'Tail Memory:',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              key: const Key('followup_tail_chip_all'),
              visualDensity: VisualDensity.compact,
              label: Text(isTr ? 'Tüm Uçaklar' : 'All Aircraft'),
              selected: selectedReg.isEmpty,
              onSelected: (_) => vm.setTailMemoryRegistration(''),
            ),
            for (final reg in allRegs) ...[
              const SizedBox(width: 6),
              ChoiceChip(
                key: Key('followup_tail_chip_$reg'),
                visualDensity: VisualDensity.compact,
                label: Text(
                  (regCounts[reg] ?? 0) > 0
                      ? '$reg (${regCounts[reg]})'
                      : reg,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                selected: selectedReg == reg,
                onSelected: (sel) =>
                    vm.setTailMemoryRegistration(sel ? reg : ''),
              ),
            ],
            const SizedBox(width: 6),
            ActionChip(
              key: const Key('followup_tail_memory_input_btn'),
              visualDensity: VisualDensity.compact,
              avatar: const Icon(Icons.search_rounded, size: 15),
              label: Text(isTr ? 'Tescil Yaz' : 'Type Tail'),
              onPressed: () => _promptCustomTailDialog(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rapor 5 Bölüm 2.2: Seçili tescile (örn. TC-JNA) ait tüm arıza belirtilerini,
/// uygulanan çözümleri ve hızlı notları yeniden eskiye kronolojik akışta gösterir.
class TailMemoryTimelineView extends StatelessWidget {
  final AppViewModel viewModel;
  final String registration;

  const TailMemoryTimelineView({
    super.key,
    required this.viewModel,
    required this.registration,
  });

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final isTr = vm.strings.isTr;
    final theme = Theme.of(context);
    final records = vm.getTailMemoryChronologicalNotes(registration);

    return ListView(
      key: Key('followup_tail_memory_stream_$registration'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppTheme.primaryBlue.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.flight_takeoff_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$registration · ${isTr ? "Uçak Hafızası" : "Tail Memory"}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isTr
                          ? 'Bu uçağa ait ${records.length} geçmiş arıza ve hızlı not kronolojik sırada listeleniyor.'
                          : '${records.length} past fault and quick note record(s) for this aircraft.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              TextButton(
                key: const Key('followup_tail_memory_clear_btn'),
                onPressed: () => vm.setTailMemoryRegistration(''),
                child: Text(isTr ? 'Temizle' : 'Clear'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (records.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.flight_outlined,
                    size: 46,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isTr
                        ? '$registration tescili için henüz kayıtlı arıza veya hızlı not yok.'
                        : 'No fault or quick note records found for $registration yet.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          )
        else
          for (final item in records) ...[
            FollowUpNoteCard(
              note: item,
              viewModel: vm,
              showNoteKindBadge: true,
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

/// Rapor 4 Böl. 1.1: "Notlar" sekmesi YALNIZCA Hızlı Notlar (Chapter bazlı) için ayrılmıştır.
class FollowUpNotesTab extends StatelessWidget {
  final AppViewModel viewModel;

  const FollowUpNotesTab({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final s = vm.strings;
    final theme = Theme.of(context);
    final selectedTail = vm.selectedTailMemoryRegistration;
    final quickChapters = vm.getQuickNotesGroupedByChapter();

    return Column(
      children: [
        TailMemoryFilterBar(viewModel: vm),
        Expanded(
          child: selectedTail.isNotEmpty
              ? TailMemoryTimelineView(
                  viewModel: vm,
                  registration: selectedTail,
                )
              : (quickChapters.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.sticky_note_2_outlined,
                              size: 52,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              s.followUpQuickNotesEmpty,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                      itemCount: quickChapters.length,
                      itemBuilder: (context, idx) {
                        final group = quickChapters[idx];
                        return Card(
                          key: Key('followup_quick_chapter_group_${group.key}'),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.folder_rounded,
                                      size: 18,
                                      color: AppTheme.followUpAmber,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        group.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${group.notes.length}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.followUpAmber,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 14),
                                for (final qn in group.notes)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: FollowUpNoteCard(
                                      note: qn,
                                      viewModel: vm,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    )),
        ),
      ],
    );
  }
}

/// Rapor 4 Böl. 1.1: "Arızalar" sekmesi YALNIZCA Arıza ve Detaylı Takip Kayıtlarını listeler.
class FollowUpFaultsTab extends StatelessWidget {
  final AppViewModel viewModel;

  const FollowUpFaultsTab({super.key, required this.viewModel});

  Map<String, int> _countNonEmpty(
    List<FollowUpNoteModel> notes,
    String Function(FollowUpNoteModel) getter,
  ) {
    final map = <String, int>{};
    for (final n in notes) {
      final v = getter(n).trim();
      if (v.isEmpty) continue;
      map[v] = (map[v] ?? 0) + 1;
    }
    return map;
  }

  Map<String, int> _countTags(List<FollowUpNoteModel> notes) {
    final map = <String, int>{};
    for (final n in notes) {
      for (final t in n.tags) {
        final v = t.trim();
        if (v.isEmpty) continue;
        map[v] = (map[v] ?? 0) + 1;
      }
    }
    return map;
  }

  Future<void> _showMultiSelectSheet({
    required BuildContext context,
    required String title,
    required Map<String, int> counts,
    required Set<String> selectedValues,
    required ValueChanged<Set<String>> onChanged,
  }) async {
    final current = Set<String>.from(selectedValues);
    final entries = counts.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final e in entries)
                          FilterChip(
                            label: Text('${e.key} (${e.value})'),
                            selected: current.contains(e.key),
                            onSelected: (sel) {
                              setSheetState(() {
                                if (sel) {
                                  current.add(e.key);
                                } else {
                                  current.remove(e.key);
                                }
                              });
                              onChanged(Set<String>.from(current));
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSaveFilterDialog(BuildContext context) async {
    final s = viewModel.strings;
    final filterName = await showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        builder: (ctx, ctrls) => AlertDialog(
          title: Text(s.followUpSaveFilterBtn),
          content: TextField(
            key: const Key('followup_save_filter_name_input'),
            controller: ctrls[0],
            decoration: InputDecoration(hintText: s.followUpSaveFilterDialogHint),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.cancelBtn),
            ),
            ElevatedButton(
              key: const Key('followup_save_filter_confirm_btn'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
              onPressed: () => Navigator.of(ctx).pop(ctrls[0].text.trim()),
              child: Text(s.saveBtn),
            ),
          ],
        ),
      ),
    );
    if (filterName != null && filterName.isNotEmpty) {
      await viewModel.saveFollowUpFilterPreset(
        name: filterName,
        filter: viewModel.followUpFilter,
      );
    }
  }

  Future<void> _showExportListDialog(
    BuildContext context,
    List<FollowUpNoteModel> notes,
  ) async {
    final s = viewModel.strings;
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
                key: const Key('followup_list_export_hide_regs'),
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
              key: const Key('followup_list_export_excel_btn'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(110, 42)),
              onPressed: () => Navigator.of(ctx).pop('excel'),
              child: Text(s.followUpExportListExcelBtn),
            ),
            ElevatedButton(
              key: const Key('followup_list_export_pdf_btn'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
              onPressed: () => Navigator.of(ctx).pop('pdf'),
              child: Text(s.followUpExportListPdfBtn),
            ),
          ],
        ),
      ),
    );

    if (action == null) return;
    final shareOrigin =
        context.mounted ? computeShareOrigin(context) : null;
    final tempDir = await getTemporaryDirectory();
    if (action == 'pdf') {
      final res = await viewModel.pdfService.exportFollowUpListPdf(
        notes: notes,
        hideRegistrations: hideRegs,
      );
      final f = File('${tempDir.path}/${res.fileName}');
      await f.writeAsBytes(res.bytes);
      try {
        await shareSafely(
          sharePositionOrigin: shareOrigin,
          files: [XFile(f.path)],
        );
      } catch (_) {}
    } else if (action == 'excel') {
      final res = await viewModel.excelService.exportFollowUpNotesExcel(
        notes: notes,
        hideRegistrations: hideRegs,
      );
      final f = File('${tempDir.path}/${res.fileName}');
      await f.writeAsBytes(res.bytes);
      try {
        await shareSafely(
          sharePositionOrigin: shareOrigin,
          files: [XFile(f.path)],
        );
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final s = vm.strings;
    final theme = Theme.of(context);
    final allFaults = vm.followUpNotes
        .where((n) => !vm.isSimpleQuickNote(n))
        .toList();
    final filtered = vm.filteredFollowUpNotes
        .where((n) => !vm.isSimpleQuickNote(n))
        .toList();
    final filter = vm.followUpFilter;

    final ataCounts = _countNonEmpty(
      allFaults,
      (n) => n.ataChapter.isEmpty ? '' : n.ataChapter.padLeft(2, '0'),
    );
    final acCounts = _countNonEmpty(
      allFaults,
      (n) => n.aircraftType.toUpperCase(),
    );
    final regCounts = _countNonEmpty(
      allFaults,
      (n) => n.registration.toUpperCase(),
    );
    final stCounts = _countNonEmpty(
      allFaults,
      (n) => n.station.toUpperCase(),
    );
    final tagCounts = _countTags(allFaults);

    final selectedTail = vm.selectedTailMemoryRegistration;

    return Column(
      children: [
        TailMemoryFilterBar(viewModel: vm),
        if (selectedTail.isNotEmpty)
          Expanded(
            child: TailMemoryTimelineView(
              viewModel: vm,
              registration: selectedTail,
            ),
          )
        else ...[
        // 1. Kayıtlı filtreler + dinamik filtre çubuğu + sıralama
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            border: Border(
              bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Kayıtlı hızlı filtre şeridi
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ActionChip(
                      key: const Key('followup_preset_open_faults'),
                      avatar: const Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: AppTheme.errorRed,
                      ),
                      label: Text(s.followUpPresetOpenFaults),
                      onPressed: () => vm.updateFollowUpFilter(
                        FollowUpFilterState.openFaults(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ActionChip(
                      key: const Key('followup_preset_due'),
                      avatar: const Icon(
                        Icons.notifications_active_outlined,
                        size: 16,
                        color: AppTheme.followUpAmber,
                      ),
                      label: Text(s.followUpPresetDue),
                      onPressed: () => vm.updateFollowUpFilter(
                        FollowUpFilterState.dueFollowUps(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ActionChip(
                      key: const Key('followup_preset_missing_solution'),
                      avatar: const Icon(
                        Icons.help_outline_rounded,
                        size: 16,
                        color: AppTheme.primaryBlue,
                      ),
                      label: Text(s.followUpPresetMissingSolution),
                      onPressed: () => vm.updateFollowUpFilter(
                        FollowUpFilterState.missingSolution(),
                      ),
                    ),
                    for (final sf in vm.followUpSavedFilters) ...[
                      const SizedBox(width: 8),
                      InputChip(
                        label: Text(sf.name),
                        onPressed: () => vm.updateFollowUpFilter(sf.filter),
                        onDeleted: () =>
                            vm.deleteFollowUpFilterPreset(sf.id),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Çoklu seçim filtre çubuğu (yalnızca arıza kayıtlarındaki değerler gösterilir)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      key: const Key('followup_filter_status_open'),
                      label: Text(s.followUpStatusOpen),
                      selected: filter.statuses.contains(FollowUpStatus.open),
                      onSelected: (sel) {
                        final next = Set<FollowUpStatus>.from(filter.statuses);
                        sel
                            ? next.add(FollowUpStatus.open)
                            : next.remove(FollowUpStatus.open);
                        vm.updateFollowUpFilter(
                          filter.copyWith(statuses: next),
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      key: const Key('followup_filter_status_watching'),
                      label: Text(s.followUpStatusWatching),
                      selected:
                          filter.statuses.contains(FollowUpStatus.watching),
                      onSelected: (sel) {
                        final next = Set<FollowUpStatus>.from(filter.statuses);
                        sel
                            ? next.add(FollowUpStatus.watching)
                            : next.remove(FollowUpStatus.watching);
                        vm.updateFollowUpFilter(
                          filter.copyWith(statuses: next),
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      key: const Key('followup_filter_status_resolved'),
                      label: Text(s.followUpStatusResolved),
                      selected:
                          filter.statuses.contains(FollowUpStatus.resolved),
                      onSelected: (sel) {
                        final next = Set<FollowUpStatus>.from(filter.statuses);
                        sel
                            ? next.add(FollowUpStatus.resolved)
                            : next.remove(FollowUpStatus.resolved);
                        vm.updateFollowUpFilter(
                          filter.copyWith(statuses: next),
                        );
                      },
                    ),
                    if (ataCounts.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      FilterChip(
                        key: const Key('followup_filter_ata_btn'),
                        label: Text(
                          filter.ataChapters.isEmpty
                              ? s.followUpAtaLabel
                              : 'ATA: ${filter.ataChapters.join(",")}',
                        ),
                        selected: filter.ataChapters.isNotEmpty,
                        onSelected: (_) => _showMultiSelectSheet(
                          context: context,
                          title: s.followUpAtaLabel,
                          counts: ataCounts,
                          selectedValues: filter.ataChapters,
                          onChanged: (sel) => vm.updateFollowUpFilter(
                            filter.copyWith(ataChapters: sel),
                          ),
                        ),
                      ),
                    ],
                    if (acCounts.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      FilterChip(
                        key: const Key('followup_filter_ac_btn'),
                        label: Text(
                          filter.aircraftTypes.isEmpty
                              ? s.followUpAircraftTypeLabel
                              : filter.aircraftTypes.join(','),
                        ),
                        selected: filter.aircraftTypes.isNotEmpty,
                        onSelected: (_) => _showMultiSelectSheet(
                          context: context,
                          title: s.followUpAircraftTypeLabel,
                          counts: acCounts,
                          selectedValues: filter.aircraftTypes,
                          onChanged: (sel) => vm.updateFollowUpFilter(
                            filter.copyWith(aircraftTypes: sel),
                          ),
                        ),
                      ),
                    ],
                    if (regCounts.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      FilterChip(
                        label: Text(
                          filter.registrations.isEmpty
                              ? s.followUpRegistrationLabel
                              : filter.registrations.join(','),
                        ),
                        selected: filter.registrations.isNotEmpty,
                        onSelected: (_) => _showMultiSelectSheet(
                          context: context,
                          title: s.followUpRegistrationLabel,
                          counts: regCounts,
                          selectedValues: filter.registrations,
                          onChanged: (sel) => vm.updateFollowUpFilter(
                            filter.copyWith(registrations: sel),
                          ),
                        ),
                      ),
                    ],
                    if (stCounts.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      FilterChip(
                        label: Text(
                          filter.stations.isEmpty
                              ? s.followUpStationLabel
                              : filter.stations.join(','),
                        ),
                        selected: filter.stations.isNotEmpty,
                        onSelected: (_) => _showMultiSelectSheet(
                          context: context,
                          title: s.followUpStationLabel,
                          counts: stCounts,
                          selectedValues: filter.stations,
                          onChanged: (sel) => vm.updateFollowUpFilter(
                            filter.copyWith(stations: sel),
                          ),
                        ),
                      ),
                    ],
                    if (tagCounts.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      FilterChip(
                        label: Text(
                          filter.tags.isEmpty
                              ? s.followUpTagsLabel
                              : filter.tags.join(','),
                        ),
                        selected: filter.tags.isNotEmpty,
                        onSelected: (_) => _showMultiSelectSheet(
                          context: context,
                          title: s.followUpTagsLabel,
                          counts: tagCounts,
                          selectedValues: filter.tags,
                          onChanged: (sel) => vm.updateFollowUpFilter(
                            filter.copyWith(tags: sel),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Alt satır: Sonuç sayısı, Tümünü temizle, Filtreyi kaydet, Sıralama ve Dışa aktar
              Row(
                children: [
                  Text(
                    '${filtered.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.followUpAmber,
                    ),
                  ),
                  if (filter.hasActiveFilters) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      key: const Key('followup_clear_filters_btn'),
                      onPressed: vm.clearFollowUpFilter,
                      child: Text(s.followUpClearAllFilters),
                    ),
                    TextButton(
                      key: const Key('followup_save_filter_btn'),
                      onPressed: () => _showSaveFilterDialog(context),
                      child: Text(s.followUpSaveFilterBtn),
                    ),
                  ],
                  const Spacer(),
                  PopupMenuButton<FollowUpSortOrder>(
                    key: const Key('followup_sort_menu_btn'),
                    icon: const Icon(Icons.sort_rounded, size: 20),
                    onSelected: (sort) => vm.updateFollowUpFilter(
                      filter.copyWith(sortOrder: sort),
                    ),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: FollowUpSortOrder.updatedDesc,
                        child: Text(s.followUpSortUpdated),
                      ),
                      PopupMenuItem(
                        value: FollowUpSortOrder.createdDesc,
                        child: Text(s.followUpSortCreated),
                      ),
                      PopupMenuItem(
                        value: FollowUpSortOrder.followUpAsc,
                        child: Text(s.followUpSortFollowUp),
                      ),
                      PopupMenuItem(
                        value: FollowUpSortOrder.ataAsc,
                        child: Text(s.followUpSortAta),
                      ),
                    ],
                  ),
                  if (filtered.isNotEmpty)
                    IconButton(
                      key: const Key('followup_list_export_btn'),
                      icon: const Icon(Icons.ios_share_rounded, size: 20),
                      tooltip: s.followUpExportBtn,
                      onPressed: () => _showExportListDialog(context, filtered),
                    ),
                ],
              ),
            ],
          ),
        ),

        // 2. Arıza Listesi
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.build_circle_outlined,
                          size: 52,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          allFaults.isEmpty
                              ? s.followUpFaultsEmpty
                              : (s.isTr
                                  ? 'Seçili filtrelere uyan arıza kaydı yok.'
                                  : 'No fault records match the active filters.'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        if (allFaults.isNotEmpty && filter.hasActiveFilters) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: vm.clearFollowUpFilter,
                            child: Text(s.followUpClearAllFilters),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final note = filtered[idx];
                    final isDue = note.isDueOrOverdue;
                    final isOpenOrWatching = note.type == FollowUpNoteType.fault &&
                        (note.status == FollowUpStatus.open ||
                            note.status == FollowUpStatus.watching);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isDue || note.followUpDate != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4, left: 4),
                            child: Row(
                              children: [
                                if (isDue) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.errorRed.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      s.followUpOverdueBadge,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.errorRed,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                if (note.followUpDate != null)
                                  Text(
                                    '${s.followUpDateLabel}: ${DateFormatter.toUiDate(note.followUpDate!)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        FollowUpNoteCard(note: note, viewModel: vm),
                        if (isOpenOrWatching && isDue)
                          Padding(
                            padding: const EdgeInsets.only(top: 4, left: 4),
                            child: Wrap(
                              spacing: 8,
                              children: [
                                ActionChip(
                                  key: Key('followup_track_resolve_${note.id}'),
                                  avatar: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 16,
                                    color: AppTheme.activeGreen,
                                  ),
                                  label: Text(s.followUpActionMarkResolved),
                                  onPressed: () => vm.changeFollowUpStatus(
                                    note.id,
                                    FollowUpStatus.resolved,
                                  ),
                                ),
                                ActionChip(
                                  key: Key('followup_track_snooze_${note.id}'),
                                  avatar: const Icon(
                                    Icons.snooze_rounded,
                                    size: 16,
                                    color: AppTheme.followUpAmber,
                                  ),
                                  label: Text(s.followUpActionSnooze3Days),
                                  onPressed: () =>
                                      vm.snoozeFollowUp(note.id, days: 3),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),
        ],
      ],
    );
  }
}

class FollowUpNoteCard extends StatelessWidget {
  final FollowUpNoteModel note;
  final AppViewModel viewModel;
  final String? matchedFieldLabel;
  final String? snippet;
  final bool showNoteKindBadge;

  const FollowUpNoteCard({
    super.key,
    required this.note,
    required this.viewModel,
    this.matchedFieldLabel,
    this.snippet,
    this.showNoteKindBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = viewModel.strings;
    final theme = Theme.of(context);
    final isQuick = viewModel.isSimpleQuickNote(note);
    final (statusLabel, statusColor) = switch (note.status) {
      FollowUpStatus.open => (s.followUpStatusOpen, AppTheme.errorRed),
      FollowUpStatus.watching =>
        (s.followUpStatusWatching, AppTheme.followUpAmber),
      FollowUpStatus.resolved =>
        (s.followUpStatusResolved, AppTheme.activeGreen),
    };
    final quickBody = note.solution.trim().isNotEmpty
        ? note.solution.trim()
        : note.symptom.trim();

    return Dismissible(
      key: Key('followup_swipe_${note.id}'),
      direction: isQuick ? DismissDirection.none : DismissDirection.horizontal,
      confirmDismiss: (_) async {
        if (!isQuick && note.type == FollowUpNoteType.fault) {
          final next = switch (note.status) {
            FollowUpStatus.open => FollowUpStatus.watching,
            FollowUpStatus.watching => FollowUpStatus.resolved,
            FollowUpStatus.resolved => FollowUpStatus.open,
          };
          await viewModel.changeFollowUpStatus(note.id, next);
        }
        return false;
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppTheme.followUpAmber,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.sync_rounded, color: Colors.white),
      ),
      child: Card(
        child: InkWell(
          key: Key('followup_note_card_${note.id}'),
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => FollowUpNoteDetailScreen(
                  viewModel: viewModel,
                  noteId: note.id,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (note.pinned) ...[
                      const Icon(
                        Icons.push_pin_rounded,
                        size: 16,
                        color: AppTheme.followUpAmber,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (note.ataChapter.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.followUpAmber.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'ATA ${note.ataChapter}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.followUpAmber,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (note.aircraftType.isNotEmpty) ...[
                      Text(
                        note.aircraftType,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (note.registration.trim().isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          note.registration.trim().toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (showNoteKindBadge) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isQuick
                              ? (s.isTr ? 'Hızlı Not' : 'Quick Note')
                              : (s.isTr ? 'Arıza' : 'Fault'),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    const Spacer(),
                    if (!isQuick && note.type == FollowUpNoteType.fault)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  note.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                if (isQuick && quickBody.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    quickBody,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                if (!isQuick && note.faultMessage.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    note.faultMessage,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.followUpAmber,
                    ),
                  ),
                ],
                if (!isQuick && note.solutionFirstLine.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 15,
                        color: AppTheme.activeGreen,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          note.solutionFirstLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.activeGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (matchedFieldLabel != null && snippet != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '[$matchedFieldLabel] $snippet',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  [
                    DateFormatter.toUiDate(note.occurredDate),
                    if (!isQuick && note.registration.isNotEmpty)
                      note.registration,
                    if (!isQuick && note.station.isNotEmpty) note.station,
                    if (!isQuick && note.tags.isNotEmpty) note.tags.join(', '),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FollowUpSectionsTab extends StatelessWidget {
  final AppViewModel viewModel;

  const FollowUpSectionsTab({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final s = vm.strings;
    final theme = Theme.of(context);
    final groups = vm.buildFollowUpGroups();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            border: Border(
              bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<FollowUpGroupingMode>(
              key: const Key('followup_grouping_segmented'),
              segments: [
                ButtonSegment(
                  value: FollowUpGroupingMode.ata,
                  label: Text(s.followUpGroupAta),
                ),
                ButtonSegment(
                  value: FollowUpGroupingMode.aircraftType,
                  label: Text(s.followUpGroupAircraft),
                ),
                ButtonSegment(
                  value: FollowUpGroupingMode.registration,
                  label: Text(s.followUpGroupRegistration),
                ),
                ButtonSegment(
                  value: FollowUpGroupingMode.tag,
                  label: Text(s.followUpGroupTag),
                ),
                ButtonSegment(
                  value: FollowUpGroupingMode.month,
                  label: Text(s.followUpGroupMonth),
                ),
              ],
              selected: {vm.followUpGroupingMode},
              onSelectionChanged: (sel) =>
                  vm.setFollowUpGroupingMode(sel.first),
            ),
          ),
        ),
        Expanded(
          child: groups.isEmpty
              ? Center(
                  child: Text(
                    s.followUpEmptyState,
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                  itemCount: groups.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final g = groups[idx];
                    return Card(
                      child: ListTile(
                        key: Key('followup_group_folder_${g.key}'),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.followUpAmber.withValues(
                              alpha: 0.14,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.folder_outlined,
                            color: AppTheme.followUpAmber,
                          ),
                        ),
                        title: Text(
                          g.title,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          [
                            if (g.subtitle.isNotEmpty) g.subtitle,
                            s.followUpStatusLine(
                              g.noteCount,
                              g.openOrWatchingCount,
                              0,
                            ),
                          ].join(' · '),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => DraggableScrollableSheet(
                              expand: false,
                              initialChildSize: 0.75,
                              builder: (_, scrollCtrl) => ListView.separated(
                                controller: scrollCtrl,
                                padding: const EdgeInsets.all(16),
                                itemCount: g.notes.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) => FollowUpNoteCard(
                                  note: g.notes[i],
                                  viewModel: vm,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

typedef FollowUpTrackingTab = FollowUpFaultsTab;

class FollowUpSearchTab extends StatefulWidget {
  final AppViewModel viewModel;

  const FollowUpSearchTab({super.key, required this.viewModel});

  @override
  State<FollowUpSearchTab> createState() => _FollowUpSearchTabState();
}

class _FollowUpSearchTabState extends State<FollowUpSearchTab> {
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  String _debouncedQuery = '';

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted && _debouncedQuery != val) {
        setState(() => _debouncedQuery = val);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final s = vm.strings;
    final selectedTail = vm.selectedTailMemoryRegistration;
    final query = _debouncedQuery;
    final searchRes = vm.searchFollowUpNotes(
      query,
      filter: selectedTail.isEmpty
          ? null
          : FollowUpFilterState(registrations: {selectedTail}),
    );

    return Column(
      children: [
        TailMemoryFilterBar(viewModel: vm),
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            key: const Key('followup_search_input'),
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            onSubmitted: (q) {
              _searchDebounce?.cancel();
              if (_debouncedQuery != q) {
                setState(() => _debouncedQuery = q);
              }
              if (q.trim().isNotEmpty) {
                vm.recordFollowUpSearchQuery(q.trim());
              }
            },
            decoration: InputDecoration(
              hintText: s.followUpSearchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchDebounce?.cancel();
                        setState(() {
                          _searchCtrl.clear();
                          _debouncedQuery = '';
                        });
                      },
                    )
                  : null,
            ),
          ),
        ),
        if (searchRes.didYouMean != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('followup_did_you_mean_btn'),
                onPressed: () {
                  setState(() {
                    _searchCtrl.text = searchRes.didYouMean!;
                  });
                },
                icon: const Icon(Icons.spellcheck_rounded, size: 18),
                label: Text(s.followUpDidYouMean(searchRes.didYouMean!)),
              ),
            ),
          ),
        Expanded(
          child: (query.trim().isEmpty && selectedTail.isNotEmpty)
              ? TailMemoryTimelineView(
                  viewModel: vm,
                  registration: selectedTail,
                )
              : query.trim().isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (vm.followUpRecentSearches.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.followUpRecentSearches,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextButton(
                            onPressed: vm.clearFollowUpRecentSearches,
                            child: Text(s.deleteBtn),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        children: vm.followUpRecentSearches
                            .map(
                              (q) => ActionChip(
                                label: Text(q),
                                onPressed: () =>
                                    setState(() => _searchCtrl.text = q),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
                  itemCount: searchRes.hits.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final hit = searchRes.hits[idx];
                    return FollowUpNoteCard(
                      note: hit.note,
                      viewModel: vm,
                      matchedFieldLabel: hit.matchedFieldLabel,
                      snippet: hit.snippet,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

Future<FollowUpNoteModel?> openFollowUpFaultForm(
  BuildContext context,
  AppViewModel viewModel,
) {
  return Navigator.of(context).push<FollowUpNoteModel>(
    MaterialPageRoute(
      builder: (_) => FollowUpNoteFormScreen(
        viewModel: viewModel,
        initialRegistration: viewModel.selectedTailMemoryRegistration.isEmpty
            ? null
            : viewModel.selectedTailMemoryRegistration,
        startInDetailedMode: true,
      ),
    ),
  );
}

Future<FollowUpNoteModel?> openFollowUpQuickAdd(
  BuildContext context,
  AppViewModel viewModel,
) {
  return openFollowUpFaultForm(context, viewModel);
}

Future<FollowUpNoteModel?> openQuickNoteForm(
  BuildContext context,
  AppViewModel viewModel, {
  FollowUpNoteModel? existingNote,
  String? initialAtaChapter,
  String? initialRegistration,
}) {
  return Navigator.of(context).push<FollowUpNoteModel>(
    MaterialPageRoute(
      builder: (_) => QuickNoteFormScreen(
        viewModel: viewModel,
        existingNote: existingNote,
        initialAtaChapter: initialAtaChapter,
        initialRegistration: initialRegistration ??
            (viewModel.selectedTailMemoryRegistration.isEmpty
                ? null
                : viewModel.selectedTailMemoryRegistration),
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/progress_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import '../add_work/entry_form_screen.dart';
import '../add_work/task_detail_screen.dart';

enum RecordStatusFilter { all, activeOnly, passiveOnly, extraOnly }

class MyRecordsTab extends StatefulWidget {
  final AppViewModel viewModel;

  const MyRecordsTab({super.key, required this.viewModel});

  @override
  State<MyRecordsTab> createState() => _MyRecordsTabState();
}

class _MyRecordsTabState extends State<MyRecordsTab> {
  RecordStatusFilter _statusFilter = RecordStatusFilter.all;
  String? _selectedChapterAta;

  Future<void> _onTapRecord(UnifiedRecordItem item) async {
    if (item.isExtraTask && item.extraTask != null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EntryFormScreen(
            viewModel: widget.viewModel,
            existingExtraTask: item.extraTask,
            isExtraTaskMode: true,
          ),
        ),
      );
      return;
    }

    if (item.entry != null) {
      TaskWithStatus? taskStatus;
      for (final ts in widget.viewModel.allTasksWithStatus) {
        if (ts.task.id == item.entry!.taskId) {
          taskStatus = ts;
          break;
        }
      }
      if (taskStatus != null) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EntryFormScreen(
              viewModel: widget.viewModel,
              catalogTask: taskStatus,
              existingEntry: item.entry,
            ),
          ),
        );
      }
    }
  }

  Future<bool> _confirmAndDeleteRecord(UnifiedRecordItem item) async {
    final vm = widget.viewModel;

    if (item.isExtraTask && item.extraTask != null) {
      final deleted = await vm.deleteExtraTask(item.extraTask!.id);
      if (deleted != null && mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 5),
            content: Text('Ek iş silindi (${deleted.aciklama})'),
            action: SnackBarAction(
              label: 'Geri al',
              onPressed: () {
                vm.undoDeleteExtraTask(deleted);
              },
            ),
          ),
        );
      }
      return true;
    }

    final entry = item.entry;
    if (entry == null) return false;

    String? replacementId;
    if (entry.aktifMi) {
      final allForTask = await vm.getEntriesForTask(entry.taskId);
      final others = allForTask.where((e) => e.id != entry.id).toList();
      if (others.isNotEmpty && mounted) {
        String selectedId = others.first.id;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
              title: const Text('Hangisi aktif olsun?'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bu işin başka kayıtları da var. Hangisi deftere yazılacak aktif kayıt olsun?',
                  ),
                  const SizedBox(height: 12),
                  for (final candidate in others)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        selectedId == candidate.id
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: selectedId == candidate.id
                            ? AppTheme.primaryBlue
                            : Colors.grey,
                      ),
                      title: Text(
                        '${DateFormatter.toUiDate(candidate.tarih)} · ${candidate.registration}',
                      ),
                      subtitle: Text(
                        '${candidate.location} · ${candidate.acType}',
                      ),
                      onTap: () => setDialogState(() => selectedId = candidate.id),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(120, 44),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Sil ve Aktif Yap'),
                ),
              ],
            ),
          ),
        );
        if (confirmed != true) return false;
        replacementId = selectedId;
      }
    }

    final snapshot = await vm.deleteEntry(
      entry.id,
      replacementActiveEntryId: replacementId,
    );
    if (snapshot != null && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: Text(
            'Kayıt silindi (${DateFormatter.toUiDate(entry.tarih)} · ${entry.registration})',
          ),
          action: SnackBarAction(
            label: 'Geri al',
            onPressed: () {
              vm.undoDeleteEntry(snapshot);
            },
          ),
        ),
      );
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final allRecords = vm.unifiedRecords;
    final chapters = vm.progress?.chapters ?? const [];

    final filtered = allRecords.where((item) {
      final matchesStatus = switch (_statusFilter) {
        RecordStatusFilter.all => true,
        RecordStatusFilter.activeOnly => !item.isExtraTask && item.isActive,
        RecordStatusFilter.passiveOnly => !item.isExtraTask && !item.isActive,
        RecordStatusFilter.extraOnly => item.isExtraTask,
      };
      if (!matchesStatus) return false;

      if (_selectedChapterAta != null && _selectedChapterAta!.isNotEmpty) {
        return item.chapterAtaNo?.padLeft(2, '0') ==
            _selectedChapterAta!.padLeft(2, '0');
      }
      return true;
    }).toList();

    // Group into 'Bu hafta', 'Bu ay', 'Daha eski' (Section 8.9)
    final grouped = <String, List<UnifiedRecordItem>>{
      'Bu hafta': [],
      'Bu ay': [],
      'Daha eski': [],
    };
    for (final r in filtered) {
      final label = DateFormatter.dateGroupLabel(r.tarih);
      grouped[label]!.add(r);
    }

    return Column(
      children: [
        // Filter bar (Section 8.9)
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            border: Border(
              bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Tümü'),
                      selected: _statusFilter == RecordStatusFilter.all,
                      onSelected: (_) =>
                          setState(() => _statusFilter = RecordStatusFilter.all),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Aktif'),
                      selected: _statusFilter == RecordStatusFilter.activeOnly,
                      onSelected: (_) => setState(
                        () => _statusFilter = RecordStatusFilter.activeOnly,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Pasif'),
                      selected: _statusFilter == RecordStatusFilter.passiveOnly,
                      onSelected: (_) => setState(
                        () => _statusFilter = RecordStatusFilter.passiveOnly,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Ek İşler'),
                      selected: _statusFilter == RecordStatusFilter.extraOnly,
                      onSelected: (_) => setState(
                        () => _statusFilter = RecordStatusFilter.extraOnly,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: _selectedChapterAta,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Chapter Filtresi',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Tüm Chapter\'lar'),
                  ),
                  for (final cp in chapters)
                    DropdownMenuItem<String?>(
                      value: cp.chapter.ataNo,
                      child: Text(
                        'ATA ${cp.chapter.ataNo} - ${cp.chapter.ad}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (val) => setState(() => _selectedChapterAta = val),
              ),
            ],
          ),
        ),

        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.history_edu_rounded,
                          size: 48,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          allRecords.isEmpty
                              ? 'Henüz kayıt eklenmedi'
                              : 'Seçili filtreye uygun kayıt yok',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Builder(
                  builder: (context) {
                    final rows = <({String? header, UnifiedRecordItem? item})>[];
                    for (final groupEntry in grouped.entries) {
                      if (groupEntry.value.isEmpty) continue;
                      rows.add((
                        header: '${groupEntry.key} (${groupEntry.value.length})',
                        item: null,
                      ));
                      for (final item in groupEntry.value) {
                        rows.add((header: null, item: item));
                      }
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: rows.length,
                      itemBuilder: (context, idx) {
                        final row = rows[idx];
                        if (row.header != null) {
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: 8,
                              top: idx == 0 ? 6 : 14,
                            ),
                            child: Text(
                              row.header!,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildRecordRow(theme, row.item!),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRecordRow(ThemeData theme, UnifiedRecordItem item) {
    final keyId = item.isExtraTask ? item.extraTask!.id : item.entry!.id;

    return Dismissible(
      key: Key('record_dismiss_$keyId'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmAndDeleteRecord(item),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppTheme.errorRed,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline, color: Colors.white),
            SizedBox(width: 6),
            Text(
              'Sil',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _onTapRecord(item),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      DateFormatter.toUiDate(item.tarih),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.chapterLabel,
                        style: const TextStyle(
                          color: AppTheme.primaryBlue,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (item.hasPhotos) ...[
                      const Icon(
                        Icons.camera_alt_outlined,
                        size: 16,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 8),
                    ],
                    EntryStatusBadge(
                      isActive: item.isActive,
                      isExtraTask: item.isExtraTask,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.registration} · ${item.acType} · ${item.location} · ${item.supervisorName}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (!item.isExtraTask && item.task != null)
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 30),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => TaskDetailScreen(
                                viewModel: widget.viewModel,
                                taskId: item.task!.id,
                              ),
                            ),
                          );
                        },
                        child: const Text(
                          'İş Detayı',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

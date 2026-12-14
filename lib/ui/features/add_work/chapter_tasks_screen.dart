import 'package:flutter/material.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/catalog_models.dart';
import '../../../domain/models/logbook_models.dart';
import '../../../domain/models/progress_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import 'entry_form_screen.dart';
import 'task_detail_screen.dart';

enum ChapterTaskFilter { all, undone, done }

class ChapterTasksScreen extends StatefulWidget {
  final AppViewModel viewModel;
  final ChapterModel chapter;

  const ChapterTasksScreen({
    super.key,
    required this.viewModel,
    required this.chapter,
  });

  @override
  State<ChapterTasksScreen> createState() => _ChapterTasksScreenState();
}

class _ChapterTasksScreenState extends State<ChapterTasksScreen> {
  ChapterTaskFilter _filter = ChapterTaskFilter.all;
  TaskType? _selectedTaskType;

  @override
  void initState() {
    super.initState();
    widget.viewModel.markChapterOpened(widget.chapter.id);
  }

  Future<void> _onTapTask(TaskWithStatus item) async {
    if (!item.isCompleted) {
      // Section 8.5: "Yapılmamış işe dokununca → boş kayıt formu."
      await Navigator.of(context).push<EntryFormResultAction>(
        MaterialPageRoute(
          builder: (_) => EntryFormScreen(
            viewModel: widget.viewModel,
            catalogTask: item,
          ),
        ),
      );
    } else {
      // Section 8.5: "Yapılmış işe dokununca → İş detayı (kayıtları ve aktif seçimi)."
      await Navigator.of(context).push<EntryFormResultAction>(
        MaterialPageRoute(
          builder: (_) => TaskDetailScreen(
            viewModel: widget.viewModel,
            taskId: item.task.id,
          ),
        ),
      );
    }
  }

  Future<void> _onTapExtraTask(ExtraTaskModel extra) async {
    await Navigator.of(context).push<EntryFormResultAction>(
      MaterialPageRoute(
        builder: (_) => EntryFormScreen(
          viewModel: widget.viewModel,
          existingExtraTask: extra,
          isExtraTaskMode: true,
        ),
      ),
    );
  }

  Future<void> _openAddExtraTask() async {
    await Navigator.of(context).push<EntryFormResultAction>(
      MaterialPageRoute(
        builder: (_) => EntryFormScreen(
          viewModel: widget.viewModel,
          isExtraTaskMode: true,
          initialChapterAta: widget.chapter.ataNo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final allTasks =
            widget.viewModel.getTasksForChapter(widget.chapter.id);
        final completedCount =
            allTasks.where((t) => t.isCompleted).length;
        final extraTasks = widget.viewModel
            .getExtraTasksForChapterAta(widget.chapter.ataNo);

        final tasksMatchingType = _selectedTaskType == null
            ? allTasks
            : allTasks
                .where((t) => t.task.isTipi == _selectedTaskType)
                .toList();

        final filteredTasks = switch (_filter) {
          ChapterTaskFilter.all => tasksMatchingType,
          ChapterTaskFilter.undone =>
            tasksMatchingType.where((t) => !t.isCompleted).toList(),
          ChapterTaskFilter.done =>
            tasksMatchingType.where((t) => t.isCompleted).toList(),
        };

        return Scaffold(
          appBar: AppBar(
            title: Text(
              '${widget.chapter.ataNo}-00 · ${widget.chapter.ad}',
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: LogbookBadge(
                  catalogCode:
                      widget.viewModel.activeLogbook?.catalog ?? 'B1',
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // Filter & chapter progress bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: theme.cardTheme.color,
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.grey.withValues(alpha: 0.25),
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tamamlanan: $completedCount / ${allTasks.length} iş',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        if (extraTasks.isNotEmpty)
                          Text(
                            '+${extraTasks.length} ek iş',
                            style: const TextStyle(
                              color: Color(0xFF7C3AED),
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text('Tümü (${allTasks.length})'),
                          selected: _filter == ChapterTaskFilter.all,
                          onSelected: (_) => setState(
                            () => _filter = ChapterTaskFilter.all,
                          ),
                        ),
                        ChoiceChip(
                          label: Text(
                            'Yapılmadı (${allTasks.length - completedCount})',
                          ),
                          selected: _filter == ChapterTaskFilter.undone,
                          onSelected: (_) => setState(
                            () => _filter = ChapterTaskFilter.undone,
                          ),
                        ),
                        ChoiceChip(
                          label: Text('Yapıldı ($completedCount)'),
                          selected: _filter == ChapterTaskFilter.done,
                          onSelected: (_) => setState(
                            () => _filter = ChapterTaskFilter.done,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('Tüm İşlemler'),
                            selected: _selectedTaskType == null,
                            onSelected: (_) =>
                                setState(() => _selectedTaskType = null),
                          ),
                          const SizedBox(width: 6),
                          for (final t in [
                            TaskType.removeInstall,
                            TaskType.inspect,
                            TaskType.testAdjust,
                            TaskType.ground,
                            TaskType.troubleshoot,
                            TaskType.repairMel,
                          ]) ...[
                            FilterChip(
                              label: Text(t.label),
                              selected: _selectedTaskType == t,
                              onSelected: (sel) => setState(
                                () => _selectedTaskType = sel ? t : null,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final item in filteredTasks) ...[
                      _buildTaskRow(theme, item),
                      const SizedBox(height: 10),
                    ],

                    // Extra tasks for this chapter (Section 8.6: "Ek işler iş listesinde ilgili chapter'ın altında 'Ek' etiketiyle görünür ama chapter yüzdesini değiştirmez.")
                    if (extraTasks.isNotEmpty &&
                        _filter != ChapterTaskFilter.undone) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Bu Chapter\'daki Ek İşler (Yüzdeye Dahil Değil)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final extra in extraTasks) ...[
                        Card(
                          child: ListTile(
                            onTap: () => _onTapExtraTask(extra),
                            leading: const EntryStatusBadge(
                              isActive: true,
                              isExtraTask: true,
                            ),
                            title: Text(
                              extra.aciklama,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${DateFormatter.toUiDate(extra.tarih)} · ${extra.registration} · ${extra.location}',
                            ),
                            trailing: extra.photos.isNotEmpty
                                ? const Icon(Icons.camera_alt_outlined, size: 18)
                                : const Icon(Icons.chevron_right_rounded),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],

                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _openAddExtraTask,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('+ Listede olmayan bir iş ekle'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTaskRow(ThemeData theme, TaskWithStatus item) {
    final active = item.activeEntry;
    return Card(
      child: InkWell(
        key: Key('task_row_${item.task.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => _onTapTask(item),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TaskCompletionIndicator(isCompleted: item.isCompleted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '#${item.task.no}',
                          style: TextStyle(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 8),
                        TaskTypeChip(taskType: item.task.isTipi),
                        const Spacer(),
                        if (active != null && active.photos.isNotEmpty)
                          const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: Icon(
                              Icons.camera_alt_outlined,
                              size: 16,
                              color: Colors.grey,
                            ),
                          ),
                        if (item.totalEntryCount > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${item.totalEntryCount} kayıt',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.task.aciklama,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    if (active != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Aktif: ${DateFormatter.toUiDate(active.tarih)} · ${active.registration} (${active.acType}) · ${active.location}',
                        style: TextStyle(
                          color: AppTheme.activeGreen,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

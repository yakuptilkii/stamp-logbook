import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/progress_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import 'chapter_tasks_screen.dart';
import 'entry_form_screen.dart';
import 'task_detail_screen.dart';

class AddWorkTab extends StatefulWidget {
  final AppViewModel viewModel;

  const AddWorkTab({super.key, required this.viewModel});

  @override
  State<AddWorkTab> createState() => _AddWorkTabState();
}

class _AddWorkTabState extends State<AddWorkTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _debouncedQuery = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    // Section 8.4: "Her harfte sonuç güncellenir (300 ms gecikme ile)."
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _debouncedQuery = val.trim();
        });
      }
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchCtrl.clear();
    setState(() => _debouncedQuery = '');
  }

  Future<void> _openChapter(ChapterProgress cp) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChapterTasksScreen(
          viewModel: widget.viewModel,
          chapter: cp.chapter,
        ),
      ),
    );
  }

  Future<void> _openTaskFromSearch(TaskWithStatus item) async {
    if (!item.isCompleted) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EntryFormScreen(
            viewModel: widget.viewModel,
            catalogTask: item,
          ),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TaskDetailScreen(
            viewModel: widget.viewModel,
            taskId: item.task.id,
          ),
        ),
      );
    }
  }

  Future<void> _openExtraTaskForm({String? initialText}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EntryFormScreen(
          viewModel: widget.viewModel,
          isExtraTaskMode: true,
          initialExtraTaskText: initialText,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final chapters = vm.progress?.chapters ?? const [];
    final recentChapters = vm.recentChapters;
    final carryOver = vm.carryOverDetails;

    final isSearching = _debouncedQuery.isNotEmpty;
    final searchResults = isSearching
        ? vm.searchCatalogTasks(_debouncedQuery)
        : const <TaskWithStatus>[];

    return Column(
      children: [
        // Carry-over banner when user clicked "Aynı detaylarla başka iş ekle"
        if (carryOver != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.activeGreen.withValues(alpha: 0.14),
              border: Border(
                bottom: BorderSide(
                  color: AppTheme.activeGreen.withValues(alpha: 0.4),
                ),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  color: AppTheme.activeGreen,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Aynı detaylarla devam: ${carryOver.registration} · ${carryOver.location} · ${carryOver.acType} (${DateFormatter.toUiDate(carryOver.tarih)})',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: vm.clearCarryOverDetails,
                  child: const Text('Bitti'),
                ),
              ],
            ),
          ),

        // Sticky Search Bar (Section 8.4)
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            border: Border(
              bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
            ),
          ),
          child: TextField(
            key: const Key('work_search_input'),
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'İş, no veya chapter ara',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: _clearSearch,
                    )
                  : null,
            ),
          ),
        ),

        // Main Body: Search Results OR Chapter List
        Expanded(
          child: isSearching
              ? _buildSearchResults(theme, searchResults)
              : _buildChapterList(theme, chapters, recentChapters),
        ),
      ],
    );
  }

  Widget _buildSearchResults(
    ThemeData theme,
    List<TaskWithStatus> results,
  ) {
    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 48,
                color: Colors.grey,
              ),
              const SizedBox(height: 12),
              Text(
                'Bu defterde eşleşen iş yok',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '“$_debouncedQuery” aramasıyla eşleşen bir katalog işi bulunamadı.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                key: const Key('search_empty_add_extra_btn'),
                onPressed: () =>
                    _openExtraTaskForm(initialText: _debouncedQuery),
                icon: const Icon(Icons.add_rounded),
                label: const Text('+ Listede olmayan bir iş ekle'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: results.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, index) {
        if (index == results.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton.icon(
              onPressed: () => _openExtraTaskForm(initialText: _debouncedQuery),
              icon: const Icon(Icons.add_rounded),
              label: const Text('+ Listede olmayan bir iş ekle'),
            ),
          );
        }

        final item = results[index];
        return Card(
          child: InkWell(
            key: Key('search_result_${item.task.id}'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openTaskFromSearch(item),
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${item.chapter.ataNo}-00 / ${item.task.no}',
                                style: const TextStyle(
                                  color: AppTheme.primaryBlue,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item.chapter.ad,
                                style: theme.textTheme.bodySmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            TaskTypeChip(taskType: item.task.isTipi),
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
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChapterList(
    ThemeData theme,
    List<ChapterProgress> chapters,
    List<ChapterProgress> recentChapters,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Section 8.4: "Listenin başında 'Son kullandıkların' satırı: son 3 chapter."
        if (recentChapters.isNotEmpty) ...[
          Text(
            'Son kullandıkların',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: recentChapters.map((cp) {
              return ActionChip(
                avatar: CircleAvatar(
                  backgroundColor: AppTheme.primaryBlue,
                  child: Text(
                    cp.chapter.ataNo,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                label: Text(
                  '${cp.chapter.ad} (${cp.completedTasks}/${cp.totalTasks})',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                onPressed: () => _openChapter(cp),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
        ],

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Tüm Chapter\'lar (${chapters.length})',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${widget.viewModel.progress?.completedTasks ?? 0} / ${widget.viewModel.progress?.totalTasks ?? 465} iş',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        ..._buildChaptersWithSectionHeaders(theme, chapters),

        const SizedBox(height: 8),
        // Section 8.4: "Listenin en altında '+ Listede olmayan bir iş ekle' → Ek iş formu"
        ElevatedButton.icon(
          key: const Key('bottom_add_extra_task_btn'),
          onPressed: () => _openExtraTaskForm(),
          icon: const Icon(Icons.add_circle_outline_rounded),
          label: const Text('+ Listede olmayan bir iş ekle'),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  List<Widget> _buildChaptersWithSectionHeaders(
    ThemeData theme,
    List<ChapterProgress> chapters,
  ) {
    final widgets = <Widget>[];
    String? currentSection;

    for (final cp in chapters) {
      if (cp.chapter.section != null && cp.chapter.section != currentSection) {
        currentSection = cp.chapter.section;
        widgets.add(
          Container(
            margin: const EdgeInsets.only(top: 8, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppTheme.primaryBlue.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.flight_takeoff_rounded,
                  size: 18,
                  color: AppTheme.primaryBlue,
                ),
                const SizedBox(width: 8),
                Text(
                  currentSection!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppTheme.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        );
      }
      widgets.add(_buildChapterCard(theme, cp));
      widgets.add(const SizedBox(height: 10));
    }
    return widgets;
  }

  Widget _buildChapterCard(ThemeData theme, ChapterProgress cp) {
    final ratio = cp.totalTasks > 0
        ? (cp.completedTasks / cp.totalTasks).clamp(0.0, 1.0)
        : 0.0;
    final isDone = cp.isFullyCompleted;

    return Card(
      child: InkWell(
        key: Key('chapter_card_${cp.chapter.ataNo}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openChapter(cp),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDone
                          ? AppTheme.activeGreen
                          : AppTheme.primaryBlue.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      '${cp.chapter.ataNo}-00',
                      style: TextStyle(
                        color: isDone ? Colors.white : AppTheme.primaryBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      cp.chapter.ad,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${cp.completedTasks}/${cp.totalTasks}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: isDone ? AppTheme.activeGreen : null,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.grey,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 6,
                  backgroundColor: Colors.grey.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isDone ? AppTheme.activeGreen : AppTheme.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

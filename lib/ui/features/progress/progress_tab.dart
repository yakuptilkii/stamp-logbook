import 'package:flutter/material.dart';
import '../../../domain/models/catalog_models.dart';
import '../../../domain/models/progress_models.dart';
import '../../core/app_theme.dart';
import '../../view_models/app_view_model.dart';
import '../add_work/chapter_tasks_screen.dart';
import '../settings/settings_screen.dart';

enum ChapterSortOrder { byAtaOrder, byMostMissing }

class ProgressTab extends StatefulWidget {
  final AppViewModel viewModel;

  const ProgressTab({super.key, required this.viewModel});

  @override
  State<ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends State<ProgressTab> {
  ChapterSortOrder _sortOrder = ChapterSortOrder.byAtaOrder;
  TaskType? _selectedTaskType;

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final progress = vm.progress;

    if (progress == null) {
      return const Center(child: CircularProgressIndicator());
    }

    // Section 8.12: "Hiç kayıt yok -> İlerleme: 'Henüz kayıt yok — ilk işini ekle' + buton"
    if (progress.completedTasks == 0 && progress.extraTasksCount == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.donut_large_rounded,
                  size: 44,
                  color: AppTheme.primaryBlue,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Henüz kayıt yok — ilk işini ekle',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'İlk bakım işini kaydettiğinde genel doluluk yüzdesi ve eksik chapter analizleri burada görünecek.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                key: const Key('empty_progress_add_first_btn'),
                onPressed: () => vm.setTabIndex(0),
                icon: const Icon(Icons.add_task_rounded),
                label: const Text('İlk İşini Ekle'),
              ),
            ],
          ),
        ),
      );
    }

    final allTasks = vm.allTasksWithStatus;

    final taskTypes = [
      TaskType.removeInstall,
      TaskType.inspect,
      TaskType.testAdjust,
      TaskType.ground,
      TaskType.troubleshoot,
      TaskType.repairMel,
    ];

    // Single O(N) pass for task-type counts and per-chapter filtered counts.
    final typeTotalMap = <TaskType, int>{};
    final typeDoneMap = <TaskType, int>{};
    final chapterFilteredTotal = <String, int>{};
    final chapterFilteredDone = <String, int>{};
    for (final tws in allTasks) {
      final t = tws.task.taskType;
      typeTotalMap[t] = (typeTotalMap[t] ?? 0) + 1;
      if (tws.isCompleted) {
        typeDoneMap[t] = (typeDoneMap[t] ?? 0) + 1;
      }
      if (_selectedTaskType != null && t == _selectedTaskType) {
        final cid = tws.chapter.id;
        chapterFilteredTotal[cid] = (chapterFilteredTotal[cid] ?? 0) + 1;
        if (tws.isCompleted) {
          chapterFilteredDone[cid] = (chapterFilteredDone[cid] ?? 0) + 1;
        }
      }
    }

    var displayChapters = [...progress.chapters];
    if (_selectedTaskType != null) {
      displayChapters = displayChapters
          .where((cp) => (chapterFilteredTotal[cp.chapter.id] ?? 0) > 0)
          .toList();
    }

    if (_sortOrder == ChapterSortOrder.byMostMissing) {
      displayChapters.sort((a, b) {
        if (_selectedTaskType != null) {
          final aTotal = chapterFilteredTotal[a.chapter.id] ?? 0;
          final bTotal = chapterFilteredTotal[b.chapter.id] ?? 0;
          final aDone = chapterFilteredDone[a.chapter.id] ?? 0;
          final bDone = chapterFilteredDone[b.chapter.id] ?? 0;
          final aMissing = aTotal - aDone;
          final bMissing = bTotal - bDone;
          final aPct = aTotal > 0 ? (aDone / aTotal) : 1.0;
          final bPct = bTotal > 0 ? (bDone / bTotal) : 1.0;
          final pctCmp = aPct.compareTo(bPct);
          if (pctCmp != 0) return pctCmp;
          return bMissing.compareTo(aMissing);
        }
        final pctCmp = a.percentage.compareTo(b.percentage);
        if (pctCmp != 0) return pctCmp;
        return b.missingTasks.compareTo(a.missingTasks);
      });
    } else {
      displayChapters.sort((a, b) => a.chapter.sira.compareTo(b.chapter.sira));
    }

    final mostMissingThree = progress.mostMissingThreeChapters;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Section 8.11: 30-day backup reminder banner
        if (vm.shouldShowBackupReminder) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade700),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.backup_outlined,
                  color: Colors.amber.shade900,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Son yedeklemenin üzerinden 30 günden fazla geçti. Kayıtlarını güvende tutmak için yedek alabilirsin.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SettingsScreen(viewModel: vm),
                      ),
                    );
                  },
                  child: const Text('Yedek Al'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Large circular gauge card (Section 7)
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              children: [
                SizedBox(
                  width: 160,
                  height: 160,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 160,
                        height: 160,
                        child: CircularProgressIndicator(
                          value: progress.totalTasks > 0
                              ? (progress.completedTasks / progress.totalTasks)
                                  .clamp(0.0, 1.0)
                              : 0.0,
                          strokeWidth: 14,
                          backgroundColor: Colors.grey.withValues(alpha: 0.2),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            progress.percentage == 100
                                ? AppTheme.activeGreen
                                : AppTheme.primaryBlue,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '%${progress.percentage}',
                            key: const Key('overall_percentage_text'),
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: progress.percentage == 100
                                  ? AppTheme.activeGreen
                                  : AppTheme.primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${progress.completedTasks} / ${progress.totalTasks} iş',
                            key: const Key('overall_counts_text'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Three small metric boxes (Section 7: bu ay eklenen iş, tamamlanan chapter, ek iş sayısı)
                Row(
                  children: [
                    Expanded(
                      child: _buildStatBox(
                        theme,
                        label: 'Bu Ay Eklenen',
                        value: '${progress.addedThisMonth} iş',
                        icon: Icons.calendar_month_rounded,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildStatBox(
                        theme,
                        label: 'Tamamlanan',
                        value:
                            '${progress.completedChapters}/${progress.totalChapters} ch',
                        icon: Icons.check_circle_outline_rounded,
                        color: AppTheme.activeGreen,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildStatBox(
                        theme,
                        label: 'Ek İş Sayısı',
                        value: '+${progress.extraTasksCount} ek iş',
                        icon: Icons.post_add_rounded,
                        color: const Color(0xFF7C3AED),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // "En eksik 3 chapter" card (Section 7)
        if (mostMissingThree.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.track_changes_rounded,
                        color: AppTheme.warningAmber,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'En Eksik 3 Chapter (Öncelikli Hedefler)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Vardiyada bu sistemlerdeki işlere denk geldiğinde tamamlayabilirsin:',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  for (final cp in mostMissingThree) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _openChapter(cp),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.warningAmber.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'ATA ${cp.chapter.ataNo}',
                                style: const TextStyle(
                                  color: AppTheme.warningAmber,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                cp.chapter.ad,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${cp.completedTasks}/${cp.totalTasks} (%${cp.percentage})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: Colors.grey,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Task Type Breakdown & Filter (Güncelleme Raporu 2 - Bölüm 4.3)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.filter_list_rounded,
                      size: 20,
                      color: AppTheme.primaryBlue,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'İşlem Türüne Göre Dağılım',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        selected: _selectedTaskType == null,
                        label: Text(
                          'Tümü (${progress.completedTasks}/${progress.totalTasks})',
                        ),
                        onSelected: (_) {
                          setState(() => _selectedTaskType = null);
                        },
                      ),
                      const SizedBox(width: 8),
                      for (final type in taskTypes) ...[
                        Builder(builder: (context) {
                          final countAll = typeTotalMap[type] ?? 0;
                          final countDone = typeDoneMap[type] ?? 0;
                          final isSelected = _selectedTaskType == type;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              selected: isSelected,
                              label: Text(
                                '${type.label} ($countDone/$countAll)',
                              ),
                              selectedColor: AppTheme.taskTypeColor(type)
                                  .withValues(alpha: 0.25),
                              checkmarkColor: AppTheme.taskTypeColor(type),
                              labelStyle: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isSelected
                                    ? AppTheme.taskTypeColor(type)
                                    : null,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _selectedTaskType =
                                      isSelected ? null : type;
                                });
                              },
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Chapter Progress List with sort option (Rapor 5 Bölüm 4: Başlık üstte, 48dp sıralama butonları hemen alt satırda)
        Text(
          _selectedTaskType != null
              ? '${_selectedTaskType!.label} İşleri'
              : 'Chapter Bazında Doluluk',
          key: const Key('progress_chapter_fill_header'),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<ChapterSortOrder>(
            key: const Key('progress_chapter_sort_segmented'),
            style: const ButtonStyle(
              minimumSize: WidgetStatePropertyAll(Size.fromHeight(48)),
              padding: WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
            segments: const [
              ButtonSegment(
                value: ChapterSortOrder.byAtaOrder,
                icon: Icon(Icons.format_list_numbered_rounded, size: 18),
                label: Text(
                  'ATA Sırası',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
              ButtonSegment(
                value: ChapterSortOrder.byMostMissing,
                icon: Icon(Icons.priority_high_rounded, size: 18),
                label: Text(
                  'En Eksik',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
            selected: {_sortOrder},
            onSelectionChanged: (sel) {
              setState(() => _sortOrder = sel.first);
            },
          ),
        ),
        const SizedBox(height: 14),

        for (final cp in displayChapters) ...[
          if (_selectedTaskType == null &&
              _sortOrder == ChapterSortOrder.byAtaOrder &&
              cp.chapter.section != null) ...[
            Container(
              margin: const EdgeInsets.only(top: 8, bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.flight_takeoff,
                    color: Color(0xFFB45309),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    cp.chapter.section!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ],
              ),
            ),
          ],
          _buildChapterProgressBarRow(
            theme,
            cp,
            filterType: _selectedTaskType,
            filteredTotal: chapterFilteredTotal[cp.chapter.id] ?? 0,
            filteredDone: chapterFilteredDone[cp.chapter.id] ?? 0,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildStatBox(
    ThemeData theme, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildChapterProgressBarRow(
    ThemeData theme,
    ChapterProgress cp, {
    TaskType? filterType,
    int filteredTotal = 0,
    int filteredDone = 0,
  }) {
    final int doneCount;
    final int totalCount;
    final double ratio;
    final int pct;
    final bool isDone;
    final Color barColor;

    if (filterType != null) {
      totalCount = filteredTotal;
      doneCount = filteredDone;
      ratio = totalCount > 0 ? (doneCount / totalCount).clamp(0.0, 1.0) : 0.0;
      pct = (ratio * 100).round();
      isDone = doneCount == totalCount && totalCount > 0;
      barColor = isDone
          ? AppTheme.activeGreen
          : AppTheme.taskTypeColor(filterType);
    } else {
      doneCount = cp.completedTasks;
      totalCount = cp.totalTasks;
      ratio = totalCount > 0 ? (doneCount / totalCount).clamp(0.0, 1.0) : 0.0;
      pct = cp.percentage;
      isDone = cp.isFullyCompleted;
      barColor = isDone ? AppTheme.activeGreen : AppTheme.primaryBlue;
    }

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openChapter(cp),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'ATA ${cp.chapter.ataNo} ${cp.chapter.ad}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$doneCount/$totalCount (%$pct)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: barColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 7,
                  backgroundColor: Colors.grey.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

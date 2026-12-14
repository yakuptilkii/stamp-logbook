import 'package:flutter/material.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/experience_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import 'experience_item_form_screen.dart';

class ExperienceOverviewTab extends StatelessWidget {
  final AppViewModel viewModel;

  const ExperienceOverviewTab({super.key, required this.viewModel});

  void _openChapterItemsScreen(
    BuildContext context,
    AtaChapterModel chapter,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExperienceChapterItemsScreen(
          viewModel: viewModel,
          chapter: chapter,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = viewModel;
    final s = vm.strings;
    final stats = vm.experienceStats;
    final hideEmpty = vm.hideEmptyExperienceChapters;

    final visibleChapters = vm.ataChapters.where((c) {
      final count = stats.countsByAtaCode[c.code] ?? 0;
      return !hideEmpty || count > 0;
    }).toList();

    final topChapterName = stats.topAtaCode != null
        ? vm.ataChapters
                .where((c) => c.code == stats.topAtaCode)
                .map((c) => 'ATA ${c.code} (${stats.topAtaCount})')
                .firstOrNull ??
            'ATA ${stats.topAtaCode} (${stats.topAtaCount})'
        : '—';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 4 Summary Boxes (Section 5.5 Tab 2)
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.75,
          children: [
            _buildStatCard(
              theme: theme,
              key: const Key('exp_stat_total_items'),
              label: s.totalItems,
              value: '${stats.totalItems}',
              icon: Icons.layers_outlined,
              color: AppTheme.primaryBlue,
            ),
            _buildStatCard(
              theme: theme,
              key: const Key('exp_stat_filled_chapters'),
              label: s.filledChapters,
              value: '${stats.filledChaptersCount} / ${vm.ataChapters.length}',
              icon: Icons.folder_special_outlined,
              color: AppTheme.activeGreen,
            ),
            _buildStatCard(
              theme: theme,
              key: const Key('exp_stat_this_month'),
              label: s.addedThisMonth,
              value: '${stats.addedThisMonthCount}',
              icon: Icons.calendar_month_outlined,
              color: const Color(0xFF7C3AED),
            ),
            _buildStatCard(
              theme: theme,
              key: const Key('exp_stat_top_chapter'),
              label: s.topChapter,
              value: topChapterName,
              icon: Icons.emoji_events_outlined,
              color: const Color(0xFFD97706),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // "Boş chapter'ları gizle" switch (default ON)
        Card(
          child: SwitchListTile(
            key: const Key('exp_hide_empty_chapters_switch'),
            title: Text(
              s.hideEmptyChapters,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            value: hideEmpty,
            onChanged: vm.setHideEmptyExperienceChapters,
          ),
        ),
        const SizedBox(height: 16),

        // ATA Chapters List (`32 · Landing Gear · 14 item`)
        if (visibleChapters.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.folder_open_rounded,
                    size: 42,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hideEmpty
                        ? 'Henüz dolu ATA chapter yok. Boş chapter\'ları görmek için yukarıdaki anahtarı kapatabilirsin.'
                        : 'ATA chapter bulunamadı.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          )
        else
          for (final ch in visibleChapters) ...[
            _buildAtaChapterRow(
              context,
              theme,
              ch,
              stats.countsByAtaCode[ch.code] ?? 0,
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Widget _buildStatCard({
    required ThemeData theme,
    required Key key,
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      key: key,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAtaChapterRow(
    BuildContext context,
    ThemeData theme,
    AtaChapterModel chapter,
    int count,
  ) {
    return Card(
      child: InkWell(
        key: Key('exp_ata_row_${chapter.code}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openChapterItemsScreen(context, chapter),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: count > 0
                      ? AppTheme.primaryBlue
                      : Colors.grey.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  chapter.code,
                  style: TextStyle(
                    color: count > 0 ? Colors.white : Colors.grey.shade700,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${chapter.code} · ${chapter.name} · $count item',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ExperienceChapterItemsScreen extends StatelessWidget {
  final AppViewModel viewModel;
  final AtaChapterModel chapter;

  const ExperienceChapterItemsScreen({
    super.key,
    required this.viewModel,
    required this.chapter,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final items = viewModel.experienceItems
            .where((i) => i.ataCode == chapter.code)
            .toList();
        return Scaffold(
          appBar: AppBar(
            title: Text('ATA ${chapter.code} · ${chapter.name}'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: LogbookBadge(catalogCode: viewModel.licenseCategory),
              ),
            ],
          ),
          body: items.isEmpty
              ? const Center(
                  child: Text('Bu chapter altında henüz kayıtlı item yok.'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (ctx, idx) {
                    final item = items[idx];
                    return Card(
                      child: ListTile(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ExperienceItemFormScreen(
                                viewModel: viewModel,
                                existingItem: item,
                              ),
                            ),
                          );
                        },
                        title: Text(
                          item.description,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${DateFormatter.toUiDate(item.tarih)} · ${item.acReg.isEmpty ? "-" : item.acReg} · ${item.acModel.isEmpty ? "-" : item.acModel}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (item.isFromLogbook) const LogbookSourceBadge(),
                            if (item.isIncomplete) ...[
                              const SizedBox(width: 6),
                              IncompleteBadge(
                                label: viewModel.strings.incompleteBadge,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ExperienceItemFormScreen(
                    viewModel: viewModel,
                    initialAtaCode: chapter.code,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.add_rounded),
            label: Text('ATA ${chapter.code} Item Ekle'),
          ),
        );
      },
    );
  }
}

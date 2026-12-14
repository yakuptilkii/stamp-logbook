import 'package:flutter/material.dart';
import '../../../core/utils/date_formatter.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import '../followup/followup_tabs.dart';
import '../settings/settings_screen.dart';

class MainHubScreen extends StatelessWidget {
  final AppViewModel viewModel;

  const MainHubScreen({super.key, required this.viewModel});

  void _handleLogbookTap(BuildContext context) {
    final vm = viewModel;
    final s = vm.strings;
    if (vm.licenseCategory == 'B2' && !vm.b2LogbookEnabled) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.b2LogbookComingSoonMsg)),
      );
      return;
    }
    vm.openModule(ActiveModule.logbook);
  }

  void _handleExperienceTap() {
    viewModel.openModule(ActiveModule.experience);
  }

  void _handleFollowUpTap() {
    viewModel.openModule(ActiveModule.followUp);
  }

  void _handleOjtTap(BuildContext context) {
    final s = viewModel.strings;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.ojtComingSoonMsg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = viewModel;
    final s = vm.strings;
    final category = vm.licenseCategory;
    final isB2Locked = category == 'B2' && !vm.b2LogbookEnabled;

    // Logbook status line
    final completed = vm.progress?.completedTasks ?? 0;
    final total = vm.progress?.totalTasks ?? 465;
    final pct = vm.progress?.percentage ?? 0;
    final logbookStatus = isB2Locked
        ? s.comingSoon
        : s.logbookStatusLine(pct, completed, total);

    // Experience status line
    final expCount = vm.experienceItems.length;
    final lastExpDate = vm.experienceItems.isNotEmpty
        ? DateFormatter.toUiDate(vm.experienceItems.first.tarih)
        : null;
    final expStatus = s.experienceStatusLine(expCount, lastExpDate);

    // Follow-Up status line
    final followUpCount = vm.followUpNotes.length;
    final trackedCount = vm.trackedFollowUpCount;
    final followUpStatus = s.followUpStatusLine(
      followUpCount,
      trackedCount,
      vm.dueFollowUpCount,
    );
    final isDark = theme.brightness == Brightness.dark;
    final followUpColor = isDark
        ? AppTheme.followUpLightAmber
        : AppTheme.followUpAmber;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const StampLogoWidget(
              key: Key('hub_stamp_logo'),
              height: 36,
              compact: true,
            ),
            const Spacer(),
            LogbookBadge(catalogCode: category),
            const Spacer(),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('open_settings_btn'),
            icon: const Icon(Icons.settings_outlined),
            tooltip: s.settingsTitle,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(viewModel: vm),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // 1. Logbook Card
          _buildModuleCard(
            key: const Key('hub_card_logbook'),
            theme: theme,
            title: s.moduleLogbookTitle,
            subtitle: s.moduleLogbookDesc,
            statusLine: logbookStatus,
            icon: Icons.menu_book_rounded,
            accentColor: AppTheme.primaryBlue,
            dimmed: isB2Locked,
            badge: isB2Locked ? ComingSoonBadge(label: s.comingSoon) : null,
            onTap: () => _handleLogbookTap(context),
          ),
          const SizedBox(height: 16),

          // 2. Experience Card
          _buildModuleCard(
            key: const Key('hub_card_experience'),
            theme: theme,
            title: s.moduleExperienceTitle,
            subtitle: s.moduleExperienceDesc,
            statusLine: expStatus,
            icon: Icons.work_history_rounded,
            accentColor: AppTheme.activeGreen,
            dimmed: false,
            onTap: _handleExperienceTap,
          ),
          const SizedBox(height: 16),

          // 3. Follow-Up Card (Amber / Turuncu + "+ Not" hızlı aksiyonu)
          _buildModuleCard(
            key: const Key('hub_card_followup'),
            theme: theme,
            title: s.moduleFollowUpTitle,
            subtitle: s.moduleFollowUpDesc,
            statusLine: followUpStatus,
            icon: Icons.lightbulb_outline_rounded,
            accentColor: followUpColor,
            dimmed: false,
            badge: ActionChip(
              key: const Key('hub_followup_quick_add_btn'),
              visualDensity: VisualDensity.compact,
              backgroundColor: followUpColor.withValues(alpha: 0.14),
              side: BorderSide(color: followUpColor.withValues(alpha: 0.4)),
              label: Text(
                s.followUpQuickNoteBtn,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: followUpColor,
                ),
              ),
              onPressed: () => openQuickNoteForm(context, vm),
            ),
            onTap: _handleFollowUpTap,
          ),
          const SizedBox(height: 16),

          // 4. OJT Logbook Card (Dimmed with "Yakında" badge at bottom)
          _buildModuleCard(
            key: const Key('hub_card_ojt_logbook'),
            theme: theme,
            title: s.moduleOjtTitle,
            subtitle: s.moduleOjtDesc,
            statusLine: s.comingSoon,
            icon: Icons.assignment_turned_in_outlined,
            accentColor: Colors.grey.shade600,
            dimmed: true,
            badge: ComingSoonBadge(label: s.comingSoon),
            onTap: () => _handleOjtTap(context),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleCard({
    required Key key,
    required ThemeData theme,
    required String title,
    required String subtitle,
    required String statusLine,
    required IconData icon,
    required Color accentColor,
    required bool dimmed,
    Widget? badge,
    required VoidCallback onTap,
  }) {
    return Opacity(
      opacity: dimmed ? 0.68 : 1.0,
      child: Card(
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: accentColor, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          ?badge,
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        statusLine,
                        style: TextStyle(
                          color: dimmed ? Colors.grey : accentColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: dimmed ? Colors.grey : accentColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

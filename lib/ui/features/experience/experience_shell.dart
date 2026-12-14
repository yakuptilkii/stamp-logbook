import 'package:flutter/material.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import '../settings/settings_screen.dart';
import 'experience_add_tab.dart';
import 'experience_export_tab.dart';
import 'experience_overview_tab.dart';
import 'experience_records_tab.dart';

class ExperienceShell extends StatelessWidget {
  final AppViewModel viewModel;

  const ExperienceShell({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final idx = viewModel.experienceTabIndex;
    final s = viewModel.strings;
    final category = viewModel.licenseCategory;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (idx != 0) {
          viewModel.setExperienceTabIndex(0);
        } else {
          viewModel.returnToHome();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('exp_home_btn'),
            icon: const Icon(Icons.home_outlined),
            tooltip: 'Ana Sayfa',
            onPressed: viewModel.returnToHome,
          ),
          title: Row(
            children: [
              const Text(
                'Experience',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 10),
              LogbookBadge(catalogCode: category),
            ],
          ),
          actions: [
            IconButton(
              key: const Key('exp_open_settings_btn'),
              icon: const Icon(Icons.settings_outlined),
              tooltip: s.settingsTitle,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SettingsScreen(viewModel: viewModel),
                  ),
                );
              },
            ),
          ],
        ),
        body: IndexedStack(
          index: idx,
          children: [
            ExperienceAddTab(viewModel: viewModel),
            ExperienceOverviewTab(viewModel: viewModel),
            ExperienceRecordsTab(viewModel: viewModel),
            ExperienceExportTab(viewModel: viewModel),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: idx,
          onDestinationSelected: viewModel.setExperienceTabIndex,
          height: 68,
          destinations: [
            NavigationDestination(
              key: const Key('exp_nav_tab_add'),
              icon: const Icon(Icons.add_task_outlined),
              selectedIcon: const Icon(Icons.add_task_rounded),
              label: s.tabAddWork,
            ),
            NavigationDestination(
              key: const Key('exp_nav_tab_overview'),
              icon: const Icon(Icons.analytics_outlined),
              selectedIcon: const Icon(Icons.analytics_rounded),
              label: s.tabOverview,
            ),
            NavigationDestination(
              key: const Key('exp_nav_tab_records'),
              icon: const Icon(Icons.list_alt_outlined),
              selectedIcon: const Icon(Icons.list_alt_rounded),
              label: s.tabRecords,
            ),
            NavigationDestination(
              key: const Key('exp_nav_tab_export'),
              icon: const Icon(Icons.ios_share_outlined),
              selectedIcon: const Icon(Icons.ios_share_rounded),
              label: s.tabExport,
            ),
          ],
        ),
      ),
    );
  }
}

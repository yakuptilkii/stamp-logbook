import 'package:flutter/material.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import '../add_work/add_work_tab.dart';
import '../export/export_tab.dart';
import '../progress/progress_tab.dart';
import '../records/my_records_tab.dart';
import '../settings/settings_screen.dart';

class HomeShell extends StatelessWidget {
  final AppViewModel viewModel;

  const HomeShell({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final idx = viewModel.currentTabIndex;
    final catalogCode = viewModel.activeLogbook?.catalog ?? viewModel.licenseCategory;
    final s = viewModel.strings;

    final tabTitles = [
      s.tabAddWork,
      s.tabProgress,
      s.tabRecords,
      s.tabLogbookExport,
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (idx != 0) {
          viewModel.setTabIndex(0);
        } else {
          viewModel.returnToHome();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('logbook_home_btn'),
            icon: const Icon(Icons.home_outlined),
            tooltip: 'Ana Sayfa',
            onPressed: viewModel.returnToHome,
          ),
          title: Row(
            children: [
              Text(
                'Logbook · ${tabTitles[idx]}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 10),
              LogbookBadge(catalogCode: catalogCode),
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
            AddWorkTab(viewModel: viewModel),
            ProgressTab(viewModel: viewModel),
            MyRecordsTab(viewModel: viewModel),
            ExportTab(viewModel: viewModel),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: idx,
          onDestinationSelected: viewModel.setTabIndex,
          height: 68,
          destinations: [
            NavigationDestination(
              key: const Key('nav_tab_add_work'),
              icon: const Icon(Icons.add_task_outlined),
              selectedIcon: const Icon(Icons.add_task_rounded),
              label: s.tabAddWork,
            ),
            NavigationDestination(
              key: const Key('nav_tab_progress'),
              icon: const Icon(Icons.donut_large_outlined),
              selectedIcon: const Icon(Icons.donut_large_rounded),
              label: s.tabProgress,
            ),
            NavigationDestination(
              key: const Key('nav_tab_records'),
              icon: const Icon(Icons.list_alt_outlined),
              selectedIcon: const Icon(Icons.list_alt_rounded),
              label: s.tabRecords,
            ),
            NavigationDestination(
              key: const Key('nav_tab_export'),
              icon: const Icon(Icons.table_view_outlined),
              selectedIcon: const Icon(Icons.table_view_rounded),
              label: s.tabLogbookExport,
            ),
          ],
        ),
      ),
    );
  }
}

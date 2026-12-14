import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../view_models/app_view_model.dart';
import '../settings/settings_screen.dart';
import 'followup_note_detail_screen.dart';
import 'followup_tabs.dart';

class FollowUpShell extends StatefulWidget {
  final AppViewModel viewModel;

  const FollowUpShell({super.key, required this.viewModel});

  @override
  State<FollowUpShell> createState() => _FollowUpShellState();
}

class _FollowUpShellState extends State<FollowUpShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPendingNoteOpen();
    });
  }

  void _checkPendingNoteOpen() {
    final pendingId = widget.viewModel.pendingFollowUpNoteIdToOpen;
    if (pendingId != null && mounted) {
      widget.viewModel.clearPendingFollowUpNoteId();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => FollowUpNoteDetailScreen(
            viewModel: widget.viewModel,
            noteId: pendingId,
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
        final vm = widget.viewModel;
        final idx = vm.followUpTabIndex;
        final s = vm.strings;

        return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (idx != 0) {
          vm.setFollowUpTabIndex(0);
        } else {
          vm.returnToHome();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('followup_home_btn'),
            icon: const Icon(Icons.home_outlined),
            tooltip: 'Ana Sayfa',
            onPressed: vm.returnToHome,
          ),
          title: Row(
            children: [
              const Icon(
                Icons.menu_book_rounded,
                color: AppTheme.followUpLightAmber,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                s.moduleFollowUpTitle,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          actions: [
            IconButton(
              key: const Key('followup_appbar_search_btn'),
              icon: const Icon(Icons.search_rounded),
              tooltip: s.tabFollowUpSearch,
              onPressed: () => vm.setFollowUpTabIndex(3),
            ),
            IconButton(
              key: const Key('followup_open_settings_btn'),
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
        body: IndexedStack(
          index: idx,
          children: [
            FollowUpNotesTab(viewModel: vm),
            FollowUpFaultsTab(viewModel: vm),
            FollowUpSectionsTab(viewModel: vm),
            FollowUpSearchTab(viewModel: vm),
          ],
        ),
        floatingActionButton: idx == 0
            ? FloatingActionButton.extended(
                key: const Key('followup_fab_add'),
                backgroundColor: AppTheme.followUpAmber,
                foregroundColor: Colors.white,
                onPressed: () => openQuickNoteForm(context, vm),
                label: Text(
                  s.followUpFabAddNote,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              )
            : (idx == 1
                ? FloatingActionButton.extended(
                    key: const Key('followup_fab_add_fault'),
                    backgroundColor: AppTheme.followUpAmber,
                    foregroundColor: Colors.white,
                    onPressed: () => openFollowUpFaultForm(context, vm),
                    label: Text(
                      s.followUpFabAddFault,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  )
                : null),
        bottomNavigationBar: NavigationBar(
          selectedIndex: idx,
          onDestinationSelected: vm.setFollowUpTabIndex,
          height: 68,
          destinations: [
            NavigationDestination(
              key: const Key('followup_nav_tab_notes'),
              icon: const Icon(Icons.sticky_note_2_outlined),
              selectedIcon: const Icon(Icons.sticky_note_2_rounded),
              label: s.tabFollowUpNotes,
            ),
            NavigationDestination(
              key: const Key('followup_nav_tab_faults'),
              icon: Badge(
                isLabelVisible: vm.dueFollowUpCount > 0,
                label: Text('${vm.dueFollowUpCount}'),
                child: const Icon(Icons.build_circle_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: vm.dueFollowUpCount > 0,
                label: Text('${vm.dueFollowUpCount}'),
                child: const Icon(Icons.build_circle_rounded),
              ),
              label: s.tabFollowUpFaults,
            ),
            NavigationDestination(
              key: const Key('followup_nav_tab_sections'),
              icon: const Icon(Icons.folder_outlined),
              selectedIcon: const Icon(Icons.folder_rounded),
              label: s.tabFollowUpSections,
            ),
            NavigationDestination(
              key: const Key('followup_nav_tab_search'),
              icon: const Icon(Icons.search_outlined),
              selectedIcon: const Icon(Icons.search_rounded),
              label: s.tabFollowUpSearch,
            ),
          ],
        ),
      ),
    );
      },
    );
  }
}

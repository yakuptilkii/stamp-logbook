import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/followup_models.dart';
import '../../../domain/models/logbook_models.dart';
import '../../../domain/models/progress_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import '../followup/followup_note_detail_screen.dart';
import 'entry_form_screen.dart';

class TaskDetailScreen extends StatefulWidget {
  final AppViewModel viewModel;
  final String taskId;

  const TaskDetailScreen({
    super.key,
    required this.viewModel,
    required this.taskId,
  });

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  List<EntryModel> _entries = const [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    setState(() => _isLoading = true);
    final list = await widget.viewModel.getEntriesForTask(widget.taskId);
    if (mounted) {
      setState(() {
        _entries = list;
        _isLoading = false;
      });
    }
  }

  TaskWithStatus? get _taskWithStatus {
    for (final item in widget.viewModel.allTasksWithStatus) {
      if (item.task.id == widget.taskId) return item;
    }
    return null;
  }

  Future<void> _handleDeleteEntry(EntryModel entry) async {
    String? replacementId;
    final otherEntries = _entries.where((e) => e.id != entry.id).toList();

    // Section 8.7 Rule 5:
    // "Aktif kayıt silinirse: o işin başka kaydı varsa kullanıcıya 'Hangisi aktif olsun?' diye sorulur (varsayılan: en yeni kayıt)."
    if (entry.aktifMi && otherEntries.isNotEmpty) {
      String selectedId = otherEntries.first.id;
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
                  'Aktif kaydı siliyorsun. Bu işin diğer kayıtlarından hangisi deftere yazılacak aktif kayıt olsun?',
                ),
                const SizedBox(height: 12),
                for (final candidate in otherEntries)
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
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${candidate.location} · ${candidate.acType} · ${candidate.supervisorName ?? ""}',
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
      if (confirmed != true) return;
      replacementId = selectedId;
    }

    final snapshot = await widget.viewModel.deleteEntry(
      entry.id,
      replacementActiveEntryId: replacementId,
    );
    await _loadEntries();

    if (!mounted || snapshot == null) return;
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
          onPressed: () async {
            await widget.viewModel.undoDeleteEntry(snapshot);
            await _loadEntries();
          },
        ),
      ),
    );
  }

  Future<void> _openAddEntryForm() async {
    final item = _taskWithStatus;
    if (item == null) return;
    final res = await Navigator.of(context).push<EntryFormResultAction>(
      MaterialPageRoute(
        builder: (_) => EntryFormScreen(
          viewModel: widget.viewModel,
          catalogTask: item,
        ),
      ),
    );
    await _loadEntries();
    if (res == EntryFormResultAction.continueWithSameDetails && mounted) {
      Navigator.of(context).pop(res);
    }
  }

  Future<void> _openEditEntryForm(EntryModel entry) async {
    final item = _taskWithStatus;
    if (item == null) return;
    await Navigator.of(context).push<EntryFormResultAction>(
      MaterialPageRoute(
        builder: (_) => EntryFormScreen(
          viewModel: widget.viewModel,
          catalogTask: item,
          existingEntry: entry,
        ),
      ),
    );
    await _loadEntries();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = _taskWithStatus;

    return Scaffold(
      appBar: AppBar(
        title: const Text('İş Detayı ve Kayıtlar'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: LogbookBadge(
              catalogCode: widget.viewModel.activeLogbook?.catalog ?? 'B1',
            ),
          ),
        ],
      ),
      body: item == null
          ? const Center(child: Text('İş bulunamadı.'))
          : Column(
              children: [
                // Header card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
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
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBlue,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${item.chapter.ataNo}-00 / ${item.task.no}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.chapter.ad,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TaskTypeChip(taskType: item.task.isTipi),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.task.aciklama,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _entries.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  'Bu iş için henüz kayıt bulunmuyor.',
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _entries.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (ctx, index) {
                                final entry = _entries[index];
                                return _buildEntryCard(theme, entry);
                              },
                            ),
                ),

                // Bottom "+ Bu işe yeni kayıt ekle" button (Section 8.7)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color,
                    border: Border(
                      top: BorderSide(
                        color: Colors.grey.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: ElevatedButton.icon(
                      key: const Key('add_another_entry_btn'),
                      onPressed: _openAddEntryForm,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('+ Bu işe yeni kayıt ekle'),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildEntryCard(ThemeData theme, EntryModel entry) {
    final isActive = entry.aktifMi;
    return Container(
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive ? AppTheme.activeGreen : Colors.grey.shade400,
          width: isActive ? 2.2 : 1,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EntryStatusBadge(
                isActive: isActive,
                detailedLabel: isActive,
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                tooltip: 'Düzenle',
                onPressed: () => _openEditEntryForm(entry),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: Colors.redAccent,
                ),
                tooltip: 'Sil',
                onPressed: () => _handleDeleteEntry(entry),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 16),
              const SizedBox(width: 6),
              Text(
                DateFormatter.toUiDate(entry.tarih),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 14),
              const Icon(Icons.airplanemode_active_rounded, size: 16),
              const SizedBox(width: 6),
              Text(
                '${entry.registration} (${entry.acType})',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Location: ${entry.location} · Onaylayıcı: ${entry.supervisorName ?? "-"}',
            style: theme.textTheme.bodyMedium,
          ),
          if (entry.kayitRef.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Ref: ${entry.kayitRef}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          FutureBuilder<List<FollowUpNoteModel>>(
            future: widget.viewModel.getLinkedFollowUpNotes(
              targetType: FollowUpLinkTargetType.logbookEntry,
              targetId: entry.id,
            ),
            builder: (context, snapshot) {
              final linked = snapshot.data ?? const [];
              if (linked.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Wrap(
                  spacing: 6,
                  children: linked
                      .map(
                        (n) => ActionChip(
                          avatar: const Icon(
                            Icons.menu_book_rounded,
                            size: 15,
                            color: AppTheme.followUpAmber,
                          ),
                          label: Text(n.title),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => FollowUpNoteDetailScreen(
                                  viewModel: widget.viewModel,
                                  noteId: n.id,
                                ),
                              ),
                            );
                          },
                        ),
                      )
                      .toList(),
                ),
              );
            },
          ),
          if (entry.photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: entry.photos.map((photo) {
                return GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => FullScreenPhotoViewer(
                          filePath: photo.dosyaYolu,
                        ),
                      ),
                    );
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 64,
                      height: 64,
                      color: Colors.black12,
                      child: File(photo.dosyaYolu).existsSync()
                          ? Image.file(
                              File(photo.dosyaYolu),
                              fit: BoxFit.cover,
                              cacheWidth: 240,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.camera_alt_outlined),
                            )
                          : const Icon(Icons.camera_alt_outlined),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (!isActive) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: Key('make_active_btn_${entry.id}'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                  foregroundColor: AppTheme.activeGreen,
                  side: const BorderSide(color: AppTheme.activeGreen),
                ),
                onPressed: () async {
                  await widget.viewModel.setActiveEntry(entry.id);
                  await _loadEntries();
                },
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('Aktif yap'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

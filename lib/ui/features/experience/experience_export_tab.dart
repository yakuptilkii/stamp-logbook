import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/share_helper.dart';
import '../../../domain/models/experience_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import '../settings/settings_screen.dart';
import 'experience_item_form_screen.dart';

enum ExperienceExportScope {
  all,
  filtered,
  dateRange,
}

class ExperienceExportTab extends StatefulWidget {
  final AppViewModel viewModel;

  const ExperienceExportTab({super.key, required this.viewModel});

  @override
  State<ExperienceExportTab> createState() => _ExperienceExportTabState();
}

class _ExperienceExportTabState extends State<ExperienceExportTab> {
  ExperienceExportScope _scope = ExperienceExportScope.all;
  ExperienceExcelSortOrder _sortOrder = ExperienceExcelSortOrder.byChapter;
  DateTime? _customStart;
  DateTime? _customEnd;
  bool _isBusy = false;
  String? _lastExportFileName;

  // Gallery filter state
  String _galleryAtaFilter = '';

  List<ExperienceItemModel> _resolveTargetItems() {
    final vm = widget.viewModel;
    switch (_scope) {
      case ExperienceExportScope.all:
        return vm.experienceItems;
      case ExperienceExportScope.filtered:
        return vm.filteredExperienceItems;
      case ExperienceExportScope.dateRange:
        return vm.experienceItems.where((item) {
          if (_customStart != null) {
            final s = DateFormatter.toIsoDate(_customStart!);
            if (DateFormatter.toIsoDate(item.tarih).compareTo(s) < 0) {
              return false;
            }
          }
          if (_customEnd != null) {
            final e = DateFormatter.toIsoDate(_customEnd!);
            if (DateFormatter.toIsoDate(item.tarih).compareTo(e) > 0) {
              return false;
            }
          }
          return true;
        }).toList();
    }
  }

  Future<void> _ensureNamePromptBeforeFirstExcel() async {
    final vm = widget.viewModel;
    if (vm.profile.adSoyad.trim().isNotEmpty) return;

    final s = vm.strings;
    final savedName = await showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        builder: (ctx, ctrls) => AlertDialog(
          title: Text(s.askNameForExportTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.askNameForExportBody),
              const SizedBox(height: 12),
              TextField(
                key: const Key('export_prompt_name_input'),
                controller: ctrls[0],
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad',
                  hintText: 'Örn: Ad Soyad',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(''),
              child: const Text('Şimdi değil'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
              onPressed: () => Navigator.of(ctx).pop(ctrls[0].text.trim()),
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );

    if (savedName != null && savedName.isNotEmpty) {
      await vm.updateProfile(vm.profile.copyWith(adSoyad: savedName));
    }
  }

  Future<void> _handleExcelExport() async {
    if (_isBusy) return;
    final items = _resolveTargetItems();
    if (items.isEmpty) return;

    await _ensureNamePromptBeforeFirstExcel();
    if (!mounted) return;

    setState(() => _isBusy = true);
    try {
      final vm = widget.viewModel;
      final res = await vm.generateExperienceExcelOutput(
        items: items,
        sortOrder: _sortOrder,
      );
      final dir = await getApplicationDocumentsDirectory();
      final savedFile = await vm.excelService.saveToFile(res, dir);
      if (!mounted) return;
      setState(() => _lastExportFileName = res.fileName);

      try {
        await shareSafely(
          context: context,
          files: [XFile(savedFile.path)],
          title: res.fileName,
        );
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Excel hazırlandı: ${res.fileName}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handlePhotosZipExport() async {
    if (_isBusy) return;
    final items = _resolveTargetItems();
    final hasAnyPhoto = items.any((i) => i.photos.isNotEmpty);
    if (!hasAnyPhoto) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seçili kayıtlarda dışa aktarılacak fotoğraf yok.'),
        ),
      );
      return;
    }

    setState(() => _isBusy = true);
    try {
      final vm = widget.viewModel;
      final res = await vm.generateExperiencePhotosZipOutput(items);
      final dir = await getApplicationDocumentsDirectory();
      final savedFile = await vm.excelService.saveToFile(res, dir);
      if (!mounted) return;
      setState(() => _lastExportFileName = res.fileName);

      try {
        await shareSafely(
          context: context,
          files: [XFile(savedFile.path)],
          title: res.fileName,
        );
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Görsel ZIP hazırlandı: ${res.fileName}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _pickExportDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000, 1, 1),
      lastDate: now,
    );
    if (range != null && mounted) {
      setState(() {
        _customStart = range.start;
        _customEnd = range.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final s = vm.strings;
    final targetItems = _resolveTargetItems();

    // Collect all photos with their parent item for Gallery
    final galleryEntries = <({PhotoModel photo, ExperienceItemModel item})>[];
    for (final item in vm.experienceItems) {
      if (_galleryAtaFilter.isNotEmpty && item.ataCode != _galleryAtaFilter) {
        continue;
      }
      for (final p in item.photos) {
        galleryEntries.add((photo: p, item: item));
      }
    }

    final photoAtaOptions = vm.experienceItems
        .where((i) => i.photos.isNotEmpty)
        .map((i) => i.ataCode)
        .toSet()
        .toList()
      ..sort();

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // 1. Excel Export Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.excelExportTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text('Tüm Item\'lar (${vm.experienceItems.length})'),
                            selected: _scope == ExperienceExportScope.all,
                            onSelected: (_) =>
                                setState(() => _scope = ExperienceExportScope.all),
                          ),
                          ChoiceChip(
                            label: Text(
                              'Kayıtlarım Filtresi (${vm.filteredExperienceItems.length})',
                            ),
                            selected: _scope == ExperienceExportScope.filtered,
                            onSelected: (_) => setState(
                              () => _scope = ExperienceExportScope.filtered,
                            ),
                          ),
                          ChoiceChip(
                            label: const Text('Tarih Aralığı'),
                            selected: _scope == ExperienceExportScope.dateRange,
                            onSelected: (_) {
                              setState(
                                () => _scope = ExperienceExportScope.dateRange,
                              );
                              if (_customStart == null) {
                                _pickExportDateRange();
                              }
                            },
                          ),
                        ],
                      ),
                      if (_scope == ExperienceExportScope.dateRange) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _pickExportDateRange,
                          icon: const Icon(Icons.date_range_rounded, size: 18),
                          label: Text(
                            _customStart != null && _customEnd != null
                                ? '${DateFormatter.toUiDate(_customStart!)} – ${DateFormatter.toUiDate(_customEnd!)}'
                                : 'Tarih Aralığı Seç',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SegmentedButton<ExperienceExcelSortOrder>(
                        segments: const [
                          ButtonSegment(
                            value: ExperienceExcelSortOrder.byChapter,
                            icon: Icon(Icons.folder_outlined),
                            label: Text('Chapter Sırası'),
                          ),
                          ButtonSegment(
                            value: ExperienceExcelSortOrder.byDate,
                            icon: Icon(Icons.schedule_rounded),
                            label: Text('Tarih Sırası'),
                          ),
                        ],
                        selected: {_sortOrder},
                        onSelectionChanged: (sel) {
                          setState(() => _sortOrder = sel.first);
                        },
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        key: const Key('exp_generate_excel_btn'),
                        onPressed:
                            targetItems.isEmpty || _isBusy ? null : _handleExcelExport,
                        icon: const Icon(Icons.table_view_rounded),
                        label: Text(
                          'Experience Excel İndir (${targetItems.length} item)',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. Photos ZIP Export Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.photosZipTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Seçili item fotoğraflarını anlamlı dosya adlarıyla (YYYYMMDD_ATA32_TC-JNA_...) tek ZIP olarak dışa aktarır.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('exp_generate_photos_zip_btn'),
                        onPressed: targetItems.isEmpty || _isBusy
                            ? null
                            : _handlePhotosZipExport,
                        icon: const Icon(Icons.folder_zip_outlined),
                        label: const Text('Görselleri ZIP Olarak İndir'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              if (_lastExportFileName != null) ...[
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.check_circle_rounded,
                      color: AppTheme.activeGreen,
                    ),
                    title: Text(
                      _lastExportFileName!,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 3. Photo Gallery Header (Section 5.5 Tab 4)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${s.galleryTitle} (${galleryEntries.length})',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (photoAtaOptions.isNotEmpty)
                            DropdownButton<String>(
                              value: _galleryAtaFilter,
                              underline: const SizedBox.shrink(),
                              items: [
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text('Tüm Chapter\'lar'),
                                ),
                                ...photoAtaOptions.map(
                                  (code) => DropdownMenuItem(
                                    value: code,
                                    child: Text('ATA $code'),
                                  ),
                                ),
                              ],
                              onChanged: (v) {
                                setState(() => _galleryAtaFilter = v ?? '');
                              },
                            ),
                        ],
                      ),
                      if (galleryEntries.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text('Henüz item fotoğrafı bulunmuyor.'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (galleryEntries.isNotEmpty) const SizedBox(height: 10),
            ]),
          ),
        ),
        if (galleryEntries.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              delegate: SliverChildBuilderDelegate(
                (ctx, idx) {
                  final entry = galleryEntries[idx];
                  final file = File(entry.photo.dosyaYolu);
                  return GestureDetector(
                    key: Key('exp_gallery_thumb_$idx'),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => FullScreenPhotoViewer(
                            filePath: entry.photo.dosyaYolu,
                            goToItemLabel: s.goToItem,
                            onGoToItem: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ExperienceItemFormScreen(
                                    viewModel: vm,
                                    existingItem: entry.item,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(
                            file,
                            fit: BoxFit.cover,
                            cacheWidth: 320,
                            errorBuilder: (_, _, _) => Container(
                              color: Colors.grey.shade300,
                              child: const Icon(Icons.image_outlined),
                            ),
                          ),
                          Positioned(
                            left: 4,
                            bottom: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'ATA ${entry.item.ataCode}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: galleryEntries.length,
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(
            child: Card(
              child: ListTile(
                key: const Key('exp_backup_shortcut_tile'),
                leading: const Icon(
                  Icons.archive_outlined,
                  color: AppTheme.primaryBlue,
                ),
                title: Text(
                  s.backupShortcutTitle,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text(
                  'Ayarlar → Yedekleme ve Geri Yükleme (.zip) ekranını aç',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SettingsScreen(viewModel: vm),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

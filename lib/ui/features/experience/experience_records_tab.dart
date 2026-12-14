import 'dart:async';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/share_helper.dart';
import '../../../domain/models/experience_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import 'experience_item_form_screen.dart';

class ExperienceRecordsTab extends StatefulWidget {
  final AppViewModel viewModel;

  const ExperienceRecordsTab({super.key, required this.viewModel});

  @override
  State<ExperienceRecordsTab> createState() => _ExperienceRecordsTabState();
}

class _ExperienceRecordsTabState extends State<ExperienceRecordsTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  int _filterSeq = 0;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = widget.viewModel.experienceFilter.searchQuery;
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _updateSearch(String val, {bool immediate = false}) {
    _searchDebounce?.cancel();
    final seq = ++_filterSeq;
    void apply() {
      if (!mounted || seq != _filterSeq) return;
      final current = widget.viewModel.experienceFilter;
      widget.viewModel.updateExperienceFilter(
        current.copyWith(searchQuery: val),
      );
    }

    if (immediate) {
      apply();
    } else {
      _searchDebounce = Timer(const Duration(milliseconds: 250), apply);
    }
  }

  Future<void> _showMultiSelectDialog({
    required String title,
    required List<String> availableOptions,
    required Set<String> currentSelected,
    Map<String, String>? displayLabels,
    required ValueChanged<Set<String>> onApply,
  }) async {
    final working = Set<String>.from(currentSelected);
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: double.maxFinite,
            child: availableOptions.isEmpty
                ? const Text('Kayıtlarda bu alan için değer bulunmuyor.')
                : ListView(
                    shrinkWrap: true,
                    children: availableOptions.map((opt) {
                      final checked = working.contains(opt);
                      return CheckboxListTile(
                        dense: true,
                        value: checked,
                        title: Text(displayLabels?[opt] ?? opt),
                        onChanged: (v) {
                          setDialogState(() {
                            if (v == true) {
                              working.add(opt);
                            } else {
                              working.remove(opt);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => setDialogState(working.clear),
              child: const Text('Temizle'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
              onPressed: () => Navigator.of(ctx).pop(working),
              child: const Text('Uygula'),
            ),
          ],
        ),
      ),
    );
    if (result != null) {
      onApply(result);
    }
  }

  Future<void> _showDateRangeSheet() async {
    final vm = widget.viewModel;
    final filter = vm.experienceFilter;
    final now = DateTime.now();

    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Tümü'),
              onTap: () => Navigator.of(ctx).pop('all'),
            ),
            ListTile(
              title: const Text('Son 1 ay'),
              onTap: () => Navigator.of(ctx).pop('1m'),
            ),
            ListTile(
              title: const Text('Son 6 ay'),
              onTap: () => Navigator.of(ctx).pop('6m'),
            ),
            ListTile(
              title: const Text('Son 1 yıl'),
              onTap: () => Navigator.of(ctx).pop('1y'),
            ),
            ListTile(
              title: const Text('Özel tarih aralığı seç...'),
              onTap: () => Navigator.of(ctx).pop('custom'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    if (choice == 'all') {
      await vm.updateExperienceFilter(
        filter.copyWith(clearStartDate: true, clearEndDate: true),
      );
    } else if (choice == '1m') {
      await vm.updateExperienceFilter(
        filter.copyWith(
          startDate: now.subtract(const Duration(days: 30)),
          endDate: now,
        ),
      );
    } else if (choice == '6m') {
      await vm.updateExperienceFilter(
        filter.copyWith(
          startDate: now.subtract(const Duration(days: 180)),
          endDate: now,
        ),
      );
    } else if (choice == '1y') {
      await vm.updateExperienceFilter(
        filter.copyWith(
          startDate: now.subtract(const Duration(days: 365)),
          endDate: now,
        ),
      );
    } else if (choice == 'custom') {
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000, 1, 1),
        lastDate: now,
      );
      if (range != null) {
        await vm.updateExperienceFilter(
          filter.copyWith(startDate: range.start, endDate: range.end),
        );
      }
    }
  }

  Future<void> _showOtherFiltersDialog() async {
    final vm = widget.viewModel;
    final filter = vm.experienceFilter;
    bool? hasPhotos = filter.hasPhotos;
    bool onlyIncomplete = filter.onlyIncomplete;
    final sources = Set<ExperienceSource>.from(filter.sources);

    final applied = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Diğer Filtreler'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Görsel Durumu',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Tümü'),
                      selected: hasPhotos == null,
                      onSelected: (_) =>
                          setDialogState(() => hasPhotos = null),
                    ),
                    ChoiceChip(
                      label: const Text('Sadece Görselli'),
                      selected: hasPhotos == true,
                      onSelected: (_) =>
                          setDialogState(() => hasPhotos = true),
                    ),
                    ChoiceChip(
                      label: const Text('Görselsiz'),
                      selected: hasPhotos == false,
                      onSelected: (_) =>
                          setDialogState(() => hasPhotos = false),
                    ),
                  ],
                ),
                const Divider(height: 24),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: onlyIncomplete,
                  title: const Text('Sadece Eksik Alanlı Olanlar'),
                  onChanged: (v) =>
                      setDialogState(() => onlyIncomplete = v ?? false),
                ),
                const Divider(height: 24),
                const Text(
                  'Kaynak',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: sources.contains(ExperienceSource.manual),
                  title: const Text('Manuel'),
                  onChanged: (v) {
                    setDialogState(() {
                      if (v == true) {
                        sources.add(ExperienceSource.manual);
                      } else {
                        sources.remove(ExperienceSource.manual);
                      }
                    });
                  },
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: sources.contains(ExperienceSource.scan),
                  title: const Text('Tarama'),
                  onChanged: (v) {
                    setDialogState(() {
                      if (v == true) {
                        sources.add(ExperienceSource.scan);
                      } else {
                        sources.remove(ExperienceSource.scan);
                      }
                    });
                  },
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: sources.contains(ExperienceSource.logbook),
                  title: const Text('Logbook'),
                  onChanged: (v) {
                    setDialogState(() {
                      if (v == true) {
                        sources.add(ExperienceSource.logbook);
                      } else {
                        sources.remove(ExperienceSource.logbook);
                      }
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Uygula'),
            ),
          ],
        ),
      ),
    );

    if (applied == true) {
      await vm.updateExperienceFilter(
        filter.copyWith(
          hasPhotos: hasPhotos,
          clearHasPhotos: hasPhotos == null,
          onlyIncomplete: onlyIncomplete,
          sources: sources,
        ),
      );
    }
  }

  Future<void> _exportFilteredResults() async {
    if (_isExporting) return;
    final vm = widget.viewModel;
    final items = vm.filteredExperienceItems;
    if (items.isEmpty) return;

    setState(() => _isExporting = true);
    try {
      final result = await vm.generateExperienceExcelOutput(
        items: items,
        sortOrder: vm.experienceFilter.sortOrder == ExperienceSortOrder.ataAsc
            ? ExperienceExcelSortOrder.byChapter
            : ExperienceExcelSortOrder.byDate,
      );
      final dir = await getApplicationDocumentsDirectory();
      final savedFile = await vm.excelService.saveToFile(result, dir);
      try {
        if (mounted) {
          await shareSafely(
            context: context,
            files: [XFile(savedFile.path)],
            title: result.fileName,
          );
        }
      } catch (_) {}
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Excel hazırlandı: ${result.fileName}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final s = vm.strings;
    final allItems = vm.experienceItems;
    final filtered = vm.filteredExperienceItems;
    final filter = vm.experienceFilter;

    // Populate filter choices ONLY from existing values (Section 5.5 Tab 3) in one pass.
    final modelSet = <String>{};
    final regSet = <String>{};
    final locSet = <String>{};
    final ataSet = <String>{};
    final supSet = <String>{};
    for (final e in allItems) {
      final m = e.acModel.trim();
      if (m.isNotEmpty) modelSet.add(m);
      final r = e.acReg.trim();
      if (r.isNotEmpty) regSet.add(r);
      final l = e.location.trim();
      if (l.isNotEmpty) locSet.add(l);
      final a = e.ataCode.trim();
      if (a.isNotEmpty) ataSet.add(a);
      final sup = e.supervisorId.trim();
      if (sup.isNotEmpty) supSet.add(sup);
    }
    final availableModels = modelSet.toList()..sort();
    final availableRegs = regSet.toList()..sort();
    final availableLocs = locSet.toList()..sort();
    final availableAtaCodes = ataSet.toList()..sort();
    final availableSupIds = supSet.toList();
    final supNameMap = {
      for (final sup in vm.supervisors) sup.id: sup.adSoyad,
    };

    return Column(
      children: [
        // Search Bar & Filter Chips Header
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            border: Border(
              bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('exp_records_search_input'),
                controller: _searchCtrl,
                onChanged: _updateSearch,
                decoration: InputDecoration(
                  hintText: s.searchPlaceholder,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            _updateSearch('', immediate: true);
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (availableAtaCodes.isNotEmpty) ...[
                      FilterChip(
                        key: const Key('exp_filter_ata_chip'),
                        label: Text(
                          filter.ataCodes.isEmpty
                              ? 'ATA Chapter'
                              : 'ATA (${filter.ataCodes.length})',
                        ),
                        selected: filter.ataCodes.isNotEmpty,
                        onSelected: (_) => _showMultiSelectDialog(
                          title: 'ATA Chapter Seç',
                          availableOptions: availableAtaCodes,
                          currentSelected: filter.ataCodes,
                          onApply: (sel) => vm.updateExperienceFilter(
                            filter.copyWith(ataCodes: sel),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (availableModels.isNotEmpty) ...[
                      FilterChip(
                        key: const Key('exp_filter_model_chip'),
                        label: Text(
                          filter.acModels.isEmpty
                              ? 'Uçak Modeli'
                              : 'Model (${filter.acModels.length})',
                        ),
                        selected: filter.acModels.isNotEmpty,
                        onSelected: (_) => _showMultiSelectDialog(
                          title: 'Uçak Modeli Seç',
                          availableOptions: availableModels,
                          currentSelected: filter.acModels,
                          onApply: (sel) => vm.updateExperienceFilter(
                            filter.copyWith(acModels: sel),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (availableRegs.isNotEmpty) ...[
                      FilterChip(
                        key: const Key('exp_filter_reg_chip'),
                        label: Text(
                          filter.acRegs.isEmpty
                              ? 'Tescil'
                              : 'Tescil (${filter.acRegs.length})',
                        ),
                        selected: filter.acRegs.isNotEmpty,
                        onSelected: (_) => _showMultiSelectDialog(
                          title: 'Uçak Tescili Seç',
                          availableOptions: availableRegs,
                          currentSelected: filter.acRegs,
                          onApply: (sel) => vm.updateExperienceFilter(
                            filter.copyWith(acRegs: sel),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (availableSupIds.isNotEmpty) ...[
                      FilterChip(
                        key: const Key('exp_filter_sup_chip'),
                        label: Text(
                          filter.supervisorIds.isEmpty
                              ? 'Onaylayıcı'
                              : 'Onaylayıcı (${filter.supervisorIds.length})',
                        ),
                        selected: filter.supervisorIds.isNotEmpty,
                        onSelected: (_) => _showMultiSelectDialog(
                          title: 'Onaylayıcı Seç',
                          availableOptions: availableSupIds,
                          currentSelected: filter.supervisorIds,
                          displayLabels: supNameMap,
                          onApply: (sel) => vm.updateExperienceFilter(
                            filter.copyWith(supervisorIds: sel),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (availableLocs.isNotEmpty) ...[
                      FilterChip(
                        key: const Key('exp_filter_loc_chip'),
                        label: Text(
                          filter.locations.isEmpty
                              ? 'Location'
                              : 'Location (${filter.locations.length})',
                        ),
                        selected: filter.locations.isNotEmpty,
                        onSelected: (_) => _showMultiSelectDialog(
                          title: 'Location Seç',
                          availableOptions: availableLocs,
                          currentSelected: filter.locations,
                          onApply: (sel) => vm.updateExperienceFilter(
                            filter.copyWith(locations: sel),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    FilterChip(
                      key: const Key('exp_filter_date_chip'),
                      label: Text(
                        filter.startDate != null || filter.endDate != null
                            ? 'Tarih Seçili'
                            : 'Tarih Aralığı',
                      ),
                      selected:
                          filter.startDate != null || filter.endDate != null,
                      onSelected: (_) => _showDateRangeSheet(),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      key: const Key('exp_filter_other_chip'),
                      label: const Text('Diğer'),
                      selected: filter.hasPhotos != null ||
                          filter.onlyIncomplete ||
                          filter.sources.isNotEmpty,
                      onSelected: (_) => _showOtherFiltersDialog(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Result count, Clear filters, and Sort selector
              Row(
                children: [
                  Text(
                    '${filtered.length} sonuç',
                    key: const Key('exp_records_count_text'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  if (filter.hasAnyActiveFilter) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      key: const Key('exp_clear_filters_btn'),
                      onPressed: () {
                        _searchCtrl.clear();
                        vm.clearExperienceFilter();
                      },
                      child: const Text('Filtreleri temizle'),
                    ),
                  ],
                  const Spacer(),
                  DropdownButton<ExperienceSortOrder>(
                    key: const Key('exp_sort_dropdown'),
                    value: filter.sortOrder,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(
                        value: ExperienceSortOrder.dateDesc,
                        child: Text(
                          'Tarih (yeni→eski)',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                      DropdownMenuItem(
                        value: ExperienceSortOrder.dateAsc,
                        child: Text(
                          'Tarih (eski→yeni)',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                      DropdownMenuItem(
                        value: ExperienceSortOrder.ataAsc,
                        child: Text(
                          'Chapter (ATA)',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                    onChanged: (ord) {
                      if (ord != null) {
                        vm.updateExperienceFilter(
                          filter.copyWith(sortOrder: ord),
                        );
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),

        // Filtered Items List
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text('Kriterlere uygun kayıt bulunamadı.'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (ctx, idx) {
                    final item = filtered[idx];
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ExperienceItemFormScreen(
                                viewModel: vm,
                                existingItem: item,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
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
                                      color: AppTheme.primaryBlue.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'ATA ${item.ataCode}',
                                      style: const TextStyle(
                                        color: AppTheme.primaryBlue,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    DateFormatter.toUiDate(item.tarih),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (item.isFromLogbook) ...[
                                    const LogbookSourceBadge(),
                                    const SizedBox(width: 6),
                                  ],
                                  if (item.isIncomplete)
                                    IncompleteBadge(label: s.incompleteBadge),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item.description,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                [
                                  if (item.acReg.isNotEmpty) item.acReg,
                                  if (item.acModel.isNotEmpty) item.acModel,
                                  if (item.location.isNotEmpty) item.location,
                                  if (item.refNo.isNotEmpty) item.refNo,
                                  if (item.durationHours != null)
                                    '${item.durationHours!.toStringAsFixed(1)} h',
                                  if (item.supervisorName != null &&
                                      item.supervisorName!.isNotEmpty)
                                    item.supervisorName!,
                                ].join(' · '),
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Bottom Button: "Bu sonuçları dışa aktar" (Section 5.5 Tab 3)
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            border: Border(
              top: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
            ),
          ),
          child: OutlinedButton.icon(
            key: const Key('exp_export_filtered_btn'),
            onPressed:
                filtered.isEmpty || _isExporting ? null : _exportFilteredResults,
            icon: const Icon(Icons.file_download_outlined),
            label: Text('${s.exportTheseResults} (${filtered.length})'),
          ),
        ),
      ],
    );
  }
}

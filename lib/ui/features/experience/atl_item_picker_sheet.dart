import 'package:flutter/material.dart';

import '../../../core/utils/date_formatter.dart';
import '../../../data/services/task_card_extractor.dart';
import '../../core/app_theme.dart';

/// Faz 2: Bir ATL sayfasında birden fazla geçerli bakım maddesi bulunduğunda
/// kullanıcının hangilerini deftere ekleyeceğini seçmesini sağlayan alt pencere.
class AtlItemPickerSheet extends StatefulWidget {
  final String detectedProfile;
  final List<TaskCardExtractionResult> items;
  final List<String> ignoredReasons;

  const AtlItemPickerSheet({
    super.key,
    required this.detectedProfile,
    required this.items,
    this.ignoredReasons = const [],
  });

  @override
  State<AtlItemPickerSheet> createState() => _AtlItemPickerSheetState();
}

class _AtlItemPickerSheetState extends State<AtlItemPickerSheet> {
  late final Set<int> _selectedIndices;

  @override
  void initState() {
    super.initState();
    _selectedIndices = {
      for (var i = 0; i < widget.items.length; i++) i,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.checklist_rounded,
                  color: AppTheme.primaryBlue,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'ATL Sayfasında ${widget.items.length} Madde Bulundu',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Eklemek istediğin maddeleri seç. Her madde onay ekranından geçecek.',
              style: theme.textTheme.bodySmall,
            ),
            if (widget.ignoredReasons.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Atlananlar: ${widget.ignoredReasons.join(' · ')}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, idx) {
                  final item = widget.items[idx];
                  final checked = _selectedIndices.contains(idx);
                  final ata = item.ataChapter.value ?? '—';
                  final ref = item.recordRef.value ?? '';
                  final desc = item.description.value ?? '(Açıklama okunamadı)';
                  final metaParts = [
                    if (ref.isNotEmpty) ref,
                    if (item.location.value != null) item.location.value!,
                    if (item.date.value != null)
                      DateFormatter.toUiDate(item.date.value!),
                    if (item.approverStamp.value != null)
                      'Mühür: ${item.approverStamp.value!}',
                  ];
                  return Card(
                    key: Key('atl_picker_item_$idx'),
                    margin: EdgeInsets.zero,
                    child: CheckboxListTile(
                      value: checked,
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedIndices.add(idx);
                          } else {
                            _selectedIndices.remove(idx);
                          }
                        });
                      },
                      title: Text(
                        'Madde ${item.itemIndex} · ATA $ata',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Text(
                            desc,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (metaParts.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              metaParts.join(' · '),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.primaryBlue,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              key: const Key('atl_picker_confirm_btn'),
              onPressed: _selectedIndices.isEmpty
                  ? null
                  : () {
                      final sorted = _selectedIndices.toList()..sort();
                      Navigator.of(context).pop(
                        [for (final i in sorted) widget.items[i]],
                      );
                    },
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(
                'Seçilenleri İncele (${_selectedIndices.length})',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

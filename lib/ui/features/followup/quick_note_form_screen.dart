import 'package:flutter/material.dart';
import '../../../domain/models/followup_models.dart';
import '../../core/app_theme.dart';
import '../../view_models/app_view_model.dart';

/// Rapor 3 Bölüm 2 & Rapor 5 Bölüm 2.1:
/// Chapter, Alt Başlık, Not ve isteğe bağlı Uçak Tescili (Tail Memory) alanlarından
/// oluşan sade "Hızlı Not" ekranı.
class QuickNoteFormScreen extends StatefulWidget {
  final AppViewModel viewModel;
  final FollowUpNoteModel? existingNote;
  final String? initialAtaChapter;
  final String? initialRegistration;

  const QuickNoteFormScreen({
    super.key,
    required this.viewModel,
    this.existingNote,
    this.initialAtaChapter,
    this.initialRegistration,
  });

  @override
  State<QuickNoteFormScreen> createState() => _QuickNoteFormScreenState();
}

class _QuickNoteFormScreenState extends State<QuickNoteFormScreen> {
  late String _selectedAta;
  late TextEditingController _regCtrl;
  late TextEditingController _subtitleCtrl;
  late TextEditingController _noteCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingNote;
    _selectedAta = existing?.ataChapter ?? widget.initialAtaChapter ?? '';
    _regCtrl = TextEditingController(
      text: (existing?.registration ?? widget.initialRegistration ?? '')
          .trim()
          .toUpperCase(),
    );
    _subtitleCtrl = TextEditingController(text: existing?.title ?? '');
    final existingBody = (existing?.solution.trim().isNotEmpty ?? false)
        ? existing!.solution
        : (existing?.symptom ?? '');
    _noteCtrl = TextEditingController(text: existingBody);
  }

  @override
  void dispose() {
    _regCtrl.dispose();
    _subtitleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveQuickNote() async {
    if (_isSaving) return;
    final vm = widget.viewModel;
    final isTr = vm.strings.isTr;
    final subtitle = _subtitleCtrl.text.trim();
    final noteBody = _noteCtrl.text.trim();
    final registration = _regCtrl.text.trim().toUpperCase();

    if (subtitle.isEmpty && noteBody.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isTr
                ? 'Lütfen Alt Başlık veya Not alanını doldurun.'
                : 'Please fill in the Subtitle or Note field.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final effectiveTitle = subtitle.isNotEmpty
          ? subtitle
          : (noteBody.length > 48
              ? '${noteBody.substring(0, 48)}…'
              : noteBody);
      final saved = await vm.saveQuickNote(
        existingId: widget.existingNote?.id,
        ataChapter: _selectedAta.trim(),
        registration: registration,
        subtitle: effectiveTitle,
        noteText: noteBody,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isTr ? 'Hızlı not kaydedildi.' : 'Quick note saved.',
          ),
        ),
      );
      Navigator.of(context).pop(saved);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final isTr = vm.strings.isTr;
    final chapters = vm.ataChapters;
    final hasValidAta = chapters.any((c) => c.ataCode == _selectedAta);
    final quickPickRegs = vm.availableQuickPickRegistrations;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingNote != null
              ? (isTr ? 'Hızlı Notu Düzenle' : 'Edit Quick Note')
              : (isTr ? 'Hızlı Not' : 'Quick Note'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. ALAN: Chapter (İlgili ATA Chapter seçimi)
                  DropdownButtonFormField<String>(
                    key: const Key('quick_note_chapter_dropdown'),
                    initialValue: hasValidAta ? _selectedAta : '',
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: isTr ? 'Chapter' : 'Chapter',
                      prefixIcon: const Icon(Icons.folder_outlined),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(
                          isTr ? 'Genel (Chapter Seçilmedi)' : 'General',
                        ),
                      ),
                      ...chapters.map(
                        (c) => DropdownMenuItem(
                          value: c.ataCode,
                          child: Text(
                            'ATA ${c.ataCode} - ${c.title}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      setState(() => _selectedAta = v ?? '');
                    },
                  ),
                  const SizedBox(height: 14),

                  // İSTEĞE BAĞLI ALAN: Uçak Tescili (Tail Memory — Rapor 5 Bölüm 2.1)
                  TextField(
                    key: const Key('quick_note_registration_input'),
                    controller: _regCtrl,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    onChanged: (val) {
                      final upper = val.toUpperCase();
                      if (upper != val) {
                        _regCtrl.value = _regCtrl.value.copyWith(
                          text: upper,
                          selection:
                              TextSelection.collapsed(offset: upper.length),
                        );
                      }
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: isTr
                          ? 'Uçak Tescili (İsteğe Bağlı)'
                          : 'Registration (Optional)',
                      hintText: 'TC-JNA',
                      prefixIcon: const Icon(Icons.flight_rounded),
                      suffixIcon: _regCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () => setState(() => _regCtrl.clear()),
                            )
                          : null,
                    ),
                  ),
                  if (quickPickRegs.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final reg in quickPickRegs)
                          ChoiceChip(
                            key: Key('quick_note_reg_chip_$reg'),
                            label: Text(
                              reg,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            selected:
                                _regCtrl.text.trim().toUpperCase() == reg,
                            onSelected: (sel) {
                              setState(() {
                                _regCtrl.text = sel ? reg : '';
                              });
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),

                  // 2. ALAN: Alt Başlık (Notun kısa konu başlığı)
                  TextField(
                    key: const Key('quick_note_subtitle_input'),
                    controller: _subtitleCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: isTr ? 'Alt Başlık' : 'Subtitle',
                      hintText: isTr
                          ? 'Örn: Flap Rigging Pin Kontrolü'
                          : 'E.g.: Flap Rigging Pin Check',
                      prefixIcon: const Icon(Icons.short_text_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. ALAN: Notun Kendisi (Serbest metin açıklama alanı)
                  TextField(
                    key: const Key('quick_note_body_input'),
                    controller: _noteCtrl,
                    maxLines: 5,
                    decoration: InputDecoration(
                      labelText: isTr ? 'Notun Kendisi' : 'Note',
                      hintText: isTr
                          ? 'Vardiya sırasında aldığınız hızlı notu buraya yazın...'
                          : 'Write your quick note here...',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 16),

                  ElevatedButton.icon(
                    key: const Key('quick_note_save_btn'),
                    onPressed: _isSaving ? null : _saveQuickNote,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.followUpAmber,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    icon: const Icon(Icons.save_outlined),
                    label: Text(
                      isTr ? 'Hızlı Notu Kaydet' : 'Save Quick Note',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

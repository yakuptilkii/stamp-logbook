import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/followup_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';

class FollowUpNoteFormScreen extends StatefulWidget {
  final AppViewModel viewModel;
  final FollowUpNoteModel? existingNote;
  final String? initialAtaChapter;
  final String? initialAircraftType;
  final String? initialRegistration;
  final String? initialStation;
  final DateTime? initialDate;
  final String? initialTitle;
  final List<FollowUpRecordLink> initialLinks;
  final bool startInDetailedMode;

  const FollowUpNoteFormScreen({
    super.key,
    required this.viewModel,
    this.existingNote,
    this.initialAtaChapter,
    this.initialAircraftType,
    this.initialRegistration,
    this.initialStation,
    this.initialDate,
    this.initialTitle,
    this.initialLinks = const [],
    this.startInDetailedMode = true,
  });

  @override
  State<FollowUpNoteFormScreen> createState() => _FollowUpNoteFormScreenState();
}

class _FollowUpNoteFormScreenState extends State<FollowUpNoteFormScreen> {
  final _titleCtrl = TextEditingController();
  final _faultMsgCtrl = TextEditingController();
  final _acTypeCtrl = TextEditingController();
  final _quickNoteCtrl = TextEditingController();
  final _regCtrl = TextEditingController();
  final _stationCtrl = TextEditingController();
  final _symptomCtrl = TextEditingController();
  final _causeCtrl = TextEditingController();
  final _solutionCtrl = TextEditingController();
  final _customTagCtrl = TextEditingController();

  bool _isDetailedMode = false;
  FollowUpNoteType _noteType = FollowUpNoteType.fault;
  FollowUpStatus _status = FollowUpStatus.open;
  String _selectedAta = '';
  DateTime _occurredDate = DateTime.now();
  DateTime? _followUpDate;
  bool _pinned = false;

  final List<FollowUpReferenceItem> _references = [];
  final List<FollowUpPartItem> _parts = [];
  final List<String> _tags = [];
  final List<String> _photoPaths = [];
  final List<FollowUpRecordLink> _links = [];

  List<FollowUpNoteModel> _similarNotes = const [];
  bool _savedCompleted = false;

  static const List<String> _presetTags = [
    'ECAM',
    'BITE',
    'MEL',
    'Tekrarlayan',
    'AOG',
    'Gece vardiyası',
    'Parça bekliyor',
    'İpucu',
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingNote;
    if (existing != null) {
      _isDetailedMode = true;
      _titleCtrl.text = existing.title;
      _faultMsgCtrl.text = existing.faultMessage;
      _selectedAta = existing.ataChapter;
      _acTypeCtrl.text = existing.aircraftType;
      _regCtrl.text = existing.registration;
      _stationCtrl.text = existing.station;
      _occurredDate = existing.occurredDate;
      _followUpDate = existing.followUpDate;
      _noteType = existing.type;
      _status = existing.status;
      _symptomCtrl.text = existing.symptom;
      _causeCtrl.text = existing.cause;
      _solutionCtrl.text = existing.solution;
      _pinned = existing.pinned;
      _references.addAll(existing.references);
      _parts.addAll(existing.parts);
      _tags.addAll(existing.tags);
      _photoPaths.addAll(existing.photos.map((p) => p.path));
      _links.addAll(existing.links);
    } else {
      _selectedAta = widget.initialAtaChapter ?? '';
      _acTypeCtrl.text = widget.initialAircraftType ?? '';
      _regCtrl.text = widget.initialRegistration ?? '';
      _stationCtrl.text = widget.initialStation ?? '';
      _occurredDate = widget.initialDate ?? DateTime.now();
      _titleCtrl.text = widget.initialTitle ?? '';
      _links.addAll(widget.initialLinks);
      _isDetailedMode = widget.startInDetailedMode ||
          widget.initialLinks.isNotEmpty ||
          (widget.initialRegistration ?? '').isNotEmpty ||
          (widget.initialStation ?? '').isNotEmpty;
      _loadDraftOrRecentDefaults();
    }

    _titleCtrl.addListener(_onTextChanged);
    _faultMsgCtrl.addListener(_onTextChanged);
    _quickNoteCtrl.addListener(_saveDraftAutomatic);
    _symptomCtrl.addListener(_saveDraftAutomatic);
    _causeCtrl.addListener(_saveDraftAutomatic);
    _solutionCtrl.addListener(_saveDraftAutomatic);
    _recomputeSimilarNotes();
  }

  Future<void> _loadDraftOrRecentDefaults() async {
    final vm = widget.viewModel;
    if (widget.initialTitle == null && widget.initialLinks.isEmpty) {
      final draft = await vm.repository.getFollowUpDraft();
      if (draft != null && draft.hasContent && mounted) {
        setState(() {
          _titleCtrl.text = draft.title;
          _faultMsgCtrl.text = draft.faultMessage;
          _selectedAta = draft.ataChapter;
          _acTypeCtrl.text = draft.aircraftType;
          _quickNoteCtrl.text = draft.quickNote;
          _isDetailedMode = draft.isDetailedMode;
          _noteType = draft.type;
          _status = draft.status;
          if (draft.occurredDate != null) _occurredDate = draft.occurredDate!;
          _regCtrl.text = draft.registration;
          _stationCtrl.text = draft.station;
          _symptomCtrl.text = draft.symptom;
          _causeCtrl.text = draft.cause;
          _solutionCtrl.text = draft.solution;
          _references
            ..clear()
            ..addAll(draft.references);
          _parts
            ..clear()
            ..addAll(draft.parts);
          _tags
            ..clear()
            ..addAll(draft.tags);
          _photoPaths
            ..clear()
            ..addAll(draft.photoPaths);
          _followUpDate = draft.followUpDate;
          _pinned = draft.pinned;
        });
        _recomputeSimilarNotes();
        return;
      }
    }

    if (_acTypeCtrl.text.isEmpty && vm.followUpNotes.isNotEmpty) {
      final recentAc = vm.followUpNotes
          .map((n) => n.aircraftType.trim())
          .firstWhere((e) => e.isNotEmpty, orElse: () => '');
      if (recentAc.isNotEmpty && mounted) {
        setState(() => _acTypeCtrl.text = recentAc);
      }
    } else if (_acTypeCtrl.text.isEmpty && vm.acTypeLookups.isNotEmpty) {
      if (mounted) {
        setState(() => _acTypeCtrl.text = vm.acTypeLookups.first.deger);
      }
    }
  }

  void _onTextChanged() {
    _recomputeSimilarNotes();
    _saveDraftAutomatic();
  }

  void _recomputeSimilarNotes() {
    final matches = widget.viewModel.findSimilarFollowUpNotes(
      title: _titleCtrl.text,
      faultMessage: _faultMsgCtrl.text,
      excludeNoteId: widget.existingNote?.id,
    );
    if (mounted) {
      setState(() {
        _similarNotes = matches;
      });
    }
  }

  void _saveDraftAutomatic() {
    if (widget.existingNote != null || _savedCompleted) return;
    final draft = FollowUpDraftModel(
      title: _titleCtrl.text,
      faultMessage: _faultMsgCtrl.text,
      ataChapter: _selectedAta,
      aircraftType: _acTypeCtrl.text,
      quickNote: _quickNoteCtrl.text,
      isDetailedMode: _isDetailedMode,
      type: _noteType,
      status: _status,
      occurredDate: _occurredDate,
      registration: _regCtrl.text,
      station: _stationCtrl.text,
      symptom: _symptomCtrl.text,
      cause: _causeCtrl.text,
      solution: _solutionCtrl.text,
      references: List.unmodifiable(_references),
      parts: List.unmodifiable(_parts),
      tags: List.unmodifiable(_tags),
      photoPaths: List.unmodifiable(_photoPaths),
      followUpDate: _followUpDate,
      pinned: _pinned,
    );
    if (draft.hasContent) {
      widget.viewModel.repository.saveFollowUpDraft(draft);
    }
  }

  void _expandToDetailedMode() {
    setState(() {
      if (!_isDetailedMode) {
        final quickText = _quickNoteCtrl.text.trim();
        if (quickText.isNotEmpty && _symptomCtrl.text.trim().isEmpty) {
          _symptomCtrl.text = quickText;
        }
        _isDetailedMode = true;
      }
    });
    _saveDraftAutomatic();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _faultMsgCtrl.dispose();
    _acTypeCtrl.dispose();
    _quickNoteCtrl.dispose();
    _regCtrl.dispose();
    _stationCtrl.dispose();
    _symptomCtrl.dispose();
    _causeCtrl.dispose();
    _solutionCtrl.dispose();
    _customTagCtrl.dispose();
    super.dispose();
  }

  List<String> _recentValues(String Function(FollowUpNoteModel) getter) {
    final seen = <String>{};
    final out = <String>[];
    for (final n in widget.viewModel.followUpNotes) {
      final v = getter(n).trim().toUpperCase();
      if (v.isNotEmpty && seen.add(v)) {
        out.add(v);
        if (out.length >= 5) break;
      }
    }
    return out;
  }

  Future<void> _addReferenceDialog() async {
    final s = widget.viewModel.strings;
    var selectedType = FollowUpReferenceType.amm;

    final added = await showDialog<FollowUpReferenceItem>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        builder: (ctx, ctrls) {
          final numCtrl = ctrls[0];
          return StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
              title: Text(s.followUpAddRefBtn),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<FollowUpReferenceType>(
                    initialValue: selectedType,
                    items: FollowUpReferenceType.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.code),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('followup_ref_number_input'),
                    controller: numCtrl,
                    decoration: const InputDecoration(
                      hintText: '21-51-00-810-801',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(s.cancelBtn),
                ),
                ElevatedButton(
                  key: const Key('followup_ref_confirm_btn'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(100, 42),
                  ),
                  onPressed: () {
                    if (numCtrl.text.trim().isEmpty) return;
                    Navigator.of(ctx).pop(
                      FollowUpReferenceItem(
                        type: selectedType,
                        number: numCtrl.text.trim().toUpperCase(),
                      ),
                    );
                  },
                  child: Text(s.saveBtn),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (added != null && mounted) {
      setState(() => _references.add(added));
      _saveDraftAutomatic();
    }
  }

  Future<void> _addPartDialog() async {
    final s = widget.viewModel.strings;
    var action = FollowUpPartAction.removed;

    final added = await showDialog<FollowUpPartItem>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        count: 3,
        builder: (ctx, ctrls) {
          final pnCtrl = ctrls[0];
          final snOffCtrl = ctrls[1];
          final snOnCtrl = ctrls[2];
          return StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
              title: Text(s.followUpAddPartBtn),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SegmentedButton<FollowUpPartAction>(
                      segments: [
                        ButtonSegment(
                          value: FollowUpPartAction.removed,
                          label: Text(s.followUpPartRemoved),
                        ),
                        ButtonSegment(
                          value: FollowUpPartAction.installed,
                          label: Text(s.followUpPartInstalled),
                        ),
                      ],
                      selected: {action},
                      onSelectionChanged: (sel) {
                        setDialogState(() => action = sel.first);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('followup_part_pn_input'),
                      controller: pnCtrl,
                      decoration: const InputDecoration(labelText: 'P/N'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: snOffCtrl,
                      decoration: const InputDecoration(labelText: 'S/N Off'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: snOnCtrl,
                      decoration: const InputDecoration(labelText: 'S/N On'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(s.cancelBtn),
                ),
                ElevatedButton(
                  key: const Key('followup_part_confirm_btn'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(100, 42),
                  ),
                  onPressed: () {
                    if (pnCtrl.text.trim().isEmpty) return;
                    Navigator.of(ctx).pop(
                      FollowUpPartItem(
                        pn: pnCtrl.text.trim().toUpperCase(),
                        snOff: snOffCtrl.text.trim().toUpperCase(),
                        snOn: snOnCtrl.text.trim().toUpperCase(),
                        action: action,
                      ),
                    );
                  },
                  child: Text(s.saveBtn),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (added != null && mounted) {
      setState(() => _parts.add(added));
      _saveDraftAutomatic();
    }
  }

  Future<void> _pickPhoto(bool fromCamera) async {
    if (_photoPaths.length >= 5) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
    );
    if (picked == null || !mounted) return;
    final saved = await widget.viewModel.photoService.compressAndSavePhoto(
      picked.path,
    );
    if (!mounted) return;
    setState(() => _photoPaths.add(saved));
    _saveDraftAutomatic();
  }

  Future<void> _submit() async {
    final s = widget.viewModel.strings;
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.followUpTitleRequiredMsg)),
      );
      return;
    }

    final symptomText = _isDetailedMode
        ? _symptomCtrl.text.trim()
        : _quickNoteCtrl.text.trim();

    _savedCompleted = true;
    final saved = await widget.viewModel.saveFollowUpNote(
      existingId: widget.existingNote?.id,
      title: title,
      type: _noteType,
      status: _noteType == FollowUpNoteType.fault
          ? _status
          : FollowUpStatus.open,
      faultMessage: _faultMsgCtrl.text.trim().toUpperCase(),
      ataChapter: _selectedAta.trim(),
      aircraftType: _acTypeCtrl.text.trim().toUpperCase(),
      registration: _regCtrl.text.trim().toUpperCase(),
      station: _stationCtrl.text.trim().toUpperCase(),
      occurredDate: _occurredDate,
      symptom: symptomText,
      cause: _causeCtrl.text.trim(),
      solution: _solutionCtrl.text.trim(),
      references: _references,
      parts: _parts,
      tags: _tags,
      photoPaths: _photoPaths,
      links: _links,
      followUpDate: _followUpDate,
      pinned: _pinned,
    );

    if (!mounted) return;
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final s = vm.strings;
    final theme = Theme.of(context);
    final recentAcTypes = _recentValues((n) => n.aircraftType);
    final recentRegs = <String>{
      ...vm.availableQuickPickRegistrations,
      ..._recentValues((n) => n.registration),
    }.take(5).toList();
    final recentStations = _recentValues((n) => n.station);
    final recentFaultMessages = _recentValues((n) => n.faultMessage);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingNote != null
              ? s.editBtn
              : (_isDetailedMode
                  ? (s.isTr ? 'Arıza Kaydı' : 'Fault Record')
                  : s.followUpQuickNoteTitle),
        ),
        actions: [
          IconButton(
            key: const Key('followup_pin_toggle_btn'),
            icon: Icon(
              _pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: _pinned ? AppTheme.followUpLightAmber : Colors.white,
            ),
            tooltip: s.followUpPinLabel,
            onPressed: () {
              setState(() => _pinned = !_pinned);
              _saveDraftAutomatic();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Başlık (Zorunlu tek alan)
          TextField(
            key: const Key('followup_title_input'),
            controller: _titleCtrl,
            decoration: InputDecoration(
              labelText: s.followUpTitleLabel,
              hintText: s.followUpTitleHint,
            ),
          ),
          const SizedBox(height: 12),

          // Canlı benzer not uyarısı
          if (_similarNotes.isNotEmpty) ...[
            InkWell(
              key: const Key('followup_similar_warning_banner'),
              onTap: () => _showSimilarNotesSheet(_similarNotes),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.followUpAmber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.followUpAmber.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: AppTheme.followUpAmber,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.followUpSimilarNotesWarning(_similarNotes.length),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.followUpAmber,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.followUpAmber,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 2. Arıza mesajı + otomatik tamamlama önerileri
          TextField(
            key: const Key('followup_fault_msg_input'),
            controller: _faultMsgCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: s.followUpFaultMsgLabel,
              hintText: s.followUpFaultMsgHint,
            ),
          ),
          if (recentFaultMessages.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: recentFaultMessages
                  .take(4)
                  .map(
                    (fm) => ActionChip(
                      label: Text(fm, style: const TextStyle(fontSize: 11.5)),
                      onPressed: () {
                        setState(() => _faultMsgCtrl.text = fm);
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),

          // 3. ATA & Uçak tipi yan yana
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: const Key('followup_ata_dropdown'),
                  initialValue: vm.ataChapters.any(
                    (c) => c.ataCode == _selectedAta,
                  )
                      ? _selectedAta
                      : '',
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s.followUpAtaLabel),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('—')),
                    ...vm.ataChapters.map(
                      (c) => DropdownMenuItem(
                        value: c.ataCode,
                        child: Text(
                          '${c.ataCode} - ${c.title}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedAta = v ?? '');
                    _saveDraftAutomatic();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const Key('followup_ac_type_input'),
                  controller: _acTypeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: s.followUpAircraftTypeLabel,
                    hintText: 'A320 / B737',
                  ),
                ),
              ),
            ],
          ),
          if (recentAcTypes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: recentAcTypes
                  .map(
                    (ac) => ActionChip(
                      label: Text(ac, style: const TextStyle(fontSize: 11.5)),
                      onPressed: () => setState(() => _acTypeCtrl.text = ac),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),

          // 3.5 Uçak Tescili (Tail Memory — Rapor 5 Bölüm 2.1: hem hızlı hem detaylı modda tek dokunuşla seçilebilir)
          TextField(
            key: const Key('followup_reg_input'),
            controller: _regCtrl,
            textCapitalization: TextCapitalization.characters,
            onChanged: (val) {
              final upper = val.toUpperCase();
              if (upper != val) {
                _regCtrl.value = _regCtrl.value.copyWith(
                  text: upper,
                  selection: TextSelection.collapsed(offset: upper.length),
                );
              }
              setState(() {});
              _saveDraftAutomatic();
            },
            decoration: InputDecoration(
              labelText: s.followUpRegistrationLabel,
              hintText: 'TC-JNA',
              prefixIcon: const Icon(Icons.flight_rounded),
              suffixIcon: _regCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        setState(() => _regCtrl.clear());
                        _saveDraftAutomatic();
                      },
                    )
                  : null,
            ),
          ),
          if (recentRegs.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: recentRegs
                  .map(
                    (r) => ChoiceChip(
                      key: Key('followup_form_reg_chip_$r'),
                      label: Text(
                        r,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      selected: _regCtrl.text.trim().toUpperCase() == r,
                      onSelected: (sel) {
                        setState(() => _regCtrl.text = sel ? r : '');
                        _saveDraftAutomatic();
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),

          // Hızlı Mod ise tek Not kutusu + "Detay ekle" butonu
          if (!_isDetailedMode) ...[
            TextField(
              key: const Key('followup_quick_note_input'),
              controller: _quickNoteCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: s.followUpNoteBoxLabel,
                hintText: s.followUpNoteBoxHint,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('followup_expand_details_btn'),
              onPressed: _expandToDetailedMode,
              icon: const Icon(Icons.expand_more_rounded),
              label: Text(s.followUpAddDetailsBtn),
            ),
          ],

          // Detaylı Mod alanları
          if (_isDetailedMode) ...[
            const Divider(height: 24),
            Text(
              s.followUpTypeLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<FollowUpNoteType>(
              key: const Key('followup_type_segmented'),
              segments: [
                ButtonSegment(
                  value: FollowUpNoteType.fault,
                  label: Text(s.followUpTypeFault),
                ),
                ButtonSegment(
                  value: FollowUpNoteType.tip,
                  label: Text(s.followUpTypeTip),
                ),
                ButtonSegment(
                  value: FollowUpNoteType.procedure,
                  label: Text(s.followUpTypeProcedure),
                ),
                ButtonSegment(
                  value: FollowUpNoteType.info,
                  label: Text(s.followUpTypeInfo),
                ),
              ],
              selected: {_noteType},
              onSelectionChanged: (sel) {
                setState(() => _noteType = sel.first);
                _saveDraftAutomatic();
              },
            ),
            const SizedBox(height: 12),

            // Durum (Yalnızca Arıza türünde görünür)
            if (_noteType == FollowUpNoteType.fault) ...[
              Text(
                s.followUpStatusLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<FollowUpStatus>(
                key: const Key('followup_status_segmented'),
                segments: [
                  ButtonSegment(
                    value: FollowUpStatus.open,
                    label: Text(s.followUpStatusOpen),
                  ),
                  ButtonSegment(
                    value: FollowUpStatus.watching,
                    label: Text(s.followUpStatusWatching),
                  ),
                  ButtonSegment(
                    value: FollowUpStatus.resolved,
                    label: Text(s.followUpStatusResolved),
                  ),
                ],
                selected: {_status},
                onSelectionChanged: (sel) {
                  setState(() => _status = sel.first);
                  _saveDraftAutomatic();
                },
              ),
              const SizedBox(height: 12),
            ],

            // İstasyon (Tescil üstte ortak alanda gösterilir)
            TextField(
              key: const Key('followup_station_input'),
              controller: _stationCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: s.followUpStationLabel,
                hintText: 'IST',
              ),
            ),
            if (recentStations.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  ...recentStations.take(4).map(
                        (st) => ActionChip(
                          label: Text(
                            st,
                            style: const TextStyle(fontSize: 11),
                          ),
                          onPressed: () =>
                              setState(() => _stationCtrl.text = st),
                        ),
                      ),
                ],
              ),
            ],
            const SizedBox(height: 12),

            // Belirti, Neden, Çözüm
            TextField(
              key: const Key('followup_symptom_input'),
              controller: _symptomCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: s.followUpSymptomLabel,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('followup_cause_input'),
              controller: _causeCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: s.followUpCauseLabel,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('followup_solution_input'),
              controller: _solutionCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: s.followUpSolutionLabel,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),

            // Referanslar (AMM, TSM, IPC, SB, MEL)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  s.followUpReferencesLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton.icon(
                  key: const Key('followup_add_ref_btn'),
                  onPressed: _addReferenceDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(s.followUpAddRefBtn),
                ),
              ],
            ),
            if (_references.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < _references.length; i++)
                    InputChip(
                      label: Text(_references[i].displayLabel),
                      onDeleted: () => setState(() => _references.removeAt(i)),
                    ),
                ],
              ),
            const SizedBox(height: 12),

            // Parça Numaraları (P/N, S/N, Sökülen/Takılan)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  s.followUpPartsLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton.icon(
                  key: const Key('followup_add_part_btn'),
                  onPressed: _addPartDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(s.followUpAddPartBtn),
                ),
              ],
            ),
            if (_parts.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < _parts.length; i++)
                    InputChip(
                      label: Text(
                        '${_parts[i].action == FollowUpPartAction.removed ? s.followUpPartRemoved : s.followUpPartInstalled}: P/N ${_parts[i].pn}',
                      ),
                      onDeleted: () => setState(() => _parts.removeAt(i)),
                    ),
                ],
              ),
            const SizedBox(height: 12),

            // Etiketler
            Text(
              s.followUpTagsLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in {..._presetTags, ..._tags})
                  FilterChip(
                    label: Text(tag),
                    selected: _tags.contains(tag),
                    onSelected: (sel) {
                      setState(() {
                        if (sel) {
                          _tags.add(tag);
                        } else {
                          _tags.remove(tag);
                        }
                      });
                      _saveDraftAutomatic();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('followup_custom_tag_input'),
                    controller: _customTagCtrl,
                    decoration: InputDecoration(
                      hintText: s.followUpTagsLabel,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  key: const Key('followup_add_custom_tag_btn'),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  onPressed: () {
                    final t = _customTagCtrl.text.trim();
                    if (t.isNotEmpty && !_tags.contains(t)) {
                      setState(() {
                        _tags.add(t);
                        _customTagCtrl.clear();
                      });
                      _saveDraftAutomatic();
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Takip Tarihi (Hatırlatma)
            ListTile(
              key: const Key('followup_date_picker_btn'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.notifications_active_outlined,
                color: AppTheme.followUpAmber,
              ),
              title: Text(
                s.followUpDateLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                _followUpDate != null
                    ? DateFormatter.toUiDate(_followUpDate!)
                    : '—',
              ),
              trailing: _followUpDate != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _followUpDate = null),
                    )
                  : const Icon(Icons.calendar_month_outlined),
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate:
                      _followUpDate ?? now.add(const Duration(days: 1)),
                  firstDate: DateTime(now.year - 1),
                  lastDate: DateTime(now.year + 5),
                );
                if (picked != null && mounted) {
                  setState(() => _followUpDate = picked);
                  _saveDraftAutomatic();
                }
              },
            ),

            // Fotoğraflar (en fazla 5)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${s.followUpPhotosLabel} (${_photoPaths.length}/5)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (_photoPaths.length < 5)
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.camera_alt_outlined),
                        onPressed: () => _pickPhoto(true),
                      ),
                      IconButton(
                        icon: const Icon(Icons.photo_library_outlined),
                        onPressed: () => _pickPhoto(false),
                      ),
                    ],
                  ),
              ],
            ),
            if (_photoPaths.isNotEmpty)
              SizedBox(
                height: 82,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _photoPaths.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final path = _photoPaths[idx];
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: File(path).existsSync()
                              ? Image.file(
                                  File(path),
                                  width: 82,
                                  height: 82,
                                  fit: BoxFit.cover,
                                  cacheWidth: 240,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 82,
                                    height: 82,
                                    color: Colors.grey.shade300,
                                    child: const Icon(Icons.image),
                                  ),
                                )
                              : Container(
                                  width: 82,
                                  height: 82,
                                  color: Colors.grey.shade300,
                                  child: const Icon(Icons.image),
                                ),
                        ),
                        Positioned(
                          right: 2,
                          top: 2,
                          child: InkWell(
                            onTap: () =>
                                setState(() => _photoPaths.removeAt(idx)),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],

          const SizedBox(height: 20),
          ElevatedButton.icon(
            key: const Key('followup_save_btn'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.followUpAmber,
              foregroundColor: Colors.white,
            ),
            onPressed: _submit,
            icon: const Icon(Icons.check_rounded),
            label: Text(s.saveBtn),
          ),
        ],
      ),
    );
  }

  void _showSimilarNotesSheet(List<FollowUpNoteModel> notes) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.viewModel.strings
                  .followUpSimilarNotesWarning(notes.length),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 12),
            for (final n in notes)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  n.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    if (n.faultMessage.isNotEmpty) n.faultMessage,
                    if (n.ataChapter.isNotEmpty) 'ATA ${n.ataChapter}',
                    if (n.solutionFirstLine.isNotEmpty) n.solutionFirstLine,
                  ].join(' · '),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

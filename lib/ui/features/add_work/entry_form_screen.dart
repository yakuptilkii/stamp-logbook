import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/catalog_models.dart';
import '../../../domain/models/logbook_models.dart';
import '../../../domain/models/progress_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';

enum EntryFormResultAction {
  done,
  continueWithSameDetails,
  cancelled,
}

class EntryFormScreen extends StatefulWidget {
  final AppViewModel viewModel;
  final TaskWithStatus? catalogTask;
  final EntryModel? existingEntry;
  final ExtraTaskModel? existingExtraTask;
  final bool isExtraTaskMode;
  final String? initialChapterAta;
  final String? initialExtraTaskText;

  const EntryFormScreen({
    super.key,
    required this.viewModel,
    this.catalogTask,
    this.existingEntry,
    this.existingExtraTask,
    this.isExtraTaskMode = false,
    this.initialChapterAta,
    this.initialExtraTaskText,
  });

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  late bool _isExtraMode;
  TaskWithStatus? _selectedCatalogTask;

  DateTime _selectedDate = DateTime.now();
  final TextEditingController _locationCtrl = TextEditingController();
  final TextEditingController _acTypeCtrl = TextEditingController();
  final TextEditingController _registrationCtrl = TextEditingController();
  final TextEditingController _refCtrl = TextEditingController();
  final TextEditingController _chapterNoCtrl = TextEditingController();
  final TextEditingController _extraDescCtrl = TextEditingController();
  final TextEditingController _newSupervisorCtrl = TextEditingController();
  final TextEditingController _durationCtrl = TextEditingController();

  String _bakimTipi = 'Line';
  static const List<String> _bakimTipiOptions = [
    'Line',
    'Base',
    'A Check',
    'C Check',
  ];
  TaskType _extraIsTipi = TaskType.none;

  String? _selectedSupervisorId;
  bool _addingNewSupervisor = false;
  bool _makeActive = false;
  List<String> _photoPaths = [];

  TaskDraftModel? _pendingDraft;
  bool _savedSuccessfully = false;
  bool _isSaving = false;
  bool _showValidationErrors = false;

  bool get _isEditing =>
      widget.existingEntry != null || widget.existingExtraTask != null;

  String get _draftKey {
    if (_isExtraMode) return 'extra_task';
    return _selectedCatalogTask?.task.id ?? 'unknown';
  }

  @override
  void initState() {
    super.initState();
    _isExtraMode = widget.isExtraTaskMode || widget.existingExtraTask != null;
    _selectedCatalogTask = widget.catalogTask;
    _initializeFields();
  }

  Future<void> _initializeFields() async {
    final vm = widget.viewModel;

    if (widget.existingEntry != null) {
      final e = widget.existingEntry!;
      _selectedDate = e.tarih;
      _locationCtrl.text = e.location;
      _acTypeCtrl.text = e.acType;
      _registrationCtrl.text = e.registration;
      _refCtrl.text = e.kayitRef;
      _selectedSupervisorId = e.supervisorId;
      _bakimTipi = e.bakimTipi.isNotEmpty ? e.bakimTipi : 'Line';
      _durationCtrl.text = e.sureSaat != null
          ? (e.sureSaat! % 1 == 0
              ? e.sureSaat!.toInt().toString()
              : e.sureSaat!.toString().replaceAll('.', ','))
          : '';
      _makeActive = e.aktifMi;
      _photoPaths = e.photos.map((p) => p.dosyaYolu).toList();
      if (mounted) setState(() {});
      return;
    }

    if (widget.existingExtraTask != null) {
      final x = widget.existingExtraTask!;
      _selectedDate = x.tarih;
      _chapterNoCtrl.text = x.chapterNo;
      _extraDescCtrl.text = x.aciklama;
      _locationCtrl.text = x.location;
      _acTypeCtrl.text = x.acType;
      _registrationCtrl.text = x.registration;
      _refCtrl.text = x.kayitRef;
      _selectedSupervisorId = x.supervisorId;
      _bakimTipi = x.bakimTipi.isNotEmpty ? x.bakimTipi : 'Line';
      _durationCtrl.text = x.sureSaat != null
          ? (x.sureSaat! % 1 == 0
              ? x.sureSaat!.toInt().toString()
              : x.sureSaat!.toString().replaceAll('.', ','))
          : '';
      _extraIsTipi = x.isTipi;
      _photoPaths = x.photos.map((p) => p.dosyaYolu).toList();
      if (mounted) setState(() {});
      return;
    }

    if (widget.initialChapterAta != null) {
      _chapterNoCtrl.text = widget.initialChapterAta!;
    }
    if (widget.initialExtraTaskText != null) {
      _extraDescCtrl.text = widget.initialExtraTaskText!;
    }

    // Pre-fill from carry-over details or last created entry (Section 8.6 & Update 2 Section 4.2)
    final carry = vm.carryOverDetails;
    if (carry != null) {
      _selectedDate = carry.tarih;
      _locationCtrl.text = carry.location;
      _acTypeCtrl.text = carry.acType;
      _registrationCtrl.text = carry.registration;
      _selectedSupervisorId = carry.supervisorId;
      if (carry.bakimTipi != null && carry.bakimTipi!.isNotEmpty) {
        _bakimTipi = carry.bakimTipi!;
      }
      _durationCtrl.text = ''; // Duration cleared on carry-over!
    } else {
      _selectedDate = DateTime.now();
      final lastEntry = await vm.getLastEntryForDefaults();
      if (lastEntry != null) {
        _locationCtrl.text = lastEntry.location;
        _acTypeCtrl.text = lastEntry.acType;
        _registrationCtrl.text = lastEntry.registration;
        _selectedSupervisorId = lastEntry.supervisorId;
        if (lastEntry.bakimTipi.isNotEmpty) {
          _bakimTipi = lastEntry.bakimTipi;
        }
        if (lastEntry.sureSaat != null) {
          _durationCtrl.text = lastEntry.sureSaat! % 1 == 0
              ? lastEntry.sureSaat!.toInt().toString()
              : lastEntry.sureSaat!.toString().replaceAll('.', ',');
        } else {
          _durationCtrl.text = '1,0';
        }
      } else {
        if (vm.locationLookups.isNotEmpty) {
          _locationCtrl.text = vm.locationLookups.first.deger;
        }
        if (vm.acTypeLookups.isNotEmpty) {
          _acTypeCtrl.text = vm.acTypeLookups.first.deger;
        }
        if (vm.supervisors.isNotEmpty) {
          _selectedSupervisorId = vm.supervisors.first.id;
        } else {
          _addingNewSupervisor = true;
        }
      }
    }

    if (vm.supervisors.isEmpty) {
      _addingNewSupervisor = true;
    }

    // Check if there is a saved draft for this task (Section 8.6)
    final logbook = vm.activeLogbook;
    if (logbook != null) {
      final draft = await vm.repository.getDraft(
        logbookId: logbook.id,
        taskKey: _draftKey,
      );
      if (draft != null && mounted) {
        setState(() {
          _pendingDraft = draft;
        });
      }
    }

    if (mounted) setState(() {});
  }

  void _applyDraft(TaskDraftModel draft) {
    setState(() {
      _selectedDate = draft.tarih;
      _locationCtrl.text = draft.location;
      _acTypeCtrl.text = draft.acType;
      _registrationCtrl.text = draft.registration;
      _refCtrl.text = draft.kayitRef;
      _bakimTipi = draft.bakimTipi.isNotEmpty ? draft.bakimTipi : 'Line';
      if (draft.sureSaat != null) {
        _durationCtrl.text = draft.sureSaat! % 1 == 0
            ? draft.sureSaat!.toInt().toString()
            : draft.sureSaat!.toString().replaceAll('.', ',');
      }
      if (draft.supervisorId.isNotEmpty) {
        _selectedSupervisorId = draft.supervisorId;
        _addingNewSupervisor = false;
      }
      if (_isExtraMode) {
        _chapterNoCtrl.text = draft.chapterNo;
        _extraDescCtrl.text = draft.extraDescription;
        _extraIsTipi = draft.isTipi;
      }
      _photoPaths = List<String>.from(draft.photoPaths);
      _pendingDraft = null;
    });
  }

  Future<void> _discardDraft() async {
    final logbook = widget.viewModel.activeLogbook;
    if (logbook != null) {
      await widget.viewModel.repository.deleteDraft(
        logbookId: logbook.id,
        taskKey: _draftKey,
      );
    }
    if (mounted) {
      setState(() => _pendingDraft = null);
    }
  }

  Future<void> _saveDraftIfIncomplete() async {
    if (_savedSuccessfully || _isEditing) return;
    final logbook = widget.viewModel.activeLogbook;
    if (logbook == null) return;

    final hasMeaningfulInput = _refCtrl.text.trim().isNotEmpty ||
        _photoPaths.isNotEmpty ||
        _durationCtrl.text.trim().isNotEmpty ||
        (_isExtraMode && _extraDescCtrl.text.trim().isNotEmpty);
    if (!hasMeaningfulInput) return;

    final dur = double.tryParse(_durationCtrl.text.trim().replaceAll(',', '.'));

    await widget.viewModel.repository.saveDraft(
      TaskDraftModel(
        taskKey: _draftKey,
        logbookId: logbook.id,
        tarih: _selectedDate,
        location: _locationCtrl.text.trim().toUpperCase(),
        acType: _acTypeCtrl.text.trim(),
        registration: _registrationCtrl.text.trim().toUpperCase(),
        kayitRef: _refCtrl.text.trim(),
        supervisorId: _selectedSupervisorId ?? '',
        chapterNo: _chapterNoCtrl.text.trim(),
        extraDescription: _extraDescCtrl.text.trim(),
        bakimTipi: _bakimTipi,
        sureSaat: dur,
        isTipi: _extraIsTipi,
        photoPaths: _photoPaths,
        updatedAt: DateTime.now(),
      ),
    );
  }

  bool get _isFormValid {
    if (_locationCtrl.text.trim().isEmpty) return false;
    if (_acTypeCtrl.text.trim().isEmpty) return false;
    if (_registrationCtrl.text.trim().isEmpty) return false;
    if (_bakimTipi.trim().isEmpty) return false;
    final dur = double.tryParse(_durationCtrl.text.trim().replaceAll(',', '.'));
    if (dur == null || dur <= 0) return false;
    if (_addingNewSupervisor) {
      if (_newSupervisorCtrl.text.trim().isEmpty) return false;
    } else {
      if (_selectedSupervisorId == null || _selectedSupervisorId!.isEmpty) {
        return false;
      }
    }
    if (_isExtraMode) {
      if (_chapterNoCtrl.text.trim().isEmpty) return false;
      if (_extraDescCtrl.text.trim().isEmpty) return false;
    }
    return true;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(now) ? now : _selectedDate,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(now.year, now.month, now.day), // Future dates blocked (Section 4 & 8.12)
      helpText: 'İşin Yapıldığı Tarihi Seçin',
    );
    if (picked == null || !mounted) return;

    // Section 8.12: "Çok eski tarih (2 yıldan önce): Onay sorulur, engellenmez"
    if (DateFormatter.isMoreThanTwoYearsOld(picked)) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Eski Tarih Onayı'),
          content: Text(
            'Seçtiğiniz tarih (${DateFormatter.toUiDate(picked)}) 2 yıldan daha eski. Yine de bu tarihi kullanmak istiyor musunuz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(100, 44),
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Evet, Kullan'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    setState(() => _selectedDate = picked);
  }

  Future<void> _handleAddPhoto() async {
    if (_photoPaths.length >= 3) return;
    final vm = widget.viewModel;

    // Section 8.8: "İlk fotoğraf eklenişinde tek seferlik not: 'Task card'larda kurum bilgisi olabilir; fotoğraflar sadece telefonunda saklanır.'"
    final shownNotice = await vm.hasShownFirstPhotoNotice();
    if (!shownNotice && mounted) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Bilgilendirme'),
          content: const Text(
            'Task card\'larda kurum bilgisi olabilir; fotoğraflar sadece telefonunda saklanır.',
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 44)),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Anladım'),
            ),
          ],
        ),
      );
      await vm.markFirstPhotoNoticeShown();
    }

    if (!mounted) return;
    final sourceChoice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Kamera ile Çek'),
              onTap: () => Navigator.of(ctx).pop('camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Galeriden Seç'),
              onTap: () => Navigator.of(ctx).pop('gallery'),
            ),
          ],
        ),
      ),
    );
    if (sourceChoice == null) return;

    try {
      final savedPath = await vm.photoService.pickAndSavePhoto(
        fromCamera: sourceChoice == 'camera',
      );
      if (savedPath != null && mounted) {
        setState(() {
          _photoPaths.add(savedPath);
        });
      }
    } catch (e) {
      // Section 8.12: "Depolama dolu (fotoğraf): Fotoğraf eklenmez, kayıt yine kaydedilir, uyarı verilir"
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Fotoğraf kaydedilemedi (depolama dolu veya izin yok). Kaydınızı fotoğrafsız kaydedebilirsiniz.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _submitForm() async {
    setState(() => _showValidationErrors = true);
    if (!_isFormValid || _isSaving) return;

    final vm = widget.viewModel;

    // 1. If adding a new Extra Task, check if a similar task exists in the catalog (Section 8.6)
    if (_isExtraMode && !_isEditing) {
      final similar = vm.findSimilarCatalogTask(
        _chapterNoCtrl.text,
        _extraDescCtrl.text,
      );
      if (similar != null && mounted) {
        final switchChoice = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Benzer İş Bulundu'),
            content: Text(
              'Bu iş listede var olabilir:\n\n'
              '“${similar.task.aciklama}” (${similar.chapter.ataNo}-00 / ${similar.task.no})\n\n'
              'Onu mu seçmek istersin? (Listedeki işi seçersen defter doluluk yüzdesine dahil edilir.)',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Ek İş Olarak Kaydet'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(120, 44),
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Listedeki İşi Seç'),
              ),
            ],
          ),
        );

        if (switchChoice == true) {
          setState(() {
            _isExtraMode = false;
            _selectedCatalogTask = similar;
            _makeActive = similar.activeEntry == null;
          });
          return;
        }
      }
    }

    // 2. Check duplicate entry on same day, same registration, same task (Section 8.12)
    if (!_isExtraMode && _selectedCatalogTask != null) {
      final isDup = await vm.hasDuplicateEntry(
        taskId: _selectedCatalogTask!.task.id,
        tarih: _selectedDate,
        registration: _registrationCtrl.text,
        excludeEntryId: widget.existingEntry?.id,
      );
      if (isDup && mounted) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Tekrar Kayıt Uyarısı'),
            content: Text(
              'Aynı gün (${DateFormatter.toUiDate(_selectedDate)}) ve aynı tescil (${_registrationCtrl.text.trim().toUpperCase()}) için bu işi zaten kaydetmişsin.\n\nAynı kaydı tekrar mı giriyorsun?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Vazgeç'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(120, 44),
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Evet, Yine de Kaydet'),
              ),
            ],
          ),
        );
        if (proceed != true) return;
      }
    }

    setState(() => _isSaving = true);

    try {
      final supValue = _addingNewSupervisor
          ? _newSupervisorCtrl.text.trim()
          : _selectedSupervisorId!;

      String resolvedSupervisorId = supValue;
      final durVal =
          double.tryParse(_durationCtrl.text.trim().replaceAll(',', '.'));

      if (_isExtraMode) {
        if (widget.existingExtraTask != null) {
          await vm.updateExistingExtraTask(
            extraTask: widget.existingExtraTask!.copyWith(
              chapterNo: _chapterNoCtrl.text.trim().padLeft(2, '0'),
              aciklama: _extraDescCtrl.text.trim(),
              tarih: _selectedDate,
              location: _locationCtrl.text.trim().toUpperCase(),
              acType: _acTypeCtrl.text.trim(),
              registration: _registrationCtrl.text.trim().toUpperCase(),
              kayitRef: _refCtrl.text.trim(),
              bakimTipi: _bakimTipi,
              sureSaat: durVal,
              isTipi: _extraIsTipi,
            ),
            supervisorNameOrId: supValue,
            isNewSupervisorName: _addingNewSupervisor,
            photoPaths: _photoPaths,
          );
        } else {
          final savedExtra = await vm.saveNewExtraTask(
            chapterNo: _chapterNoCtrl.text.trim().padLeft(2, '0'),
            aciklama: _extraDescCtrl.text.trim(),
            tarih: _selectedDate,
            location: _locationCtrl.text.trim().toUpperCase(),
            acType: _acTypeCtrl.text.trim(),
            registration: _registrationCtrl.text.trim().toUpperCase(),
            kayitRef: _refCtrl.text.trim(),
            supervisorNameOrId: supValue,
            isNewSupervisorName: _addingNewSupervisor,
            bakimTipi: _bakimTipi,
            sureSaat: durVal,
            isTipi: _extraIsTipi,
            photoPaths: _photoPaths,
          );
          resolvedSupervisorId = savedExtra.supervisorId;
        }
      } else {
        if (widget.existingEntry != null) {
          await vm.updateExistingEntry(
            entry: widget.existingEntry!.copyWith(
              tarih: _selectedDate,
              location: _locationCtrl.text.trim().toUpperCase(),
              acType: _acTypeCtrl.text.trim(),
              registration: _registrationCtrl.text.trim().toUpperCase(),
              kayitRef: _refCtrl.text.trim(),
              bakimTipi: _bakimTipi,
              sureSaat: durVal,
              aktifMi: _makeActive,
            ),
            supervisorNameOrId: supValue,
            isNewSupervisorName: _addingNewSupervisor,
            photoPaths: _photoPaths,
          );
        } else {
          final savedEntry = await vm.saveNewEntry(
            taskId: _selectedCatalogTask!.task.id,
            chapterId: _selectedCatalogTask!.chapter.id,
            tarih: _selectedDate,
            location: _locationCtrl.text.trim().toUpperCase(),
            acType: _acTypeCtrl.text.trim(),
            registration: _registrationCtrl.text.trim().toUpperCase(),
            kayitRef: _refCtrl.text.trim(),
            supervisorNameOrId: supValue,
            isNewSupervisorName: _addingNewSupervisor,
            bakimTipi: _bakimTipi,
            sureSaat: durVal,
            makeActive: _makeActive,
            photoPaths: _photoPaths,
          );
          resolvedSupervisorId = savedEntry.supervisorId;
        }
      }

      _savedSuccessfully = true;

      if (!mounted) return;
      if (_isEditing) {
        Navigator.of(context).pop(EntryFormResultAction.done);
        return;
      }

      // Section 8.6 Post-save bottom sheet:
      // - "Kaydedildi ✓"
      // - "Aynı detaylarla başka iş ekle" -> preserves date, location, A/C type, registration, supervisor, maintenance type; clears reference & duration
      // - "Bitti" -> returns to İş Ekle screen
      final postAction = await showModalBottomSheet<EntryFormResultAction>(
        context: context,
        isDismissible: false,
        enableDrag: false,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppTheme.activeGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Kaydedildi ✓',
                      style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.activeGreen,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${_registrationCtrl.text.trim().toUpperCase()} · ${_locationCtrl.text.trim().toUpperCase()} · ${_acTypeCtrl.text.trim()} · $_bakimTipi',
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  key: const Key('continue_same_details_btn'),
                  onPressed: () => Navigator.of(ctx)
                      .pop(EntryFormResultAction.continueWithSameDetails),
                  icon: const Icon(Icons.playlist_add_rounded),
                  label: const Text('Aynı detaylarla başka iş ekle'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  key: const Key('finish_entry_btn'),
                  onPressed: () =>
                      Navigator.of(ctx).pop(EntryFormResultAction.done),
                  child: const Text('Bitti'),
                ),
              ],
            ),
          ),
        ),
      );

      if (postAction == EntryFormResultAction.continueWithSameDetails) {
        vm.setCarryOverDetails(
          tarih: _selectedDate,
          location: _locationCtrl.text.trim().toUpperCase(),
          acType: _acTypeCtrl.text.trim(),
          registration: _registrationCtrl.text.trim().toUpperCase(),
          supervisorId: resolvedSupervisorId,
          bakimTipi: _bakimTipi,
        );
      } else {
        vm.clearCarryOverDetails();
      }

      if (mounted) {
        Navigator.of(context)
            .pop(postAction ?? EntryFormResultAction.done);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _locationCtrl.dispose();
    _acTypeCtrl.dispose();
    _registrationCtrl.dispose();
    _refCtrl.dispose();
    _chapterNoCtrl.dispose();
    _extraDescCtrl.dispose();
    _newSupervisorCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final existingActiveEntry = _selectedCatalogTask?.activeEntry;
    final hasExistingActiveOnNew =
        !_isExtraMode && !_isEditing && existingActiveEntry != null;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _saveDraftIfIncomplete();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _isEditing
                ? (_isExtraMode ? 'Ek İşi Düzenle' : 'Kaydı Düzenle')
                : (_isExtraMode ? 'Ek İş Ekle' : 'İş Kaydet'),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: LogbookBadge(
                catalogCode: vm.activeLogbook?.catalog ?? 'B1',
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // Non-editable task header ribbon (Section 8.6)
            if (!_isExtraMode && _selectedCatalogTask != null)
              _buildCatalogTaskRibbon(theme, _selectedCatalogTask!),

            // Active entry warning ribbon (Section 8.7 Rule 2)
            if (hasExistingActiveOnNew)
              _buildExistingActiveBanner(theme, existingActiveEntry),

            // Extra tasks capacity warning when >= 35 (Section 8.6)
            if (_isExtraMode && vm.extraTasks.length >= 35)
              Container(
                width: double.infinity,
                color: Colors.amber.withValues(alpha: 0.2),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Colors.amber.shade800,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Formdaki ek iş sayfaları dolmak üzere (${vm.extraTasks.length}/40); Excel\'e ek sayfa eklenecek.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Draft restoration banner (Section 8.6)
            if (_pendingDraft != null)
              Container(
                width: double.infinity,
                color: AppTheme.primaryBlue.withValues(alpha: 0.14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.restore_page_rounded,
                      color: AppTheme.primaryBlue,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Yarım kalan kaydın var, devam et?',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton(
                      onPressed: _discardDraft,
                      child: const Text('Sil'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(90, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () => _applyDraft(_pendingDraft!),
                      child: const Text('Devam Et'),
                    ),
                  ],
                ),
              ),

            // Form scroll area
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_isExtraMode) ...[
                    _buildExtraTaskHeaderFields(theme, vm),
                    const SizedBox(height: 16),
                  ],

                  // 1. Date Field
                  _buildSectionLabel('Tarih (DD/MM/YY) *'),
                  const SizedBox(height: 6),
                  InkWell(
                    key: const Key('entry_date_picker_btn'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.calendar_today_rounded),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${DateFormatter.toUiDate(_selectedDate)} (${DateFormatter.toExcelDisplay(_selectedDate)})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const Text(
                            'Değiştir',
                            style: TextStyle(
                              color: AppTheme.primaryBlue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Location Field + Recent Chips
                  _buildSectionLabel('Location *'),
                  const SizedBox(height: 6),
                  if (vm.locationLookups.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: vm.locationLookups.take(5).map((loc) {
                        final selected = _locationCtrl.text.trim().toUpperCase() ==
                            loc.deger.toUpperCase();
                        return ChoiceChip(
                          label: Text(loc.deger),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _locationCtrl.text = loc.deger);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    key: const Key('entry_location_input'),
                    controller: _locationCtrl,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    onChanged: (v) {
                      final upper = v.toUpperCase();
                      if (upper != v) {
                        _locationCtrl.value = _locationCtrl.value.copyWith(
                          text: upper,
                          selection: TextSelection.collapsed(
                            offset: upper.length,
                          ),
                        );
                      }
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: 'Örn: IST, SAW',
                      counterText: '',
                      errorText: _showValidationErrors &&
                              _locationCtrl.text.trim().isEmpty
                          ? 'Location zorunludur'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. A/C Type Field + Recent Chips
                  _buildSectionLabel('A/C Type *'),
                  const SizedBox(height: 6),
                  if (vm.acTypeLookups.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: vm.acTypeLookups.take(5).map((ac) {
                        final selected =
                            _acTypeCtrl.text.trim() == ac.deger;
                        return ChoiceChip(
                          label: Text(ac.deger),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _acTypeCtrl.text = ac.deger);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    key: const Key('entry_actype_input'),
                    controller: _acTypeCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Örn: B737-800, A320-200',
                      errorText: _showValidationErrors &&
                              _acTypeCtrl.text.trim().isEmpty
                          ? 'Uçak tipi zorunludur'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Registration Field + Recent Chips
                  _buildSectionLabel('Registration *'),
                  const SizedBox(height: 6),
                  if (vm.registrationLookups.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: vm.registrationLookups.take(5).map((reg) {
                        final selected =
                            _registrationCtrl.text.trim().toUpperCase() ==
                                reg.deger.toUpperCase();
                        return ChoiceChip(
                          label: Text(reg.deger),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _registrationCtrl.text = reg.deger);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    key: const Key('entry_registration_input'),
                    controller: _registrationCtrl,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (v) {
                      final upper = v.toUpperCase();
                      if (upper != v) {
                        _registrationCtrl.value =
                            _registrationCtrl.value.copyWith(
                          text: upper,
                          selection: TextSelection.collapsed(
                            offset: upper.length,
                          ),
                        );
                      }
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: 'Örn: TC-JNA',
                      errorText: _showValidationErrors &&
                              _registrationCtrl.text.trim().isEmpty
                          ? 'Tescil (Registration) zorunludur'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 5. Bakımın Tipi (Fixed choices, Section 4.2)
                  _buildSectionLabel('Bakımın Tipi *'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _bakimTipiOptions.map((type) {
                      final selected = _bakimTipi == type;
                      return ChoiceChip(
                        key: Key('maint_type_$type'),
                        label: Text(type),
                        selected: selected,
                        onSelected: (_) {
                          setState(() => _bakimTipi = type);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // 6. Zaman (Saat) (Man-hours in 0.5 steps, Section 4.2)
                  _buildSectionLabel('Zaman (Saat) *'),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      IconButton.filledTonal(
                        key: const Key('entry_duration_minus_btn'),
                        icon: const Icon(Icons.remove_rounded),
                        onPressed: () {
                          final current = double.tryParse(
                                _durationCtrl.text.trim().replaceAll(',', '.'),
                              ) ??
                              1.0;
                          final next = (current - 0.5).clamp(0.5, 99.0);
                          setState(() {
                            _durationCtrl.text = next % 1 == 0
                                ? next.toInt().toString()
                                : next.toString().replaceAll('.', ',');
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: const Key('entry_duration_input'),
                          controller: _durationCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Örn: 1,5',
                            suffixText: 'saat',
                            errorText: _showValidationErrors &&
                                    (double.tryParse(_durationCtrl.text
                                                .trim()
                                                .replaceAll(',', '.')) ==
                                            null ||
                                        double.parse(_durationCtrl.text
                                                .trim()
                                                .replaceAll(',', '.')) <=
                                            0)
                                ? 'Zaman (Saat) zorunludur (örn: 1,5)'
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        key: const Key('entry_duration_plus_btn'),
                        icon: const Icon(Icons.add_rounded),
                        onPressed: () {
                          final current = double.tryParse(
                                _durationCtrl.text.trim().replaceAll(',', '.'),
                              ) ??
                              0.5;
                          final next = current + 0.5;
                          setState(() {
                            _durationCtrl.text = next % 1 == 0
                                ? next.toInt().toString()
                                : next.toString().replaceAll('.', ',');
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 7. Maintenance Record Reference (Optional, max 2 lines)
                  _buildSectionLabel(
                    'Maintenance Record Reference (İsteğe bağlı, en fazla 2 satır)',
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    key: const Key('entry_ref_input'),
                    controller: _refCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Örn: WO-2026-4812\nTC-032-11',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 6. Supervisor Field (Select from saved or add new)
                  _buildSectionLabel('Supervisor (Onaylayıcı) *'),
                  const SizedBox(height: 6),
                  if (vm.supervisors.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...vm.supervisors.map((sup) {
                          final selected = !_addingNewSupervisor &&
                              _selectedSupervisorId == sup.id;
                          return ChoiceChip(
                            label: Text(sup.adSoyad),
                            selected: selected,
                            onSelected: (_) {
                              setState(() {
                                _addingNewSupervisor = false;
                                _selectedSupervisorId = sup.id;
                              });
                            },
                          );
                        }),
                        ActionChip(
                          avatar: const Icon(Icons.person_add_alt_1, size: 16),
                          label: const Text('+ Yeni kişi'),
                          onPressed: () {
                            setState(() {
                              _addingNewSupervisor = true;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (_addingNewSupervisor || vm.supervisors.isEmpty)
                    TextField(
                      key: const Key('entry_supervisor_input'),
                      controller: _newSupervisorCtrl,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Yeni Onaylayıcı Adı Soyadı',
                        hintText: 'Örn: Ahmet Yılmaz',
                        prefixIcon: const Icon(Icons.badge_outlined),
                        suffixIcon: vm.supervisors.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close),
                                tooltip: 'Kayıtlı listeden seç',
                                onPressed: () {
                                  setState(() {
                                    _addingNewSupervisor = false;
                                    _selectedSupervisorId ??=
                                        vm.supervisors.first.id;
                                  });
                                },
                              )
                            : null,
                        errorText: _showValidationErrors &&
                                _newSupervisorCtrl.text.trim().isEmpty
                            ? 'Onaylayıcı adı soyadı zorunludur'
                            : null,
                      ),
                    ),
                  const SizedBox(height: 20),

                  // 7. Task Card Photos (Optional, up to 3 — Section 8.8)
                  _buildSectionLabel(
                    'Task Card Fotoğrafı (İsteğe bağlı, ${_photoPaths.length}/3)',
                  ),
                  const SizedBox(height: 8),
                  _buildPhotoSection(theme),
                  const SizedBox(height: 24),
                ],
              ),
            ),

            // Fixed bottom Save button (Section 8.1 & 8.6: min 48dp, bottom-anchored)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: theme.cardTheme.color,
                border: Border(
                  top: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
                ),
              ),
              child: SafeArea(
                top: false,
                child: ElevatedButton.icon(
                  key: const Key('entry_save_btn'),
                  onPressed: _isSaving ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isFormValid
                        ? AppTheme.primaryBlue
                        : Colors.grey.shade500,
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(_isEditing ? 'Değişiklikleri Kaydet' : 'Kaydet'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCatalogTaskRibbon(ThemeData theme, TaskWithStatus item) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.primaryBlue.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(
            color: AppTheme.primaryBlue.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TaskTypeChip(taskType: item.task.isTipi),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.task.aciklama,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExistingActiveBanner(ThemeData theme, EntryModel activeEntry) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.16),
        border: Border(
          bottom: BorderSide(color: Colors.amber.shade600),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bu işin aktif bir kaydı var (${DateFormatter.toUiDate(activeEntry.tarih)}, ${activeEntry.registration}). '
            '${_makeActive ? "Bu yeni kayıt aktif yapılacak." : "Yeni kayıt pasif olarak eklenecek."}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Bu kaydı aktif yap',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              Switch(
                key: const Key('make_active_switch'),
                value: _makeActive,
                onChanged: (val) => setState(() => _makeActive = val),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExtraTaskHeaderFields(ThemeData theme, AppViewModel vm) {
    final chapters = vm.progress?.chapters ?? const [];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const EntryStatusBadge(isActive: true, isExtraTask: true),
                const SizedBox(width: 8),
                Text(
                  'Additional Tasks (Listede Olmayan İş)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildSectionLabel('Chapter No (2 Haneli ATA) *'),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    key: const Key('extra_chapter_input'),
                    controller: _chapterNoCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 2,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Örn: 24',
                      counterText: '',
                      errorText: _showValidationErrors &&
                              _chapterNoCtrl.text.trim().isEmpty
                          ? 'ATA No zorunlu'
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                if (chapters.isNotEmpty)
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      initialValue: chapters.any((c) =>
                              c.chapter.ataNo ==
                              _chapterNoCtrl.text.trim().padLeft(2, '0'))
                          ? _chapterNoCtrl.text.trim().padLeft(2, '0')
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Chapter Seç',
                      ),
                      isExpanded: true,
                      items: chapters
                          .map(
                            (cp) => DropdownMenuItem(
                              value: cp.chapter.ataNo,
                              child: Text(
                                '${cp.chapter.ataNo} - ${cp.chapter.ad}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _chapterNoCtrl.text = val);
                        }
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            _buildSectionLabel('Task Açıklaması *'),
            const SizedBox(height: 6),
            TextField(
              key: const Key('extra_desc_input'),
              controller: _extraDescCtrl,
              maxLines: 2,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Yapılan bakım işinin açıklaması...',
                errorText: _showValidationErrors &&
                        _extraDescCtrl.text.trim().isEmpty
                    ? 'İş açıklaması zorunludur'
                    : null,
              ),
            ),
            const SizedBox(height: 14),
            _buildSectionLabel('İşlem Türü (İsteğe bağlı)'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  key: const Key('extra_type_none'),
                  label: const Text('Belirtilmedi'),
                  selected: _extraIsTipi == TaskType.none,
                  onSelected: (_) =>
                      setState(() => _extraIsTipi = TaskType.none),
                ),
                for (final t in [
                  TaskType.removeInstall,
                  TaskType.testAdjust,
                  TaskType.ground,
                  TaskType.inspect,
                  TaskType.repairMel,
                  TaskType.troubleshoot,
                ])
                  ChoiceChip(
                    key: Key('extra_type_${t.key}'),
                    label: Text(t.label),
                    selected: _extraIsTipi == t,
                    onSelected: (_) => setState(() => _extraIsTipi = t),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSection(ThemeData theme) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (var i = 0; i < _photoPaths.length; i++)
          GestureDetector(
            onTap: () {
              final path = _photoPaths[i];
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => FullScreenPhotoViewer(
                    filePath: path,
                    onDelete: () {
                      setState(() {
                        _photoPaths.removeAt(i);
                      });
                    },
                  ),
                ),
              );
            },
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 96,
                    height: 96,
                    color: Colors.black12,
                    child: File(_photoPaths[i]).existsSync()
                        ? Image.file(
                            File(_photoPaths[i]),
                            fit: BoxFit.cover,
                            cacheWidth: 240,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.broken_image_outlined),
                          )
                        : const Icon(Icons.broken_image_outlined),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 4,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _photoPaths.removeAt(i);
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.black87,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_photoPaths.length < 3)
          InkWell(
            key: const Key('add_photo_box'),
            borderRadius: BorderRadius.circular(12),
            onTap: _handleAddPhoto,
            child: Container(
              width: _photoPaths.isEmpty ? double.infinity : 96,
              height: _photoPaths.isEmpty ? 64 : 96,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.5),
                  width: 1.5,
                ),
                color: AppTheme.primaryBlue.withValues(alpha: 0.05),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.add_a_photo_outlined,
                    color: AppTheme.primaryBlue,
                  ),
                  if (_photoPaths.isEmpty) ...[
                    const SizedBox(width: 10),
                    const Text(
                      '+ Task card fotoğrafı ekle',
                      style: TextStyle(
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 13.5,
      ),
    );
  }
}

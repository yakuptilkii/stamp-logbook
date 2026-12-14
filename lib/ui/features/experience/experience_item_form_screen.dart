import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../data/services/ocr_service.dart';
import '../../../data/services/task_card_extractor.dart';
import '../../../domain/models/experience_models.dart';
import '../../../domain/models/followup_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../core/free_task_form.dart';
import '../../view_models/app_view_model.dart';
import '../followup/followup_note_detail_screen.dart';
import 'ocr_debug_screen.dart';

enum ExperienceFormPostAction {
  done,
  continueWithSameDetails,
  scanAnother,
}

class ExperienceItemFormScreen extends StatefulWidget {
  final AppViewModel viewModel;
  final ExperienceItemModel? existingItem;
  final TaskCardExtractionResult? scanExtraction;
  final DocumentExtractionResult? scanDocumentExtraction;
  final String? scannedPhotoPath;
  final String? scannedOriginalPath;
  final OcrResult? scanOcrResult;
  final String? initialAtaCode;
  final bool suppressPostSaveSheet;

  const ExperienceItemFormScreen({
    super.key,
    required this.viewModel,
    this.existingItem,
    this.scanExtraction,
    this.scanDocumentExtraction,
    this.scannedPhotoPath,
    this.scannedOriginalPath,
    this.scanOcrResult,
    this.initialAtaCode,
    this.suppressPostSaveSheet = false,
  });

  @override
  State<ExperienceItemFormScreen> createState() =>
      _ExperienceItemFormScreenState();
}

class _ExperienceItemFormScreenState extends State<ExperienceItemFormScreen> {
  final GlobalKey<FreeTaskFormState> _formKey = GlobalKey<FreeTaskFormState>();

  bool _isReady = false;
  bool _isSaving = false;
  int _unreviewedCheckCount = 0;

  String _initAta = '';
  String _initDesc = '';
  DateTime _initDate = DateTime.now();
  String _initAcModel = '';
  String _initAcReg = '';
  String _initLocation = '';
  String _initRefNo = '';
  double? _initDuration;
  String? _initSupervisorId;
  String? _initSupervisorName;
  String _initNotes = '';
  List<String> _initPhotos = [];

  bool get _isEditing => widget.existingItem != null;
  bool get _isReadOnlyFromLogbook =>
      widget.existingItem != null && widget.existingItem!.isFromLogbook;

  @override
  void initState() {
    super.initState();
    _loadInitialValues();
  }

  Future<void> _loadInitialValues() async {
    final vm = widget.viewModel;

    if (widget.existingItem != null) {
      final item = widget.existingItem!;
      _initAta = item.ataCode;
      _initDesc = item.description;
      _initDate = item.tarih;
      _initAcModel = item.acModel;
      _initAcReg = item.acReg;
      _initLocation = item.location;
      _initRefNo = item.refNo;
      _initDuration = item.durationHours;
      _initSupervisorId = item.supervisorId.isEmpty ? null : item.supervisorId;
      _initSupervisorName =
          (item.supervisorName == null || item.supervisorName!.isEmpty)
              ? null
              : item.supervisorName;
      _initNotes = item.notes;
      _initPhotos = item.photos.map((p) => p.dosyaYolu).toList();
      if (mounted) setState(() => _isReady = true);
      return;
    }

    // Tarama modunda önceki kayıttan sessizce veri kopyalama (sıfır uydurma değer).
    if (widget.scanExtraction == null) {
      final carry = vm.carryOverDetails;
      if (carry != null) {
        _initDate = carry.tarih;
        _initLocation = carry.location;
        _initAcModel = carry.acType;
        _initAcReg = carry.registration;
        _initSupervisorId = carry.supervisorId.isEmpty ? null : carry.supervisorId;
      } else {
        final lastItem = await vm.getLastExperienceItemForDefaults();
        if (lastItem != null) {
          _initLocation = lastItem.location;
          _initAcModel = lastItem.acModel;
          _initAcReg = lastItem.acReg;
          _initSupervisorId =
              lastItem.supervisorId.isEmpty ? null : lastItem.supervisorId;
        } else if (vm.supervisors.isNotEmpty) {
          _initSupervisorId = vm.supervisors.first.id;
        }
      }
    }

    if (widget.initialAtaCode != null) {
      _initAta = widget.initialAtaCode!;
    }

    // Apply scan extraction values strictly (leave missing fields empty).
    final scan = widget.scanExtraction;
    if (scan != null) {
      if (scan.ataCode.shouldAutoFill && scan.ataCode.value != null) {
        _initAta = scan.ataCode.value!;
      }
      if (scan.description.shouldAutoFill && scan.description.value != null) {
        _initDesc = scan.description.value!;
      }
      if (scan.date.shouldAutoFill && scan.date.value != null) {
        _initDate = scan.date.value!;
      }
      if (scan.acModel.shouldAutoFill && scan.acModel.value != null) {
        _initAcModel = scan.acModel.value!;
      }
      if (scan.acReg.shouldAutoFill && scan.acReg.value != null) {
        _initAcReg = scan.acReg.value!;
      }
      if (scan.location.shouldAutoFill && scan.location.value != null) {
        _initLocation = scan.location.value!;
      }
      if (scan.refNo.shouldAutoFill && scan.refNo.value != null) {
        _initRefNo = scan.refNo.value!;
      }
      if (scan.durationHours.shouldAutoFill &&
          scan.durationHours.value != null) {
        _initDuration = scan.durationHours.value;
      }
      if (scan.approverStamp.shouldAutoFill &&
          scan.approverStamp.value != null) {
        final stamp = scan.approverStamp.value!.trim();
        final learnedId =
            vm.scanLearningState.stampToSupervisorId[stamp.toUpperCase()];
        if (learnedId != null &&
            vm.supervisors.any((s) => s.id == learnedId)) {
          _initSupervisorId = learnedId;
        } else {
          final byMatch = vm.supervisors
              .where(
                (s) =>
                    s.adSoyad.toUpperCase().contains(stamp.toUpperCase()) ||
                    stamp.toUpperCase().contains(s.adSoyad.toUpperCase()),
              )
              .firstOrNull;
          if (byMatch != null) {
            _initSupervisorId = byMatch.id;
          } else {
            _initSupervisorName = stamp;
          }
        }
      }
      _unreviewedCheckCount = scan.reviewRequiredCount;
    }

    if (widget.scannedPhotoPath != null) {
      _initPhotos = [widget.scannedPhotoPath!];
    }

    if (scan != null) {
      debugPrint(
        '[STAMP-OCR] 6. forma aktarılan: ata=$_initAta, reg=$_initAcReg, '
        'tip=$_initAcModel, yer=$_initLocation, ref=$_initRefNo, '
        'tarih=${_initDate.toIso8601String().substring(0, 10)}, '
        'süre=$_initDuration, açıklama=$_initDesc',
      );
    }

    if (mounted) setState(() => _isReady = true);
  }

  Future<String?> _pickPhoto(bool fromCamera) async {
    final vm = widget.viewModel;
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
    return vm.photoService.pickAndSavePhoto(fromCamera: fromCamera);
  }

  Future<void> _submit() async {
    if (_isSaving || _isReadOnlyFromLogbook) return;
    final submission = _formKey.currentState?.validateAndGetSubmission();
    if (submission == null) return;

    setState(() => _isSaving = true);
    final vm = widget.viewModel;
    final s = vm.strings;

    try {
      String resolvedSupervisorId = '';
      if (_isEditing) {
        final updated = await vm.updateExistingExperienceItem(
          item: widget.existingItem!.copyWith(
            ataCode: submission.ataCode,
            description: submission.description,
            tarih: submission.tarih,
            acModel: submission.acModel,
            acReg: submission.acReg,
            location: submission.location,
            refNo: submission.refNo,
            durationHours: submission.durationHours,
            clearDurationHours: submission.durationHours == null,
            notes: submission.notes,
          ),
          supervisorNameOrId: submission.supervisorValue,
          isNewSupervisorName: submission.isNewSupervisorName,
          photoPaths: submission.photoPaths,
        );
        resolvedSupervisorId = updated.supervisorId;
        if (mounted) {
          Navigator.of(context).pop(ExperienceFormPostAction.done);
        }
        return;
      }

      final saved = await vm.saveNewExperienceItem(
        ataCode: submission.ataCode,
        description: submission.description,
        tarih: submission.tarih,
        acModel: submission.acModel,
        acReg: submission.acReg,
        location: submission.location,
        refNo: submission.refNo,
        durationHours: submission.durationHours,
        supervisorNameOrId: submission.supervisorValue,
        isNewSupervisorName: submission.isNewSupervisorName,
        notes: submission.notes,
        source: widget.scanExtraction != null
            ? ExperienceSource.scan
            : ExperienceSource.manual,
        photoPaths: submission.photoPaths,
      );
      resolvedSupervisorId = saved.supervisorId;

      if (widget.scanExtraction != null) {
        await vm.recordScanCorrections(
          ocr: widget.scanOcrResult,
          extraction: widget.scanExtraction,
          ataCode: submission.ataCode,
          location: submission.location,
          acReg: submission.acReg,
          acModel: submission.acModel,
          refNo: submission.refNo,
          supervisorId: resolvedSupervisorId,
        );

        final scan = widget.scanExtraction!;
        if (scan.detectedProfile.startsWith('AI_')) {
          final correctedFields = <String>[];
          if ((scan.ataCode.value ?? '') != submission.ataCode) {
            correctedFields.add('ata');
          }
          if ((scan.description.value ?? '') != submission.description) {
            correctedFields.add('description');
          }
          if ((scan.acReg.value ?? '') != submission.acReg) {
            correctedFields.add('registration');
          }
          if ((scan.acModel.value ?? '') != submission.acModel) {
            correctedFields.add('acType');
          }
          if ((scan.location.value ?? '') != submission.location) {
            correctedFields.add('station');
          }
          if ((scan.refNo.value ?? '') != submission.refNo) {
            correctedFields.add('recordRef');
          }
          if (scan.durationHours.value != submission.durationHours) {
            correctedFields.add('durationHours');
          }
          await vm.aiScanService.recordCorrectedFieldNames(correctedFields);
        }
      }

      if (!mounted) return;

      if (widget.suppressPostSaveSheet) {
        Navigator.of(context).pop(ExperienceFormPostAction.done);
        return;
      }

      // Section 5.5 Tab 1: Post-save bottom sheet:
      // "Aynı detaylarla başka item ekle" / "Tara" / "Bitti"
      final postAction = await showModalBottomSheet<ExperienceFormPostAction>(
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
                      s.savedSuccess,
                      style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.activeGreen,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'ATA ${submission.ataCode} · ${submission.description}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  key: const Key('exp_continue_same_details_btn'),
                  onPressed: () => Navigator.of(ctx).pop(
                    ExperienceFormPostAction.continueWithSameDetails,
                  ),
                  icon: const Icon(Icons.playlist_add_rounded),
                  label: Text(s.addAnotherSameDetails),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const Key('exp_post_save_scan_btn'),
                  onPressed: () => Navigator.of(ctx).pop(
                    ExperienceFormPostAction.scanAnother,
                  ),
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: Text(s.scanCard),
                ),
                const SizedBox(height: 10),
                TextButton(
                  key: const Key('exp_finish_entry_btn'),
                  onPressed: () =>
                      Navigator.of(ctx).pop(ExperienceFormPostAction.done),
                  child: Text(s.done),
                ),
              ],
            ),
          ),
        ),
      );

      if (postAction == ExperienceFormPostAction.continueWithSameDetails) {
        vm.setCarryOverDetails(
          tarih: submission.tarih,
          location: submission.location,
          acType: submission.acModel,
          registration: submission.acReg,
          supervisorId: resolvedSupervisorId,
        );
      } else {
        vm.clearCarryOverDetails();
      }

      if (mounted) {
        Navigator.of(context).pop(postAction ?? ExperienceFormPostAction.done);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _openInLogbook() {
    final vm = widget.viewModel;
    Navigator.of(context).pop();
    vm.setTabIndex(2); // Kayıtlarım tab in Logbook
    vm.openModule(ActiveModule.logbook);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final s = vm.strings;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isReadOnlyFromLogbook
              ? 'Item Detayı (Logbook)'
              : (_isEditing ? 'Item Düzenle' : 'Experience Item Ekle'),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: LogbookBadge(catalogCode: vm.licenseCategory),
          ),
        ],
      ),
      body: !_isReady
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_isReadOnlyFromLogbook)
                  Container(
                    width: double.infinity,
                    color: AppTheme.primaryBlue.withValues(alpha: 0.14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.sync_rounded,
                          color: AppTheme.primaryBlue,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Bu kayıt Logbook modülünden otomatik eklendi (Salt okunur).',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          key: const Key('edit_in_logbook_btn'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(120, 38),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: _openInLogbook,
                          child: Text(s.editInLogbook),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.existingItem != null)
                          FutureBuilder<List<FollowUpNoteModel>>(
                            future: vm.getLinkedFollowUpNotes(
                              targetType: FollowUpLinkTargetType.experienceItem,
                              targetId: widget.existingItem!.id,
                            ),
                            builder: (context, snapshot) {
                              final linked = snapshot.data ?? const [];
                              if (linked.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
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
                                                builder: (_) =>
                                                    FollowUpNoteDetailScreen(
                                                  viewModel: vm,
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
                        FreeTaskForm(
                          key: _formKey,
                          isExperienceMode: true,
                          readOnly: _isReadOnlyFromLogbook,
                          ataChapters: vm.ataChapters,
                          locationLookups: vm.locationLookups,
                          acTypeLookups: vm.acTypeLookups,
                          registrationLookups: vm.registrationLookups,
                          supervisors: vm.supervisors,
                          initialAtaCode: _initAta,
                          initialDescription: _initDesc,
                          initialDate: _initDate,
                          initialAcModel: _initAcModel,
                          initialAcReg: _initAcReg,
                          initialLocation: _initLocation,
                          initialRefNo: _initRefNo,
                          initialDurationHours: _initDuration,
                          initialSupervisorId: _initSupervisorId,
                          initialSupervisorName: _initSupervisorName,
                          initialNotes: _initNotes,
                          initialPhotoPaths: _initPhotos,
                          scanExtraction: widget.scanExtraction,
                          scannedPreviewPhotoPath: widget.scannedPhotoPath,
                          scannedOriginalPath: widget.scannedOriginalPath,
                          scanOcrResult: widget.scanOcrResult,
                          onReviewCountChanged: (count) {
                            if (_unreviewedCheckCount != count && mounted) {
                              setState(() => _unreviewedCheckCount = count);
                            }
                          },
                          onPickPhoto: _pickPhoto,
                          onInspectOcr: kDebugMode &&
                                  widget.scanOcrResult != null &&
                                  widget.scanExtraction != null
                              ? () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => OcrDebugScreen(
                                        imagePath: widget.scannedOriginalPath ??
                                            widget.scannedPhotoPath ??
                                            '',
                                        ocr: widget.scanOcrResult!,
                                        extraction: widget.scanExtraction!,
                                        documentExtraction:
                                            widget.scanDocumentExtraction,
                                      ),
                                    ),
                                  );
                                }
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                if (!_isReadOnlyFromLogbook)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardTheme.color,
                      border: Border(
                        top: BorderSide(
                          color: Colors.grey.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: ElevatedButton.icon(
                        key: const Key('save_experience_item_btn'),
                        onPressed: _isSaving ? null : _submit,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text(
                          widget.scanExtraction != null
                              ? 'Onayla ve Kaydet'
                              : s.save,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

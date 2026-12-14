import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/services/ocr_service.dart';
import '../../data/services/task_card_extractor.dart';
import '../../domain/models/experience_models.dart';
import '../../domain/models/logbook_models.dart';
import 'app_theme.dart';
import 'common_widgets.dart';
import 'scan_region_inspector.dart';

/// Shared form data submitted by [FreeTaskForm].
class FreeTaskFormSubmission {
  final String ataCode;
  final String description;
  final DateTime tarih;
  final String acModel;
  final String acReg;
  final String location;
  final String refNo;
  final double? durationHours;
  final String supervisorValue;
  final bool isNewSupervisorName;
  final String notes;
  final List<String> photoPaths;

  const FreeTaskFormSubmission({
    required this.ataCode,
    required this.description,
    required this.tarih,
    required this.acModel,
    required this.acReg,
    required this.location,
    required this.refNo,
    this.durationHours,
    required this.supervisorValue,
    required this.isNewSupervisorName,
    required this.notes,
    required this.photoPaths,
  });
}

/// Section 7.1: Shared reusable form widget (`FreeTaskForm`) used by both:
/// - Logbook -> Ek İş (`isExperienceMode = false`: Duration & Notes hidden, maxPhotos = 3, location/acModel/acReg/supervisor required)
/// - Experience -> Item (`isExperienceMode = true`: All fields visible, maxPhotos = 5, only ATA/Description/Date strictly required, scan badges & confidence borders supported)
class FreeTaskForm extends StatefulWidget {
  final bool isExperienceMode;
  final bool readOnly;
  final List<AtaChapterModel> ataChapters;
  final List<LookupModel> locationLookups;
  final List<LookupModel> acTypeLookups;
  final List<LookupModel> registrationLookups;
  final List<SupervisorModel> supervisors;

  final String initialAtaCode;
  final String initialDescription;
  final DateTime initialDate;
  final String initialAcModel;
  final String initialAcReg;
  final String initialLocation;
  final String initialRefNo;
  final double? initialDurationHours;
  final String? initialSupervisorId;
  final String? initialSupervisorName;
  final String initialNotes;
  final List<String> initialPhotoPaths;

  /// Optional scan extraction result for highlighting scanned / medium-confidence fields (Section 6.2).
  final TaskCardExtractionResult? scanExtraction;
  final String? scannedPreviewPhotoPath;
  final String? scannedOriginalPath;
  final OcrResult? scanOcrResult;
  final ValueChanged<int>? onReviewCountChanged;

  final Future<String?> Function(bool fromCamera) onPickPhoto;
  final VoidCallback? onScanRequested;
  final VoidCallback? onInspectOcr;

  const FreeTaskForm({
    super.key,
    required this.isExperienceMode,
    this.readOnly = false,
    required this.ataChapters,
    required this.locationLookups,
    required this.acTypeLookups,
    required this.registrationLookups,
    required this.supervisors,
    this.initialAtaCode = '',
    this.initialDescription = '',
    required this.initialDate,
    this.initialAcModel = '',
    this.initialAcReg = '',
    this.initialLocation = '',
    this.initialRefNo = '',
    this.initialDurationHours,
    this.initialSupervisorId,
    this.initialSupervisorName,
    this.initialNotes = '',
    this.initialPhotoPaths = const [],
    this.scanExtraction,
    this.scannedPreviewPhotoPath,
    this.scannedOriginalPath,
    this.scanOcrResult,
    this.onReviewCountChanged,
    required this.onPickPhoto,
    this.onScanRequested,
    this.onInspectOcr,
  });

  @override
  State<FreeTaskForm> createState() => FreeTaskFormState();
}

class FreeTaskFormState extends State<FreeTaskForm> {
  late TextEditingController _ataCtrl;
  late TextEditingController _descCtrl;
  late DateTime _selectedDate;
  late TextEditingController _acModelCtrl;
  late TextEditingController _acRegCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _refCtrl;
  late TextEditingController _durationCtrl;
  late TextEditingController _notesCtrl;
  late TextEditingController _newSupervisorCtrl;

  String? _selectedSupervisorId;
  bool _addingNewSupervisor = false;
  late List<String> _photoPaths;
  bool _showValidationErrors = false;

  // Track which fields were auto-filled by scan and not yet manually edited
  final Set<String> _scannedFields = {};
  final Map<String, ScanConfidenceBand> _fieldConfidence = {};
  final Set<String> _reviewedFields = {};

  int get maxPhotos => widget.isExperienceMode ? 5 : 3;

  static const List<String> _reviewFieldOrder = [
    'ata',
    'desc',
    'date',
    'acModel',
    'acReg',
    'supervisor',
    'location',
    'refNo',
    'duration',
  ];

  bool _isFieldValueEmpty(String key) {
    return switch (key) {
      'ata' => _ataCtrl.text.trim().isEmpty,
      'desc' => _descCtrl.text.trim().isEmpty,
      'date' => widget.scanExtraction?.date.value == null &&
          !_reviewedFields.contains('date'),
      'acModel' => _acModelCtrl.text.trim().isEmpty,
      'acReg' => _acRegCtrl.text.trim().isEmpty,
      'location' => _locationCtrl.text.trim().isEmpty,
      'refNo' => _refCtrl.text.trim().isEmpty,
      'duration' => _durationCtrl.text.trim().isEmpty,
      'supervisor' => _addingNewSupervisor
          ? _newSupervisorCtrl.text.trim().isEmpty
          : (_selectedSupervisorId == null || _selectedSupervisorId!.isEmpty),
      _ => true,
    };
  }

  ScannedFieldResult<dynamic>? _scanFieldResultFor(String key) {
    final scan = widget.scanExtraction;
    if (scan == null) return null;
    return switch (key) {
      'ata' => scan.ataCode,
      'desc' => scan.description,
      'date' => scan.date,
      'acModel' => scan.acModel,
      'acReg' => scan.acReg,
      'location' => scan.location,
      'refNo' => scan.refNo,
      'duration' => scan.durationHours,
      'supervisor' => scan.approverStamp,
      _ => null,
    };
  }

  String _fieldTitle(String key) {
    return switch (key) {
      'ata' => 'ATA Chapter',
      'desc' => 'Açıklama',
      'date' => 'Tarih',
      'acModel' => 'Uçak Tipi',
      'acReg' => 'Uçak Tescili',
      'location' => 'İstasyon / Yer',
      'refNo' => 'Referans No',
      'duration' => 'Süre (Saat)',
      'supervisor' => 'Onaylayıcı / Mühür',
      _ => key,
    };
  }

  String _currentFieldDisplayValue(String key) {
    return switch (key) {
      'ata' => _ataCtrl.text.trim(),
      'desc' => _descCtrl.text.trim(),
      'date' => DateFormatter.toUiDate(_selectedDate),
      'acModel' => _acModelCtrl.text.trim(),
      'acReg' => _acRegCtrl.text.trim(),
      'location' => _locationCtrl.text.trim(),
      'refNo' => _refCtrl.text.trim(),
      'duration' => _durationCtrl.text.trim(),
      'supervisor' => _addingNewSupervisor
          ? _newSupervisorCtrl.text.trim()
          : (widget.supervisors
                  .where((s) => s.id == _selectedSupervisorId)
                  .map((s) => s.adSoyad)
                  .firstOrNull ??
              ''),
      _ => '',
    };
  }

  List<String> get _pendingReviewKeys {
    if (widget.scanExtraction == null) return const [];
    return [
      for (final key in _reviewFieldOrder)
        if (_fieldConfidence[key] == ScanConfidenceBand.medium &&
            !_reviewedFields.contains(key) &&
            !_isFieldValueEmpty(key))
          key,
    ];
  }

  int get unreviewedCheckCount => _pendingReviewKeys.length;

  void _notifyReviewCount() {
    widget.onReviewCountChanged?.call(unreviewedCheckCount);
  }

  @override
  void initState() {
    super.initState();
    _ataCtrl = TextEditingController(text: widget.initialAtaCode);
    _descCtrl = TextEditingController(text: widget.initialDescription);
    _selectedDate = widget.initialDate;
    _acModelCtrl = TextEditingController(text: widget.initialAcModel);
    _acRegCtrl = TextEditingController(text: widget.initialAcReg);
    _locationCtrl = TextEditingController(text: widget.initialLocation);
    _refCtrl = TextEditingController(text: widget.initialRefNo);
    _durationCtrl = TextEditingController(
      text: widget.initialDurationHours != null
          ? widget.initialDurationHours!.toStringAsFixed(1)
          : '',
    );
    _notesCtrl = TextEditingController(text: widget.initialNotes);
    _newSupervisorCtrl = TextEditingController();
    _selectedSupervisorId = widget.initialSupervisorId;

    if (widget.supervisors.isEmpty) {
      _addingNewSupervisor = true;
      if ((widget.initialSupervisorName ?? '').trim().isNotEmpty) {
        _newSupervisorCtrl.text = widget.initialSupervisorName!.trim();
      }
    } else {
      final hasMatchingId =
          _selectedSupervisorId != null &&
          _selectedSupervisorId!.isNotEmpty &&
          widget.supervisors.any((s) => s.id == _selectedSupervisorId);
      if (!hasMatchingId &&
          (widget.initialSupervisorName ?? '').trim().isNotEmpty) {
        final nameLower = widget.initialSupervisorName!.trim().toLowerCase();
        final byName = widget.supervisors
            .where((s) => s.adSoyad.trim().toLowerCase() == nameLower)
            .toList();
        if (byName.isNotEmpty) {
          _selectedSupervisorId = byName.first.id;
          _addingNewSupervisor = false;
        } else {
          _addingNewSupervisor = true;
          _newSupervisorCtrl.text = widget.initialSupervisorName!.trim();
        }
      } else {
        _addingNewSupervisor = false;
      }
    }
    _photoPaths = List<String>.from(widget.initialPhotoPaths);

    if (widget.scanExtraction != null) {
      _applyScanMetadata(widget.scanExtraction!);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _notifyReviewCount();
      });
    }
  }

  void _applyScanMetadata(TaskCardExtractionResult scan) {
    void markField(String key, ExtractedField<dynamic> field) {
      if (field.shouldAutoFill && field.value != null) {
        _scannedFields.add(key);
        _fieldConfidence[key] = field.band;
      }
    }

    markField('ata', scan.ataCode);
    markField('desc', scan.description);
    markField('date', scan.date);
    markField('acModel', scan.acModel);
    markField('acReg', scan.acReg);
    markField('location', scan.location);
    markField('refNo', scan.refNo);
    markField('duration', scan.durationHours);
    markField('supervisor', scan.approverStamp);
  }

  void applyScanResult(
    TaskCardExtractionResult scan, {
    String? scannedPhotoPath,
  }) {
    setState(() {
      if (scan.ataCode.shouldAutoFill && scan.ataCode.value != null) {
        _ataCtrl.text = scan.ataCode.value!;
        _scannedFields.add('ata');
        _fieldConfidence['ata'] = scan.ataCode.band;
      }
      if (scan.description.shouldAutoFill && scan.description.value != null) {
        _descCtrl.text = scan.description.value!;
        _scannedFields.add('desc');
        _fieldConfidence['desc'] = scan.description.band;
      }
      if (scan.date.shouldAutoFill && scan.date.value != null) {
        _selectedDate = scan.date.value!;
        _scannedFields.add('date');
        _fieldConfidence['date'] = scan.date.band;
      }
      if (scan.acModel.shouldAutoFill && scan.acModel.value != null) {
        _acModelCtrl.text = scan.acModel.value!;
        _scannedFields.add('acModel');
        _fieldConfidence['acModel'] = scan.acModel.band;
      }
      if (scan.acReg.shouldAutoFill && scan.acReg.value != null) {
        _acRegCtrl.text = scan.acReg.value!;
        _scannedFields.add('acReg');
        _fieldConfidence['acReg'] = scan.acReg.band;
      }
      if (scan.location.shouldAutoFill && scan.location.value != null) {
        _locationCtrl.text = scan.location.value!;
        _scannedFields.add('location');
        _fieldConfidence['location'] = scan.location.band;
      }
      if (scan.refNo.shouldAutoFill && scan.refNo.value != null) {
        _refCtrl.text = scan.refNo.value!;
        _scannedFields.add('refNo');
        _fieldConfidence['refNo'] = scan.refNo.band;
      }
      if (scan.durationHours.shouldAutoFill &&
          scan.durationHours.value != null) {
        _durationCtrl.text = scan.durationHours.value!.toStringAsFixed(1);
        _scannedFields.add('duration');
        _fieldConfidence['duration'] = scan.durationHours.band;
      }
      if (scan.approverStamp.shouldAutoFill &&
          scan.approverStamp.value != null) {
        _addingNewSupervisor = true;
        _newSupervisorCtrl.text = scan.approverStamp.value!;
        _scannedFields.add('supervisor');
        _fieldConfidence['supervisor'] = scan.approverStamp.band;
      }
      if (scannedPhotoPath != null &&
          !_photoPaths.contains(scannedPhotoPath) &&
          _photoPaths.length < maxPhotos) {
        _photoPaths.insert(0, scannedPhotoPath);
      }
    });
    _notifyReviewCount();
  }

  void _confirmScannedField(String key) {
    setState(() {
      _reviewedFields.add(key);
      if (!_isFieldValueEmpty(key)) {
        _fieldConfidence[key] = ScanConfidenceBand.high;
      }
    });
    _notifyReviewCount();
  }

  void _clearScannedFlag(String key) {
    final changed = _scannedFields.contains(key) ||
        _fieldConfidence[key] == ScanConfidenceBand.medium ||
        !_reviewedFields.contains(key);
    if (changed) {
      setState(() {
        _reviewedFields.add(key);
        if (_fieldConfidence.containsKey(key)) {
          _fieldConfidence[key] = _isFieldValueEmpty(key)
              ? ScanConfidenceBand.low
              : ScanConfidenceBand.high;
        }
      });
      _notifyReviewCount();
    }
  }

  Future<void> _openFieldInspector(String key) async {
    if (widget.readOnly) return;
    final updated = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ScanRegionInspectorSheet(
        fieldLabel: _fieldTitle(key),
        currentValue: _currentFieldDisplayValue(key),
        fieldResult: _scanFieldResultFor(key),
        imagePath: widget.scannedOriginalPath ?? widget.scannedPreviewPhotoPath,
        ocrResult: widget.scanOcrResult,
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      switch (key) {
        case 'ata':
          _ataCtrl.text = updated.replaceAll(RegExp(r'[^0-9]'), '').padLeft(2, '0');
          if (updated.trim().isEmpty) _ataCtrl.clear();
        case 'desc':
          _descCtrl.text = updated;
        case 'date':
          final parsed = DateTime.tryParse(updated);
          if (parsed != null) {
            _selectedDate = parsed;
          } else {
            final slash = RegExp(r'^(\d{1,2})[./\-](\d{1,2})[./\-](\d{2,4})$')
                .firstMatch(updated.trim());
            if (slash != null) {
              var y = int.parse(slash.group(3)!);
              if (y < 100) y += 2000;
              _selectedDate = DateTime(
                y,
                int.parse(slash.group(2)!),
                int.parse(slash.group(1)!),
              );
            }
          }
        case 'acModel':
          _acModelCtrl.text = updated.toUpperCase();
        case 'acReg':
          _acRegCtrl.text = updated.toUpperCase();
        case 'location':
          _locationCtrl.text = updated.toUpperCase();
        case 'refNo':
          _refCtrl.text = updated;
        case 'duration':
          _durationCtrl.text = updated.replaceAll(',', '.');
        case 'supervisor':
          final match = widget.supervisors
              .where((s) => s.adSoyad.toLowerCase() == updated.toLowerCase())
              .firstOrNull;
          if (match != null) {
            _addingNewSupervisor = false;
            _selectedSupervisorId = match.id;
          } else {
            _addingNewSupervisor = true;
            _newSupervisorCtrl.text = updated;
          }
      }
      _reviewedFields.add(key);
      _scannedFields.add(key);
      _fieldConfidence[key] = _isFieldValueEmpty(key)
          ? ScanConfidenceBand.low
          : ScanConfidenceBand.high;
    });
    _notifyReviewCount();
  }

  bool get isValid {
    if (_ataCtrl.text.trim().isEmpty) return false;
    if (_descCtrl.text.trim().isEmpty) return false;
    if (!widget.isExperienceMode) {
      if (_locationCtrl.text.trim().isEmpty) return false;
      if (_acModelCtrl.text.trim().isEmpty) return false;
      if (_acRegCtrl.text.trim().isEmpty) return false;
      if (_addingNewSupervisor) {
        if (_newSupervisorCtrl.text.trim().isEmpty) return false;
      } else {
        if (_selectedSupervisorId == null || _selectedSupervisorId!.isEmpty) {
          return false;
        }
      }
    }
    return true;
  }

  FreeTaskFormSubmission? validateAndGetSubmission() {
    setState(() => _showValidationErrors = true);
    if (!isValid) return null;

    double? duration;
    if (widget.isExperienceMode && _durationCtrl.text.trim().isNotEmpty) {
      duration = double.tryParse(_durationCtrl.text.trim().replaceAll(',', '.'));
    }

    final isNewSup = _addingNewSupervisor || widget.supervisors.isEmpty;
    final supValue = isNewSup
        ? _newSupervisorCtrl.text.trim()
        : (_selectedSupervisorId ?? '');

    return FreeTaskFormSubmission(
      ataCode: _ataCtrl.text.trim().padLeft(2, '0'),
      description: _descCtrl.text.trim(),
      tarih: _selectedDate,
      acModel: _acModelCtrl.text.trim(),
      acReg: _acRegCtrl.text.trim().toUpperCase(),
      location: _locationCtrl.text.trim().toUpperCase(),
      refNo: _refCtrl.text.trim(),
      durationHours: duration,
      supervisorValue: supValue,
      isNewSupervisorName: isNewSup,
      notes: _notesCtrl.text.trim(),
      photoPaths: List<String>.from(_photoPaths),
    );
  }

  Future<void> _showAtaSelectorSheet() async {
    if (widget.readOnly) return;
    final selected = await showModalBottomSheet<AtaChapterModel>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return DialogControllersScope(
          builder: (ctx, ctrls) {
            final searchCtrl = ctrls[0];
            return StatefulBuilder(
              builder: (ctx, setSheetState) {
                final q = searchCtrl.text.trim().toLowerCase();
                final filtered = widget.ataChapters.where((c) {
                  if (q.isEmpty) return true;
                  return c.code.toLowerCase().contains(q) ||
                      c.name.toLowerCase().contains(q);
                }).toList();
                return DraggableScrollableSheet(
                  expand: false,
                  initialChildSize: 0.75,
                  maxChildSize: 0.92,
                  minChildSize: 0.5,
                  builder: (_, scrollCtrl) => Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'ATA Chapter Seçin',
                          style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: searchCtrl,
                          onChanged: (_) => setSheetState(() {}),
                          decoration: const InputDecoration(
                            hintText:
                                'ATA kodu veya chapter adı ara (örn. 32, Landing)',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: ListView.builder(
                            controller: scrollCtrl,
                            itemCount: filtered.length,
                            itemBuilder: (_, idx) {
                              final item = filtered[idx];
                              return ListTile(
                                key: Key('ata_option_${item.code}'),
                                leading: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryBlue.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.code,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryBlue,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onTap: () => Navigator.of(ctx).pop(item),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );

    if (selected != null && mounted) {
      setState(() {
        _ataCtrl.text = selected.code;
        _clearScannedFlag('ata');
      });
    }
  }

  Future<void> _pickDate() async {
    if (widget.readOnly) return;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(now) ? now : _selectedDate,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = picked;
      _clearScannedFlag('date');
    });
  }

  void _stepDuration(double delta) {
    if (widget.readOnly) return;
    final current =
        double.tryParse(_durationCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
    final next = (current + delta).clamp(0.5, 99.5);
    setState(() {
      _durationCtrl.text = next.toStringAsFixed(1);
      _clearScannedFlag('duration');
    });
  }

  Future<void> _addPhoto() async {
    if (widget.readOnly || _photoPaths.length >= maxPhotos) return;
    final source = await showModalBottomSheet<String>(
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
    if (source == null) return;
    final saved = await widget.onPickPhoto(source == 'camera');
    if (saved != null && mounted) {
      setState(() => _photoPaths.add(saved));
    }
  }

  @override
  void dispose() {
    _ataCtrl.dispose();
    _descCtrl.dispose();
    _acModelCtrl.dispose();
    _acRegCtrl.dispose();
    _locationCtrl.dispose();
    _refCtrl.dispose();
    _durationCtrl.dispose();
    _notesCtrl.dispose();
    _newSupervisorCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedAtaName = widget.ataChapters
        .where((c) => c.code == _ataCtrl.text.trim().padLeft(2, '0'))
        .map((c) => c.name)
        .firstOrNull;

    final previewPath = widget.scannedPreviewPhotoPath ??
        (_scannedFields.isNotEmpty && _photoPaths.isNotEmpty
            ? _photoPaths.first
            : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Scanned card thumbnail preview at top (Section 6.2)
        if (previewPath != null) ...[
          _buildScannedPreviewHeader(theme, previewPath),
          const SizedBox(height: 12),
        ],

        // Faz 5: "Kontrol et" işaretli alanlar üstte toplanır.
        if (widget.scanExtraction != null &&
            _pendingReviewKeys.isNotEmpty &&
            !widget.readOnly) ...[
          _buildReviewQueueCard(theme),
          const SizedBox(height: 16),
        ],

        // 1. ATA Chapter (Required)
        _buildFieldLabel(
          label: 'ATA Chapter *',
          fieldKey: 'ata',
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('free_form_ata_input'),
                controller: _ataCtrl,
                readOnly: widget.readOnly,
                onChanged: (_) {
                  _clearScannedFlag('ata');
                  setState(() {});
                },
                decoration: _buildInputDecoration(
                  fieldKey: 'ata',
                  hintText: 'Örn: 32',
                  errorText: _showValidationErrors &&
                          _ataCtrl.text.trim().isEmpty
                      ? 'Zorunlu alan'
                      : null,
                  suffixText: selectedAtaName,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (!widget.readOnly)
              OutlinedButton.icon(
                key: const Key('free_form_ata_picker_btn'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(110, 52),
                ),
                onPressed: _showAtaSelectorSheet,
                icon: const Icon(Icons.list_rounded, size: 18),
                label: const Text('Seç'),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // 2. Task Description (Required)
        _buildFieldLabel(
          label: 'Task Description (Yapılan İşin Açıklaması) *',
          fieldKey: 'desc',
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('free_form_description_input'),
          controller: _descCtrl,
          readOnly: widget.readOnly,
          maxLines: 3,
          onChanged: (_) => _clearScannedFlag('desc'),
          decoration: _buildInputDecoration(
            fieldKey: 'desc',
            hintText: 'Örn: Main Wheel Assembly R/I per AMM 32-41-11',
            errorText: _showValidationErrors && _descCtrl.text.trim().isEmpty
                ? 'Zorunlu alan'
                : null,
          ),
        ),
        const SizedBox(height: 16),

        // 3. Date (Required)
        _buildFieldLabel(
          label: 'Tarih (DD/MM/YY) *',
          fieldKey: 'date',
        ),
        const SizedBox(height: 6),
        InkWell(
          key: const Key('free_form_date_picker_btn'),
          borderRadius: BorderRadius.circular(12),
          onTap: widget.readOnly ? null : _pickDate,
          child: InputDecorator(
            decoration: _buildInputDecoration(
              fieldKey: 'date',
              prefixIcon: const Icon(Icons.calendar_today_rounded),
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
                if (!widget.readOnly)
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
        const SizedBox(height: 20),

        // Recommended Section Header in Experience mode
        if (widget.isExperienceMode) ...[
          Row(
            children: [
              const Icon(
                Icons.recommend_outlined,
                size: 18,
                color: AppTheme.primaryBlue,
              ),
              const SizedBox(width: 6),
              Text(
                'Önerilen Alanlar (Çıktı İçin Önemli)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],

        // 4. Aircraft Model (Uçak Modeli)
        _buildFieldLabel(
          label: widget.isExperienceMode
              ? 'Uçak Modeli (A/C Type)'
              : 'Uçak Tipi (A/C Type) *',
          fieldKey: 'acModel',
        ),
        const SizedBox(height: 6),
        if (!widget.readOnly && widget.acTypeLookups.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.acTypeLookups.take(5).map((ac) {
              final selected = _acModelCtrl.text.trim().toUpperCase() ==
                  ac.deger.toUpperCase();
              return ChoiceChip(
                label: Text(ac.deger),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _acModelCtrl.text = ac.deger;
                    _clearScannedFlag('acModel');
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          key: const Key('free_form_ac_model_input'),
          controller: _acModelCtrl,
          readOnly: widget.readOnly,
          onChanged: (_) => _clearScannedFlag('acModel'),
          decoration: _buildInputDecoration(
            fieldKey: 'acModel',
            hintText: 'Örn: A320-232 veya B737-800',
            errorText: !widget.isExperienceMode &&
                    _showValidationErrors &&
                    _acModelCtrl.text.trim().isEmpty
                ? 'Zorunlu alan'
                : null,
          ),
        ),
        const SizedBox(height: 16),

        // 5. Aircraft Registration (Uçak Tescili)
        _buildFieldLabel(
          label: widget.isExperienceMode
              ? 'Uçak Tescili (A/C Reg.)'
              : 'Uçak Tescili (A/C Reg.) *',
          fieldKey: 'acReg',
        ),
        const SizedBox(height: 6),
        if (!widget.readOnly && widget.registrationLookups.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.registrationLookups.take(5).map((reg) {
              final selected = _acRegCtrl.text.trim().toUpperCase() ==
                  reg.deger.toUpperCase();
              return ChoiceChip(
                label: Text(reg.deger),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _acRegCtrl.text = reg.deger;
                    _clearScannedFlag('acReg');
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          key: const Key('free_form_ac_reg_input'),
          controller: _acRegCtrl,
          readOnly: widget.readOnly,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => _clearScannedFlag('acReg'),
          decoration: _buildInputDecoration(
            fieldKey: 'acReg',
            hintText: 'Örn: TC-JNA',
            errorText: !widget.isExperienceMode &&
                    _showValidationErrors &&
                    _acRegCtrl.text.trim().isEmpty
                ? 'Zorunlu alan'
                : null,
          ),
        ),
        const SizedBox(height: 16),

        // 6. Supervisor (Onaylayıcı)
        _buildFieldLabel(
          label: widget.isExperienceMode
              ? 'Onaylayıcı (Supervisor)'
              : 'Onaylayıcı (Supervisor) *',
          fieldKey: 'supervisor',
        ),
        const SizedBox(height: 6),
        if (widget.supervisors.isNotEmpty && !_addingNewSupervisor) ...[
          DropdownButtonFormField<String>(
            key: const Key('free_form_supervisor_dropdown'),
            initialValue: widget.supervisors
                    .any((s) => s.id == _selectedSupervisorId)
                ? _selectedSupervisorId
                : null,
            isExpanded: true,
            decoration: _buildInputDecoration(
              fieldKey: 'supervisor',
              hintText: 'Kayıtlı onaylayıcı seçin',
            ),
            items: [
              if (widget.isExperienceMode)
                const DropdownMenuItem<String>(
                  value: '',
                  child: Text('— Seçilmedi —'),
                ),
              ...widget.supervisors.map(
                (s) => DropdownMenuItem<String>(
                  value: s.id,
                  child: Text(s.adSoyad),
                ),
              ),
            ],
            onChanged: widget.readOnly
                ? null
                : (val) {
                    setState(() => _selectedSupervisorId = val);
                    _clearScannedFlag('supervisor');
                  },
          ),
          if (!widget.readOnly)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('free_form_add_new_supervisor_btn'),
                onPressed: () {
                  setState(() => _addingNewSupervisor = true);
                },
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('+ Yeni onaylayıcı ekle'),
              ),
            ),
        ] else ...[
          TextField(
            key: const Key('free_form_new_supervisor_input'),
            controller: _newSupervisorCtrl,
            readOnly: widget.readOnly,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => _clearScannedFlag('supervisor'),
            decoration: _buildInputDecoration(
              fieldKey: 'supervisor',
              hintText: 'Örn: Ahmet Yılmaz',
              errorText: !widget.isExperienceMode &&
                      _showValidationErrors &&
                      _newSupervisorCtrl.text.trim().isEmpty
                  ? 'Zorunlu alan'
                  : null,
            ),
          ),
          if (widget.supervisors.isNotEmpty && !widget.readOnly)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  setState(() => _addingNewSupervisor = false);
                },
                child: const Text('Kayıtlı listeden seç'),
              ),
            ),
        ],
        const SizedBox(height: 16),

        // 7. Location
        _buildFieldLabel(
          label: widget.isExperienceMode ? 'Location' : 'Location *',
          fieldKey: 'location',
        ),
        const SizedBox(height: 6),
        if (!widget.readOnly && widget.locationLookups.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.locationLookups.take(5).map((loc) {
              final selected = _locationCtrl.text.trim().toUpperCase() ==
                  loc.deger.toUpperCase();
              return ChoiceChip(
                label: Text(loc.deger),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _locationCtrl.text = loc.deger;
                    _clearScannedFlag('location');
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          key: const Key('free_form_location_input'),
          controller: _locationCtrl,
          readOnly: widget.readOnly,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => _clearScannedFlag('location'),
          decoration: _buildInputDecoration(
            fieldKey: 'location',
            hintText: 'Örn: IST, SAW, ESB',
            errorText: !widget.isExperienceMode &&
                    _showValidationErrors &&
                    _locationCtrl.text.trim().isEmpty
                ? 'Zorunlu alan'
                : null,
          ),
        ),
        const SizedBox(height: 16),

        // 8. Maintenance Record Reference
        _buildFieldLabel(
          label: 'Bakım Kayıt Referansı (Maint. Record Ref.)',
          fieldKey: 'refNo',
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('free_form_ref_input'),
          controller: _refCtrl,
          readOnly: widget.readOnly,
          onChanged: (_) => _clearScannedFlag('refNo'),
          decoration: _buildInputDecoration(
            fieldKey: 'refNo',
            hintText: 'Örn: WO-2026-1042 veya TLB-8812',
          ),
        ),
        const SizedBox(height: 16),

        // 9. Duration & Notes (Experience mode only — Section 7.1)
        if (widget.isExperienceMode) ...[
          _buildFieldLabel(
            label: 'Süre (Adam/Saat · 0.5 adım)',
            fieldKey: 'duration',
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('free_form_duration_input'),
                  controller: _durationCtrl,
                  readOnly: widget.readOnly,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => _clearScannedFlag('duration'),
                  decoration: _buildInputDecoration(
                    fieldKey: 'duration',
                    hintText: 'Örn: 1.5',
                    suffixText: 'saat',
                  ),
                ),
              ),
              if (!widget.readOnly) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  key: const Key('duration_minus_btn'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(52, 48),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => _stepDuration(-0.5),
                  child: const Text('-0.5'),
                ),
                const SizedBox(width: 6),
                OutlinedButton(
                  key: const Key('duration_plus_btn'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(52, 48),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => _stepDuration(0.5),
                  child: const Text('+0.5'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          _buildFieldLabel(
            label: 'Not (İsteğe Bağlı)',
            fieldKey: 'notes',
          ),
          const SizedBox(height: 6),
          TextField(
            key: const Key('free_form_notes_input'),
            controller: _notesCtrl,
            readOnly: widget.readOnly,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Ek notlar...',
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 10. Photos (Max 3 for Logbook Extra Task, Max 5 for Experience Item)
        _buildFieldLabel(
          label: 'Görseller (${_photoPaths.length}/$maxPhotos)',
          fieldKey: 'photos',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (int i = 0; i < _photoPaths.length; i++)
              _buildPhotoThumb(_photoPaths[i], i),
            if (!widget.readOnly && _photoPaths.length < maxPhotos)
              InkWell(
                key: const Key('free_form_add_photo_btn'),
                onTap: _addPhoto,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                    color: AppTheme.primaryBlue.withValues(alpha: 0.06),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        color: AppTheme.primaryBlue,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Ekle',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildScannedPreviewHeader(ThemeData theme, String path) {
    final file = File(path);
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FullScreenPhotoViewer(filePath: path),
          ),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.primaryBlue.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppTheme.primaryBlue.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 56,
                height: 56,
                child: file.existsSync()
                    ? Image.file(
                        file,
                        fit: BoxFit.cover,
                        cacheWidth: 240,
                        errorBuilder: (_, _, _) => Container(
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.document_scanner_rounded),
                        ),
                      )
                    : Container(
                        color: Colors.grey.shade300,
                        child: const Icon(Icons.document_scanner_rounded),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _scannedFields.isEmpty
                        ? 'Taranan Task Card (Metin Ayıklanamadı)'
                        : 'Taranan Task Card (${_scannedFields.length} alan doldu)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _scannedFields.isEmpty
                        ? 'Tam ekran görmek için dokun · Alanları elle tamamla'
                        : (_pendingReviewKeys.isNotEmpty
                            ? 'Tam ekran görmek için dokun · Düşük güvenli alanları gözden geçirebilirsiniz'
                            : 'Tam ekran görmek için dokun · Alanlar otomatik dolduruldu'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            if (widget.onInspectOcr != null)
              IconButton(
                tooltip: 'OCR ham metni / teşhis',
                icon: const Icon(
                  Icons.text_snippet_outlined,
                  color: AppTheme.primaryBlue,
                ),
                onPressed: widget.onInspectOcr,
              ),
            const Icon(Icons.zoom_in_rounded, color: AppTheme.primaryBlue),
          ],
        ),
      ),
    );
  }

  bool get _hasVisualHighlightRegions =>
      widget.scanOcrResult != null && widget.scanOcrResult!.lines.isNotEmpty;

  Widget _buildReviewQueueCard(ThemeData theme) {
    final keys = _pendingReviewKeys;
    return Container(
      key: const Key('scan_review_queue_card'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade700, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Colors.amber.shade900,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Düşük Güvenli Alanlar (${keys.length})',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: Colors.amber.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Bilgilendirme: Bu alanlarda düşük güven veya format uyumsuzluğu tespit edildi; doğrudan kaydedebilir veya düzeltebilirsiniz.',
            style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
          ),
          const SizedBox(height: 8),
          for (final key in keys) ...[
            Builder(
              builder: (_) {
                final fRes = _scanFieldResultFor(key);
                final val = _currentFieldDisplayValue(key);
                final note =
                    fRes?.repairNote ?? 'Düşük güven skoru — kontrol önerilir';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_fieldTitle(key)}: $val',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                            Text(
                              note,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_hasVisualHighlightRegions)
                        TextButton(
                          key: Key('review_inspect_$key'),
                          onPressed: () => _openFieldInspector(key),
                          child: const Text('Belgede Gör'),
                        ),
                      IconButton(
                        key: Key('review_confirm_$key'),
                        tooltip: 'Değeri Onayla',
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          color: AppTheme.activeGreen,
                        ),
                        onPressed: () => _confirmScannedField(key),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFieldLabel({
    required String label,
    required String fieldKey,
  }) {
    final isScanMode = widget.scanExtraction != null &&
        _reviewFieldOrder.contains(fieldKey);
    final band = _fieldConfidence[fieldKey];
    final isEmpty = _isFieldValueEmpty(fieldKey);
    final isMedium =
        band == ScanConfidenceBand.medium && !_reviewedFields.contains(fieldKey) && !isEmpty;
    final isFilled = !isEmpty && !isMedium;

    final canInspect = isScanMode && !widget.readOnly && _hasVisualHighlightRegions;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
            ),
          ),
        ),
        if (canInspect)
          IconButton(
            key: Key('inspect_field_$fieldKey'),
            tooltip: 'Belgede kaynağı gör / düzelt',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 28),
            icon: const Icon(
              Icons.manage_search_rounded,
              size: 18,
              color: AppTheme.primaryBlue,
            ),
            onPressed: () => _openFieldInspector(fieldKey),
          ),
        if (isScanMode) ...[
          const SizedBox(width: 4),
          if (isMedium)
            InkWell(
              onTap: _hasVisualHighlightRegions
                  ? () => _openFieldInspector(fieldKey)
                  : () => _confirmScannedField(fieldKey),
              borderRadius: BorderRadius.circular(5),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Colors.amber.shade700),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 13,
                      color: Colors.amber.shade900,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Düşük güven',
                      style: TextStyle(
                        color: Colors.amber.shade900,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (isFilled)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.activeGreen.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: AppTheme.activeGreen.withValues(alpha: 0.55),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 13,
                    color: AppTheme.activeGreen,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Dolduruldu',
                    style: TextStyle(
                      color: AppTheme.activeGreen,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.radio_button_unchecked_rounded,
                    size: 13,
                    color: Colors.grey.shade700,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Boş',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  InputDecoration _buildInputDecoration({
    required String fieldKey,
    String? hintText,
    String? errorText,
    String? suffixText,
    Widget? prefixIcon,
  }) {
    final isMedium = _fieldConfidence[fieldKey] == ScanConfidenceBand.medium &&
        !_reviewedFields.contains(fieldKey) &&
        !_isFieldValueEmpty(fieldKey);
    if (isMedium) {
      final amberBorder = OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.amber.shade700, width: 2),
      );
      return InputDecoration(
        hintText: hintText,
        errorText: errorText,
        suffixText: suffixText,
        prefixIcon: prefixIcon,
        enabledBorder: amberBorder,
        focusedBorder: amberBorder,
      );
    }
    return InputDecoration(
      hintText: hintText,
      errorText: errorText,
      suffixText: suffixText,
      prefixIcon: prefixIcon,
    );
  }

  Widget _buildPhotoThumb(String path, int index) {
    final file = File(path);
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FullScreenPhotoViewer(
              filePath: path,
              onDelete: widget.readOnly
                  ? null
                  : () {
                      setState(() => _photoPaths.removeAt(index));
                    },
            ),
          ),
        );
      },
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 86,
              height: 86,
              child: file.existsSync()
                  ? Image.file(
                      file,
                      fit: BoxFit.cover,
                      cacheWidth: 240,
                      errorBuilder: (_, _, _) => Container(
                        color: Colors.grey.shade300,
                        child: const Icon(Icons.image_outlined),
                      ),
                    )
                  : Container(
                      color: Colors.grey.shade300,
                      child: const Icon(Icons.image_outlined),
                    ),
            ),
          ),
          if (!widget.readOnly)
            Positioned(
              right: 4,
              top: 4,
              child: GestureDetector(
                onTap: () {
                  setState(() => _photoPaths.removeAt(index));
                },
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/share_helper.dart';
import '../../../data/services/firebase_ai_scan_service.dart';
import '../../../domain/models/logbook_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import 'career_scorecard_screen.dart';
import 'excel_import_review_screen.dart';

class SettingsScreen extends StatefulWidget {
  final AppViewModel viewModel;
  final bool initiallyExpandUserInfo;
  final Future<bool> Function()? connectivityCheckOverride;

  const SettingsScreen({
    super.key,
    required this.viewModel,
    this.initiallyExpandUserInfo = false,
    this.connectivityCheckOverride,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _licenceNoCtrl;
  late TextEditingController _licenceCatCtrl;
  DateTime? _dob;

  late TextEditingController _orgCtrl;
  late TextEditingController _approvalNoCtrl;
  late TextEditingController _orgLocCtrl;
  DateTime? _startDate;
  DateTime? _endDate;

  bool _includePhotosInBackup = true;
  bool _isWorking = false;

  @override
  void initState() {
    super.initState();
    final p = widget.viewModel.profile;
    _nameCtrl = TextEditingController(text: p.adSoyad);
    _licenceNoCtrl = TextEditingController(text: p.lisansNo);
    _licenceCatCtrl = TextEditingController(text: p.lisansKategorisi);
    _dob = p.dogumTarihi;

    final t = widget.viewModel.trainingInfo;
    _orgCtrl = TextEditingController(text: t.kurulus);
    _approvalNoCtrl = TextEditingController(text: t.onayNo);
    _orgLocCtrl = TextEditingController(text: t.location);
    _startDate = t.baslangicTarihi;
    _endDate = t.bitisTarihi;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _licenceNoCtrl.dispose();
    _licenceCatCtrl.dispose();
    _orgCtrl.dispose();
    _approvalNoCtrl.dispose();
    _orgLocCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveTraineeAndTrainingInfo() async {
    await widget.viewModel.updateProfile(
      ProfileModel(
        adSoyad: _nameCtrl.text.trim(),
        dogumTarihi: _dob,
        lisansNo: _licenceNoCtrl.text.trim(),
        lisansKategorisi: _licenceCatCtrl.text.trim().isEmpty
            ? (widget.viewModel.licenseCategory == 'B2' ? 'B2' : 'B1.1')
            : _licenceCatCtrl.text.trim(),
      ),
    );
    await widget.viewModel.updateTrainingInfo(
      TrainingInfoModel(
        logbookId: widget.viewModel.activeLogbook?.id ?? 'logbook_b1',
        kurulus: _orgCtrl.text.trim(),
        onayNo: _approvalNoCtrl.text.trim(),
        location: _orgLocCtrl.text.trim().toUpperCase(),
        baslangicTarihi: _startDate,
        bitisTarihi: _endDate,
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kullanıcı ve şirket bilgileri kaydedildi.'),
        ),
      );
    }
  }

  Future<void> _handleToggleLogbookToExperience(bool newVal) async {
    final vm = widget.viewModel;
    final s = vm.strings;

    if (!newVal) {
      await vm.setLogbookToExperience(false);
      return;
    }

    final unsyncedCount = await vm.getUnsyncedLogbookRecordsCount();
    if (unsyncedCount == 0 || !mounted) {
      await vm.setLogbookToExperience(true, syncExisting: false);
      return;
    }

    final syncExisting = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.logbookToExpTitle),
        content: Text(s.syncExistingPrompt(unsyncedCount)),
        actions: [
          TextButton(
            key: const Key('sync_only_future_btn'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.onlyFutureRecords),
          ),
          ElevatedButton(
            key: const Key('sync_existing_yes_btn'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(110, 44)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.yesAddExisting),
          ),
        ],
      ),
    );

    if (syncExisting == null) return;
    final added = await vm.setLogbookToExperience(
      true,
      syncExisting: syncExisting,
    );
    if (syncExisting && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$added Logbook kaydı Experience\'a eklendi.'),
        ),
      );
    }
  }

  Future<void> _handleExcelBulkImport() async {
    if (_isWorking) return;
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls'],
    );
    if (files.isEmpty || !mounted) return;

    setState(() => _isWorking = true);
    try {
      final picked = files.first;
      final bytes = await picked.readAsBytes();
      final summary = await widget.viewModel
          .importExcelToExperienceAndMatchLogbook(bytes);
      if (!mounted) return;
      if (summary.rows.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Seçilen Excel dosyasında aktarılacak iş satırı bulunamadı.',
            ),
          ),
        );
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ExcelImportReviewScreen(
            viewModel: widget.viewModel,
            summary: summary,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Excel dosyası içe aktarılamadı. Lütfen dosya biçimini kontrol edin.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _pickDate({
    required DateTime? current,
    required ValueChanged<DateTime?> onSelected,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 1, now.month, now.day),
      firstDate: DateTime(1950, 1, 1),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => onSelected(picked));
    }
  }

  Future<void> _showRenameSupervisorDialog(SupervisorModel sup) async {
    final savedName = await showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        initialTexts: [sup.adSoyad],
        builder: (ctx, ctrls) => AlertDialog(
          title: const Text('Onaylayıcıyı Düzenle'),
          content: TextField(
            controller: ctrls[0],
            decoration: const InputDecoration(labelText: 'Ad Soyad'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 44)),
              onPressed: () => Navigator.of(ctx).pop(ctrls[0].text.trim()),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    if (savedName != null && savedName.isNotEmpty) {
      final ok = await widget.viewModel.renameSupervisor(sup.id, savedName);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Geçersiz onaylayıcı adı (başlık/gürültü reddedildi).'),
          ),
        );
      }
    }
  }

  Future<void> _showEditLookupDialog(LookupModel item) async {
    if (item.id == null) return;
    final savedValue = await showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        initialTexts: [item.deger],
        builder: (ctx, ctrls) => AlertDialog(
          title: const Text('Hızlı Seçimi Düzenle'),
          content: TextField(
            key: Key('settings_edit_lookup_input_${item.id}'),
            controller: ctrls[0],
            autofocus: true,
            textCapitalization: item.tur == LookupType.acType
                ? TextCapitalization.none
                : TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Değer'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 44)),
              onPressed: () => Navigator.of(ctx).pop(ctrls[0].text.trim()),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    if (savedValue != null && savedValue.isNotEmpty) {
      final ok = await widget.viewModel.updateLookupValue(item.id!, savedValue);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Geçersiz veya kara listedeki değer. Location için en fazla 4 karakterli meydan kodu girin.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _showMergeSupervisorDialog(SupervisorModel source) async {
    final others = widget.viewModel.supervisors
        .where((s) => s.id != source.id)
        .toList();
    if (others.isEmpty) return;

    String selectedTargetId = others.first.id;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Onaylayıcıları Birleştir'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '“${source.adSoyad}” adına kayıtlı tüm işler aşağıda seçeceğin onaylayıcıya aktarılacak:',
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedTargetId,
                isExpanded: true,
                items: others
                    .map(
                      (o) => DropdownMenuItem(
                        value: o.id,
                        child: Text(o.adSoyad),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setDialogState(() => selectedTargetId = v);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 44)),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Birleştir'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await widget.viewModel.mergeSupervisors(
        sourceId: source.id,
        targetId: selectedTargetId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Onaylayıcı kayıtları birleştirildi.')),
        );
      }
    }
  }

  Future<void> _handleCreateBackup() async {
    if (_isWorking) return;
    setState(() => _isWorking = true);
    try {
      final zipFile = await widget.viewModel.createBackup(
        includePhotos: _includePhotosInBackup,
      );
      try {
        if (mounted) {
          await shareSafely(
            context: context,
            files: [XFile(zipFile.path)],
            title: 'STAMP Yedek Dosyası',
          );
        }
      } catch (_) {}
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Yedek oluşturuldu: ${p.basename(zipFile.path)}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _handleRestoreBackup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yedekten Geri Yükle'),
        content: const Text(
          'Dikkat: Seçeceğiniz yedek dosyası mevcut tüm kayıtların ve ayarların üzerine yazılacaktır. Devam etmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(120, 44),
              backgroundColor: AppTheme.errorRed,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Üzerine Yaz ve Yükle'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (files.isEmpty || !mounted) return;

    setState(() => _isWorking = true);
    try {
      final picked = files.first;
      final bytes = await picked.readAsBytes();

      await widget.viewModel.restoreBackup(bytes);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Yedek başarıyla geri yüklendi!'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Yedek geri yüklenemedi. Geçerli bir STAMP .zip yedeği seçin.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final vm = widget.viewModel;
        final s = vm.strings;
        final lastBackup = vm.lastBackupDate;

        return Scaffold(
          appBar: AppBar(
            title: Text(s.settingsTitle),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: LogbookBadge(
                  catalogCode: vm.licenseCategory,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. Kullanıcı Bilgileri (En üstte — Rapor 4 Böl. 4.1)
              // Sırasıyla: Dil, Lisans Kategorisi, Trainee (Trainer) Bilgileri, Şirket Bilgileri
              Card(
                key: const Key('settings_user_info_card'),
                child: ExpansionTile(
                  key: const Key('settings_user_info_accordion'),
                  initiallyExpanded: widget.initiallyExpandUserInfo,
                  leading: const Icon(
                    Icons.person_outline_rounded,
                    color: AppTheme.primaryBlue,
                  ),
                  title: Text(
                    s.isTr ? 'Kullanıcı Bilgileri' : 'User Information',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    s.isTr
                        ? 'Dil, Lisans Kategorisi, Trainee ve Şirket Bilgileri'
                        : 'Language, Licence Category, Trainee & Company Info',
                    style: theme.textTheme.bodySmall,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1.1 Dil
                    Text(
                      s.languageLabel,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<AppLanguagePreference>(
                      key: const Key('settings_language_segmented'),
                      segments: [
                        ButtonSegment(
                          value: AppLanguagePreference.system,
                          label: Text(s.languageSystem),
                        ),
                        ButtonSegment(
                          value: AppLanguagePreference.tr,
                          label: Text(s.languageTurkish),
                        ),
                        ButtonSegment(
                          value: AppLanguagePreference.en,
                          label: Text(s.languageEnglish),
                        ),
                      ],
                      selected: {vm.languagePreference},
                      onSelectionChanged: (sel) {
                        vm.setLanguagePreference(sel.first);
                      },
                    ),
                    const Divider(height: 24),

                    // 1.2 Lisans Kategorisi
                    Text(
                      s.licenceCategoryLabel,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      key: const Key('settings_category_segmented'),
                      segments: const [
                        ButtonSegment(
                          value: 'B1',
                          label: Text('B1 (Mekanik)'),
                        ),
                        ButtonSegment(
                          value: 'B2',
                          label: Text('B2 (Aviyonik)'),
                        ),
                      ],
                      selected: {vm.licenseCategory},
                      onSelectionChanged: (sel) {
                        vm.switchLogbook(sel.first);
                      },
                    ),
                    const Divider(height: 24),

                    // 1.3 Trainee (Trainer) Bilgileri
                    Text(
                      'Trainee (Trainer) Bilgileri',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('settings_name_input'),
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Name / Surname (Ad Soyad)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => _pickDate(
                        current: _dob,
                        onSelected: (d) => _dob = d,
                      ),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date of Birth (Doğum Tarihi)',
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _dob != null
                                  ? DateFormatter.toUiDate(_dob!)
                                  : 'Seçilmedi',
                            ),
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _licenceNoCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Licence No',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _licenceCatCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Licence Category',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),

                    // 1.4 Şirket Bilgileri
                    Text(
                      'Şirket Bilgileri',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _orgCtrl,
                      decoration: const InputDecoration(
                        labelText:
                            'Maintenance Organization (Bakım Kuruluşu)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _approvalNoCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Approval No (Onay No)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _orgLocCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Location (Örn: IST)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _pickDate(
                              current: _startDate,
                              onSelected: (d) => _startDate = d,
                            ),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Başlangıç Tarihi',
                              ),
                              child: Text(
                                _startDate != null
                                    ? DateFormatter.toUiDate(_startDate!)
                                    : 'Seçilmedi',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: () => _pickDate(
                              current: _endDate,
                              onSelected: (d) => _endDate = d,
                            ),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Bitiş Tarihi',
                              ),
                              child: Text(
                                _endDate != null
                                    ? DateFormatter.toUiDate(_endDate!)
                                    : 'Seçilmedi',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      key: const Key('settings_save_cover_btn'),
                      onPressed: _saveTraineeAndTrainingInfo,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Bilgileri Kaydet'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Kayıtlı Hızlı Seçimler (Hemen Kullanıcı Bilgileri altında — Rapor 4 Böl. 4.1 & 4.2)
              // Kategori başına maks. 5 öğe: Location, A/C Type, Registration ve Onaylayıcılar
              Card(
                key: const Key('settings_quick_picks_card'),
                child: ExpansionTile(
                  key: const Key('settings_quick_picks_accordion'),
                  initiallyExpanded: false,
                  leading: const Icon(
                    Icons.playlist_add_check_circle_outlined,
                    color: AppTheme.primaryBlue,
                  ),
                  title: Text(
                    s.isTr ? 'Kayıtlı Hızlı Seçimler' : 'Saved Quick Picks',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    s.isTr
                        ? 'Location, A/C Type, Tescil ve Onaylayıcılar (Maks. 5 öğe)'
                        : 'Location, A/C Type, Registration & Supervisors (Max 5 items)',
                    style: theme.textTheme.bodySmall,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLookupSection(
                      'Location Kodları',
                      vm.locationLookups,
                    ),
                    const Divider(height: 24),
                    _buildLookupSection(
                      'Uçak Tipleri (A/C Type)',
                      vm.acTypeLookups,
                    ),
                    const Divider(height: 24),
                    _buildLookupSection(
                      'Tesciller (Registration)',
                      vm.registrationLookups,
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Onaylayıcılar (Supervisors)',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        Text(
                          '${vm.quickPickSupervisors.length}/5',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (vm.quickPickSupervisors.isEmpty)
                      const Text(
                        'Henüz kayıtlı onaylayıcı yok.',
                        style: TextStyle(fontSize: 12),
                      )
                    else
                      for (final sup in vm.quickPickSupervisors)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.badge_outlined, size: 20),
                          title: Text(
                            sup.adSoyad,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 20,
                                ),
                                tooltip: 'Düzenle',
                                onPressed: () =>
                                    _showRenameSupervisorDialog(sup),
                              ),
                              if (vm.supervisors.length > 1)
                                IconButton(
                                  icon: const Icon(
                                    Icons.merge_type_rounded,
                                    size: 20,
                                  ),
                                  tooltip: 'Başka onaylayıcı ile birleştir',
                                  onPressed: () =>
                                      _showMergeSupervisorDialog(sup),
                                ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: Colors.redAccent,
                                ),
                                tooltip: 'Sil',
                                onPressed: () => vm.deleteSupervisor(sup.id),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2.5 Tek Sayfalık Deneyim Karnesi (Kariyer Özeti — Rapor 5 Bölüm 3.1)
              Card(
                key: const Key('settings_career_scorecard_card'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.workspace_premium_rounded,
                            color: AppTheme.primaryBlue,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.isTr
                                  ? 'Deneyim Karnesi (Kariyer Özeti)'
                                  : 'Experience Scorecard (Career Summary)',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.isTr
                            ? 'Experience kayıtlarınızdan iş görüşmeleri ve CV ekleri için tek sayfalık PDF veya PNG deneyim özeti üretin.'
                            : 'Generate a one-page PDF or PNG career summary from your Experience records.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        key: const Key('settings_create_scorecard_btn'),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  CareerScorecardScreen(viewModel: vm),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 46),
                        ),
                        icon: const Icon(Icons.badge_outlined),
                        label: Text(
                          s.isTr
                              ? 'Deneyim Karnesi Oluştur (Kariyer Özeti)'
                              : 'Create Experience Scorecard',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3. Veri İçe Aktarma (Excel'den İçe Aktar: Experience & Logbook — Rapor 3 Böl. 1 & 3.1)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.table_view_rounded,
                            color: AppTheme.activeGreen,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.isTr
                                  ? 'Veri İçe Aktarma'
                                  : 'Data Import',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.isTr
                            ? 'Mevcut Excel (.xlsx / .xls) dosyanızdaki işleri doğrudan Experience modülüne aktarır ve Logbook katalog işleriyle akıllı eşleştirir.'
                            : 'Imports rows from your Excel (.xlsx / .xls) file directly into Experience and smart-matches them with Logbook catalog tasks.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        key: const Key('settings_excel_import_btn'),
                        onPressed: _isWorking ? null : _handleExcelBulkImport,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.activeGreen,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 46),
                        ),
                        icon: const Icon(Icons.upload_file_rounded),
                        label: Text(
                          s.isTr
                              ? 'Excel\'den İçe Aktar (Logbook & Experience)'
                              : 'Import from Excel (Logbook & Experience)',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 4. Logbook -> Experience Otomatik Senkronizasyon
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: SwitchListTile(
                    key: const Key('settings_logbook_to_exp_switch'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      s.logbookToExpTitle,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(s.logbookToExpSubtitle),
                    value: vm.logbookToExperience,
                    onChanged: _handleToggleLogbookToExperience,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 5. Yedekleme ve Geri Yükleme (.zip)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Yedekleme ve Geri Yükleme (.zip)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        lastBackup != null
                            ? 'Son yedek tarihi: ${DateFormatter.toUiDate(lastBackup)}'
                            : 'Henüz yedek alınmadı.',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Fotoğrafları yedeğe dahil et',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        value: _includePhotosInBackup,
                        onChanged: (v) =>
                            setState(() => _includePhotosInBackup = v),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        key: const Key('backup_export_btn'),
                        onPressed: _isWorking ? null : _handleCreateBackup,
                        icon: const Icon(Icons.archive_outlined),
                        label: const Text('Yedek Al (.zip)'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('backup_restore_btn'),
                        onPressed: _isWorking ? null : _handleRestoreBackup,
                        icon: const Icon(Icons.settings_backup_restore_rounded),
                        label: const Text('Yedekten Geri Yükle'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 6. Tema Görünümü
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tema Görünümü',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_outlined),
                            label: Text('Açık'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_outlined),
                            label: Text('Koyu'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto_outlined),
                            label: Text('Sistem'),
                          ),
                        ],
                        selected: {vm.themeMode},
                        onSelectionChanged: (sel) {
                          vm.setThemeMode(sel.first);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 7. Hakkında ve Yasal Bilgilendirme (Rapor 5 Bölüm 6: KVKK ve Gizlilik Politikası)
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/logo/stamp_logo.png',
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.info_outline_rounded),
                        ),
                      ),
                      title: Text(
                        s.storeAppTitle,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        'Uygulama Sürümü: ${FirebaseAiScanService.currentAppVersion}\nWeb: ${s.websiteUrl}\n${s.copyrightLine}',
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      key: const Key('settings_privacy_kvkk_tile'),
                      leading: const Icon(
                        Icons.privacy_tip_outlined,
                        color: AppTheme.primaryBlue,
                      ),
                      title: Text(
                        s.isTr
                            ? 'KVKK ve Gizlilik Politikası'
                            : 'Privacy Policy & KVKK',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        s.isTr
                            ? 'Veri güvenliği ve aydınlatma metni (stamplogbook.app)'
                            : 'Data privacy and disclosure notice (stamplogbook.app)',
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                      onTap: _openPrivacyAndKvkkPage,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _hasInternetConnection() async {
    if (widget.connectivityCheckOverride != null) {
      return widget.connectivityCheckOverride!();
    }
    try {
      final result = await InternetAddress.lookup('stamplogbook.app')
          .timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _openPrivacyAndKvkkPage() async {
    final isTr = widget.viewModel.strings.isTr;
    final online = await _hasInternetConnection();
    if (!online) {
      if (!mounted) return;
      _showOfflinePrivacyDialog(isTr: isTr);
      return;
    }

    final uri = Uri.parse('https://stamplogbook.app/gizlilik');
    var opened = false;
    try {
      opened = await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
      );
      if (!opened) {
        opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (_) {
      opened = false;
    }

    if (!opened && mounted) {
      _showOfflinePrivacyDialog(isTr: isTr);
    }
  }

  void _showOfflinePrivacyDialog({required bool isTr}) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('offline_privacy_summary_dialog'),
        title: Row(
          children: [
            const Icon(
              Icons.shield_outlined,
              color: AppTheme.activeGreen,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isTr ? 'KVKK ve Gizlilik Politikası' : 'Privacy Policy',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Text(
          isTr
              ? 'Kayıtlarınız ve fotoğraflarınız yalnızca cihazınızda saklanır; tam metin için internet bağlantısı gereklidir.'
              : 'Your records and photos are stored exclusively on your device; an internet connection is required to view the full policy.',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isTr ? 'Tamam' : 'OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildLookupSection(String title, List<LookupModel> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
            ),
            Text(
              '${items.length}/5',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const Text('Kayıt yok', style: TextStyle(fontSize: 12))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) {
              return InputChip(
                label: Text(item.deger),
                onPressed: item.id != null
                    ? () => _showEditLookupDialog(item)
                    : null,
                onDeleted: item.id != null
                    ? () => widget.viewModel.deleteLookup(item.id!)
                    : null,
              );
            }).toList(),
          ),
      ],
    );
  }
}

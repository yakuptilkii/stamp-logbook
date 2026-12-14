import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' show PlatformDispatcher;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../../core/utils/date_formatter.dart';
import '../../core/utils/followup_search_engine.dart';
import '../../core/utils/lookup_sanitizer.dart';
import '../../core/utils/turkish_search.dart';
import '../../data/repositories/logbook_repository.dart';
import '../../data/services/backup_service.dart';
import '../../data/services/catalog_loader_service.dart';
import '../../data/services/document_profile_registry.dart';
import '../../data/services/excel_export_service.dart';
import '../../data/services/excel_import_service.dart';
import '../../data/services/firebase_ai_scan_service.dart';
import '../../data/services/followup_notification_service.dart';
import '../../data/services/ocr_service.dart';
import '../../data/services/pdf_export_service.dart';
import '../../data/services/photo_service.dart';
import '../../data/services/pre_audit_service.dart';
import '../../data/services/scan_learning_service.dart';
import '../../data/services/task_card_extractor.dart';
import '../../data/services/task_card_scanner_service.dart';
import '../../domain/models/catalog_models.dart';
import '../../domain/models/experience_models.dart';
import '../../domain/models/followup_models.dart';
import '../../domain/models/logbook_models.dart';
import '../../domain/models/pre_audit_models.dart';
import '../../domain/models/progress_models.dart';
import '../../l10n/app_localizations.dart';

enum ActiveModule {
  home,
  logbook,
  experience,
  followUp,
}

class AppViewModel extends ChangeNotifier {
  final LogbookRepository repository;
  final CatalogLoaderService catalogLoader;
  final ExcelExportService excelService;
  final PdfExportService pdfService;
  final PhotoService photoService;
  final BackupService backupService;
  final TaskCardScannerService scannerService;
  final FirebaseAiScanService aiScanService;
  final FollowUpNotificationService notificationService;

  AppViewModel({
    required this.repository,
    required this.catalogLoader,
    required this.excelService,
    PdfExportService? pdfService,
    required this.photoService,
    required this.backupService,
    TaskCardScannerService? scannerService,
    FirebaseAiScanService? aiScanService,
    FollowUpNotificationService? notificationService,
  })  : pdfService = pdfService ?? PdfExportService(),
        scannerService = scannerService ?? TaskCardScannerService(photoService),
        aiScanService = aiScanService ?? FirebaseAiScanService(repository),
        notificationService =
            notificationService ?? FollowUpNotificationService();

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) {
      super.notifyListeners();
    }
  }

  bool _isInitializing = true;
  bool get isInitializing => _isInitializing;

  ActiveModule _activeModule = ActiveModule.home;
  ActiveModule get activeModule => _activeModule;

  int _currentTabIndex = 0;
  int get currentTabIndex => _currentTabIndex;

  int _experienceTabIndex = 0;
  int get experienceTabIndex => _experienceTabIndex;

  int _followUpTabIndex = 0;
  int get followUpTabIndex => _followUpTabIndex;

  String? _pendingFollowUpNoteIdToOpen;
  String? get pendingFollowUpNoteIdToOpen => _pendingFollowUpNoteIdToOpen;

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  AppLanguagePreference _languagePreference = AppLanguagePreference.system;
  AppLanguagePreference get languagePreference => _languagePreference;

  Locale get effectiveLocale {
    final deviceLang = PlatformDispatcher.instance.locale.languageCode;
    return _languagePreference.resolveLocale(deviceLang);
  }

  String? _cachedStringsLang;
  AppStrings? _cachedStrings;
  AppStrings get strings {
    final code = effectiveLocale.languageCode;
    if (_cachedStrings == null || _cachedStringsLang != code) {
      _cachedStringsLang = code;
      _cachedStrings = AppStrings(code);
    }
    return _cachedStrings!;
  }

  bool _onboardingDone = false;
  bool get onboardingDone => _onboardingDone;

  String _licenseCategory = 'B1';
  String get licenseCategory => _licenseCategory;

  bool _b2LogbookEnabled = false;
  bool get b2LogbookEnabled => _b2LogbookEnabled;

  bool _logbookToExperience = false;
  bool get logbookToExperience => _logbookToExperience;

  LogbookModel? _activeLogbook;
  LogbookModel? get activeLogbook => _activeLogbook;
  bool get needsOnboarding => !_onboardingDone && _activeLogbook == null;

  List<CatalogInfo> _catalogs = const [];
  List<CatalogInfo> get catalogs => _catalogs;

  OverallProgress? _progress;
  OverallProgress? get progress => _progress;

  List<TaskWithStatus> _allTasksWithStatus = const [];
  List<TaskWithStatus> get allTasksWithStatus => _allTasksWithStatus;

  List<UnifiedRecordItem> _unifiedRecords = const [];
  List<UnifiedRecordItem> get unifiedRecords => _unifiedRecords;

  List<ExtraTaskModel> _extraTasks = const [];
  List<ExtraTaskModel> get extraTasks => _extraTasks;

  List<SupervisorModel> _supervisors = const [];
  List<SupervisorModel> get supervisors => _supervisors;
  List<SupervisorModel>? _cachedQuickPickSupervisors;
  List<SupervisorModel> get quickPickSupervisors =>
      _cachedQuickPickSupervisors ??=
          _supervisors.take(LookupSanitizer.maxQuickPickItems).toList();

  List<LookupModel> _locationLookups = const [];
  List<LookupModel> get locationLookups => _locationLookups;

  List<LookupModel> _acTypeLookups = const [];
  List<LookupModel> get acTypeLookups => _acTypeLookups;

  List<LookupModel> _registrationLookups = const [];
  List<LookupModel> get registrationLookups => _registrationLookups;

  ProfileModel _profile = const ProfileModel();
  ProfileModel get profile => _profile;

  TrainingInfoModel? _trainingInfo;
  TrainingInfoModel get trainingInfo =>
      _trainingInfo ?? TrainingInfoModel(logbookId: _activeLogbook?.id ?? 'b1');

  List<String> _missingCoverFields = const [];
  List<String> get missingCoverFields => _missingCoverFields;

  List<ChapterProgress> _recentChapters = const [];
  List<ChapterProgress> get recentChapters => _recentChapters;

  DateTime? _lastBackupDate;
  DateTime? get lastBackupDate => _lastBackupDate;

  // Experience State
  List<AtaChapterModel> _ataChapters = const [];
  List<AtaChapterModel> get ataChapters => _ataChapters;

  List<ExperienceItemModel> _experienceItems = const [];
  List<ExperienceItemModel> get experienceItems => _experienceItems;

  ExperienceOverviewStats _experienceStats = const ExperienceOverviewStats(
    totalItems: 0,
    filledChaptersCount: 0,
    addedThisMonthCount: 0,
    countsByAtaCode: {},
  );
  ExperienceOverviewStats get experienceStats => _experienceStats;

  ExperienceFilterState _experienceFilter = const ExperienceFilterState();
  ExperienceFilterState get experienceFilter => _experienceFilter;

  List<ExperienceItemModel> _filteredExperienceItems = const [];
  List<ExperienceItemModel> get filteredExperienceItems =>
      _filteredExperienceItems;

  bool _hideEmptyExperienceChapters = true;
  bool get hideEmptyExperienceChapters => _hideEmptyExperienceChapters;

  ScanLearningState _scanLearningState = const ScanLearningState();
  ScanLearningState get scanLearningState => _scanLearningState;

  // Follow-Up State
  List<FollowUpNoteModel> _followUpNotes = const [];
  List<FollowUpNoteModel> get followUpNotes => _followUpNotes;

  FollowUpFilterState _followUpFilter = const FollowUpFilterState();
  FollowUpFilterState get followUpFilter => _followUpFilter;

  FollowUpGroupingMode _followUpGroupingMode = FollowUpGroupingMode.ata;
  FollowUpGroupingMode get followUpGroupingMode => _followUpGroupingMode;

  List<FollowUpSavedFilter> _followUpSavedFilters = const [];
  List<FollowUpSavedFilter> get followUpSavedFilters => _followUpSavedFilters;

  List<String> _followUpRecentSearches = const [];
  List<String> get followUpRecentSearches => _followUpRecentSearches;

  String _selectedTailMemoryRegistration = '';
  String get selectedTailMemoryRegistration => _selectedTailMemoryRegistration;

  void setTailMemoryRegistration(String registration) {
    final norm = registration.trim().toUpperCase();
    if (_selectedTailMemoryRegistration != norm) {
      _selectedTailMemoryRegistration = norm;
      notifyListeners();
    }
  }

  /// Kayıtlı Hızlı Seçimler havuzu + Follow-Up kayıtlarındaki tescilleri birleştirir.
  List<String> get availableQuickPickRegistrations {
    final seen = <String>{};
    final out = <String>[];
    for (final l in _registrationLookups) {
      final v = l.deger.trim().toUpperCase();
      if (v.isNotEmpty && seen.add(v)) {
        out.add(v);
        if (out.length >= LookupSanitizer.maxQuickPickItems) return out;
      }
    }
    for (final n in _followUpNotes) {
      final v = n.registration.trim().toUpperCase();
      if (v.isNotEmpty && seen.add(v)) {
        out.add(v);
        if (out.length >= LookupSanitizer.maxQuickPickItems) return out;
      }
    }
    return out;
  }

  /// Follow-Up içinde kaydı bulunan tüm uçak tescilleri ve kayıt sayıları.
  Map<String, int> get followUpRegistrationCounts {
    final counts = <String, int>{};
    for (final n in _followUpNotes) {
      final reg = n.registration.trim().toUpperCase();
      if (reg.isEmpty) continue;
      counts[reg] = (counts[reg] ?? 0) + 1;
    }
    return counts;
  }

  /// Rapor 5 Bölüm 2.2: Seçili uçak tesciline (örn. TC-JNA) ait tüm arıza kayıtlarını
  /// ve hızlı notları yeniden eskiye kronolojik akışta döndürür.
  List<FollowUpNoteModel> getTailMemoryChronologicalNotes([
    String? registration,
  ]) {
    final target =
        (registration ?? _selectedTailMemoryRegistration).trim().toUpperCase();
    if (target.isEmpty) return const [];
    final matched = _followUpNotes
        .where((n) => n.registration.trim().toUpperCase() == target)
        .toList();
    matched.sort((a, b) {
      final dCmp = b.occurredDate.compareTo(a.occurredDate);
      if (dCmp != 0) return dCmp;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return matched;
  }

  /// Rapor 5 Bölüm 1: Başvuru öncesi çevrimdışı Defter Denetçisi (Pre-Audit Check).
  PreAuditReport runPreAuditCheck() {
    final supMap = {for (final s in _supervisors) s.id: s.adSoyad};
    return const PreAuditService().analyze(
      profile: _profile,
      trainingInfo: trainingInfo,
      tasksWithStatus: _allTasksWithStatus,
      extraTasks: _extraTasks,
      supervisorNamesById: supMap,
      isTr: strings.isTr,
    );
  }

  List<FollowUpNoteModel>? _cachedFilteredFollowUpNotes;
  int? _cachedTrackedFollowUpCount;
  int? _cachedDueFollowUpCount;
  int? _followUpCacheDayKey;

  void _invalidateFollowUpCache() {
    _cachedFilteredFollowUpNotes = null;
    _cachedTrackedFollowUpCount = null;
    _cachedDueFollowUpCount = null;
  }

  void _ensureSameDayFollowUpCache() {
    final now = DateTime.now();
    final dayKey = (now.year * 10000) + (now.month * 100) + now.day;
    if (_followUpCacheDayKey != dayKey) {
      _followUpCacheDayKey = dayKey;
      _cachedDueFollowUpCount = null;
    }
  }

  List<FollowUpNoteModel> get filteredFollowUpNotes {
    return _cachedFilteredFollowUpNotes ??= () {
      final matched =
          _followUpNotes.where((n) => _followUpFilter.matches(n)).toList();
      return sortFollowUpNotes(matched, _followUpFilter.sortOrder);
    }();
  }

  int get trackedFollowUpCount => _cachedTrackedFollowUpCount ??= _followUpNotes
      .where(
        (n) =>
            n.type == FollowUpNoteType.fault &&
            (n.status == FollowUpStatus.open ||
                n.status == FollowUpStatus.watching),
      )
      .length;

  int get dueFollowUpCount {
    _ensureSameDayFollowUpCache();
    return _cachedDueFollowUpCount ??=
        _followUpNotes.where((n) => n.isDueOrOverdue).length;
  }

  bool get shouldShowBackupReminder {
    final hasWork = (_progress != null && _progress!.completedTasks > 0) ||
        _experienceItems.isNotEmpty ||
        _followUpNotes.isNotEmpty;
    if (!hasWork) return false;
    if (_lastBackupDate == null) return true;
    return DateTime.now().difference(_lastBackupDate!).inDays >= 30;
  }

  // Carried-over values when user selects "Aynı detaylarla başka iş ekle"
  ({
    DateTime tarih,
    String location,
    String acType,
    String registration,
    String supervisorId,
    String? bakimTipi,
  })? _carryOverDetails;

  ({
    DateTime tarih,
    String location,
    String acType,
    String registration,
    String supervisorId,
    String? bakimTipi,
  })? get carryOverDetails => _carryOverDetails;

  void setCarryOverDetails({
    required DateTime tarih,
    required String location,
    required String acType,
    required String registration,
    required String supervisorId,
    String? bakimTipi,
  }) {
    _carryOverDetails = (
      tarih: tarih,
      location: location,
      acType: acType,
      registration: registration,
      supervisorId: supervisorId,
      bakimTipi: bakimTipi,
    );
    notifyListeners();
  }

  void clearCarryOverDetails() {
    if (_carryOverDetails != null) {
      _carryOverDetails = null;
      notifyListeners();
    }
  }

  void openModule(ActiveModule module) {
    if (_activeModule != module) {
      _activeModule = module;
      notifyListeners();
    }
  }

  void returnToHome() {
    if (_activeModule != ActiveModule.home) {
      _activeModule = ActiveModule.home;
      notifyListeners();
    }
  }

  void setTabIndex(int index) {
    if (_currentTabIndex != index) {
      _currentTabIndex = index;
      notifyListeners();
    }
  }

  void setExperienceTabIndex(int index) {
    if (_experienceTabIndex != index) {
      _experienceTabIndex = index;
      notifyListeners();
    }
  }

  void setFollowUpTabIndex(int index) {
    if (_followUpTabIndex != index) {
      _followUpTabIndex = index;
      notifyListeners();
    }
  }

  void clearPendingFollowUpNoteId() {
    if (_pendingFollowUpNoteIdToOpen != null) {
      _pendingFollowUpNoteIdToOpen = null;
    }
  }

  void setHideEmptyExperienceChapters(bool value) {
    if (_hideEmptyExperienceChapters != value) {
      _hideEmptyExperienceChapters = value;
      notifyListeners();
    }
  }

  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();

    await Future.wait([
      catalogLoader.ensureCatalogsLoaded(),
      DocumentProfileRegistry.ensureLoaded(),
    ]);
    await _loadSettings();

    final meta = await Future.wait<dynamic>([
      repository.getCatalogs(),
      repository.getAtaChapters(),
      repository.getActiveLogbook(),
      repository.getProfile(),
    ]);
    _catalogs = meta[0] as List<CatalogInfo>;
    _ataChapters = meta[1] as List<AtaChapterModel>;
    _activeLogbook = meta[2] as LogbookModel?;
    _profile = meta[3] as ProfileModel;

    unawaited(
      aiScanService.initializeFirebaseAndConfig().then((_) {
        if (!_disposed) {
          notifyListeners();
        }
      }).catchError((_) {}),
    );
    await notificationService.initialize(
      onActionReceived: _handleFollowUpNotificationAction,
    );

    // Existing v1 user migration: if activeLogbook exists, mark onboarding_done = 1
    if (_activeLogbook != null && !_onboardingDone) {
      _onboardingDone = true;
      _licenseCategory = _activeLogbook!.catalog;
      await repository.setSetting('onboarding_done', '1');
      await repository.setSetting('license_category', _licenseCategory);
    }

    if (_onboardingDone && _activeLogbook == null) {
      _activeLogbook =
          await repository.selectOrCreateLogbook(_licenseCategory);
    }

    if (_activeLogbook != null || _onboardingDone) {
      await refreshAllData(syncNotifications: true);
    }

    _isInitializing = false;
    notifyListeners();
  }

  Future<void> _handleFollowUpNotificationAction(
    String noteId,
    String actionId,
  ) async {
    if (actionId == FollowUpNotificationService.actionResolved) {
      await changeFollowUpStatus(noteId, FollowUpStatus.resolved);
    } else if (actionId == FollowUpNotificationService.actionSnooze3Days) {
      await snoozeFollowUp(noteId, days: 3);
    } else {
      _activeModule = ActiveModule.followUp;
      _followUpTabIndex = 0;
      _pendingFollowUpNoteIdToOpen = noteId;
      notifyListeners();
    }
  }

  Future<void> _loadSettings() async {
    final themeVal = await repository.getSetting('theme_mode');
    switch (themeVal) {
      case 'light':
        _themeMode = ThemeMode.light;
      case 'dark':
        _themeMode = ThemeMode.dark;
      default:
        _themeMode = ThemeMode.system;
    }

    final langVal = await repository.getSetting('app_language');
    _languagePreference = AppLanguagePreference.fromCode(langVal);

    final onboardingVal = await repository.getSetting('onboarding_done');
    _onboardingDone = onboardingVal == '1';

    final catVal = await repository.getSetting('license_category');
    if (catVal == 'B1' || catVal == 'B2') {
      _licenseCategory = catVal!;
    }

    final b2EnabledVal = await repository.getSetting('b2_logbook_enabled');
    _b2LogbookEnabled = b2EnabledVal == '1';

    _logbookToExperience = await repository.isLogbookToExperienceEnabled();

    final learnedRaw = await repository.getSetting('scan_learned_rules');
    _scanLearningState = ScanLearningState.fromJsonString(learnedRaw);

    final lastFilterRaw = await repository.getSetting('followup_last_filter');
    _followUpFilter = FollowUpFilterState.fromJsonString(lastFilterRaw);

    final lastGroupingRaw =
        await repository.getSetting('followup_last_grouping');
    _followUpGroupingMode = FollowUpGroupingMode.fromCode(lastGroupingRaw);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final str = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await repository.setSetting('theme_mode', str);
  }

  Future<void> setLanguagePreference(AppLanguagePreference pref) async {
    _languagePreference = pref;
    notifyListeners();
    await repository.setSetting('app_language', pref.code);
  }

  Future<void> setB2LogbookEnabled(bool enabled) async {
    _b2LogbookEnabled = enabled;
    notifyListeners();
    await repository.setSetting('b2_logbook_enabled', enabled ? '1' : '0');
  }

  /// New onboarding completion (Section 3.1 Step 2):
  /// Tapping B1 or B2 selects category, sets onboarding_done=1, and goes to Ana Sayfa.
  Future<void> selectCategoryAndCompleteOnboarding(String catalogCode) async {
    _licenseCategory = catalogCode;
    _onboardingDone = true;
    await repository.setSetting('license_category', catalogCode);
    await repository.setSetting('onboarding_done', '1');

    _activeLogbook = await repository.selectOrCreateLogbook(catalogCode);
    final updatedProfile = _profile.copyWith(
      lisansKategorisi: catalogCode == 'B1' ? 'B1.1' : 'B2',
    );
    await repository.saveProfile(updatedProfile);
    _profile = updatedProfile;
    _activeModule = ActiveModule.home;
    _currentTabIndex = 0;
    _experienceTabIndex = 0;
    await refreshAllData();
  }

  /// Backward-compatible onboarding completion helper.
  Future<void> completeOnboarding({
    required String catalogCode,
    String fullName = '',
  }) async {
    _licenseCategory = catalogCode;
    _onboardingDone = true;
    await repository.setSetting('license_category', catalogCode);
    await repository.setSetting('onboarding_done', '1');

    _activeLogbook = await repository.selectOrCreateLogbook(catalogCode);
    final updatedProfile = _profile.copyWith(
      adSoyad: fullName.trim().isNotEmpty ? fullName.trim() : _profile.adSoyad,
      lisansKategorisi: catalogCode == 'B1' ? 'B1.1' : 'B2',
    );
    await repository.saveProfile(updatedProfile);
    _profile = updatedProfile;
    _currentTabIndex = 0;
    _experienceTabIndex = 0;
    await refreshAllData();
  }

  Future<void> switchLogbook(String catalogCode) async {
    _licenseCategory = catalogCode;
    await repository.setSetting('license_category', catalogCode);
    _activeLogbook = await repository.selectOrCreateLogbook(catalogCode);
    await refreshAllData();
  }

  Future<void> refreshAllData({bool syncNotifications = false}) async {
    final baseFuture = Future.wait<dynamic>([
      repository.getAtaChapters(),
      repository.getSupervisors(),
      repository.getLookups(LookupType.location),
      repository.getLookups(LookupType.acType),
      repository.getLookups(LookupType.registration),
      repository.getLastBackupDate(),
      repository.getProfile(),
      repository.isLogbookToExperienceEnabled(),
      repository.getExperienceItems(),
      repository.getExperienceOverviewStats(),
      if (!_experienceFilter.hasAnyActiveFilter)
        Future<List<ExperienceItemModel>?>.value(null)
      else
        repository.getExperienceItems(filter: _experienceFilter),
      repository.getFollowUpNotes(),
      repository.getFollowUpSavedFilters(),
      repository.getFollowUpRecentSearches(),
    ]);

    final logbook = _activeLogbook;
    final logbookFuture = logbook == null
        ? Future<List<dynamic>?>.value(null)
        : Future.wait<dynamic>([
            repository.getTrainingInfo(logbook.id),
            repository.getMissingCoverFields(logbook.id),
            repository.getOverallProgress(
              logbookId: logbook.id,
              catalogCode: logbook.catalog,
            ),
            repository.getAllTasksWithStatus(
              logbookId: logbook.id,
              catalogCode: logbook.catalog,
            ),
            repository.getExtraTasks(logbook.id),
            repository.getAllUnifiedRecords(
              logbookId: logbook.id,
              catalogCode: logbook.catalog,
            ),
            repository.getRecentChapterIds(logbook.id),
          ]);

    final results = await Future.wait<dynamic>([baseFuture, logbookFuture]);
    final base = results[0] as List<dynamic>;
    final lb = results[1] as List<dynamic>?;

    _ataChapters = base[0] as List<AtaChapterModel>;
    _supervisors = base[1] as List<SupervisorModel>;
    _cachedQuickPickSupervisors = null;
    _locationLookups = base[2] as List<LookupModel>;
    _acTypeLookups = base[3] as List<LookupModel>;
    _registrationLookups = base[4] as List<LookupModel>;
    _lastBackupDate = base[5] as DateTime?;
    _profile = base[6] as ProfileModel;
    _logbookToExperience = base[7] as bool;

    _experienceItems = base[8] as List<ExperienceItemModel>;
    _experienceStats = base[9] as ExperienceOverviewStats;
    _filteredExperienceItems =
        (base[10] as List<ExperienceItemModel>?) ?? _experienceItems;

    _followUpNotes = base[11] as List<FollowUpNoteModel>;
    _followUpSavedFilters = base[12] as List<FollowUpSavedFilter>;
    _followUpRecentSearches = base[13] as List<String>;
    _invalidateFollowUpCache();

    if (syncNotifications) {
      await notificationService.syncAllScheduledReminders(
        _followUpNotes,
        isTr: strings.isTr,
      );
    }

    if (lb != null) {
      _trainingInfo = lb[0] as TrainingInfoModel?;
      _missingCoverFields = lb[1] as List<String>;
      _progress = lb[2] as OverallProgress?;
      _allTasksWithStatus = lb[3] as List<TaskWithStatus>;
      _extraTasks = lb[4] as List<ExtraTaskModel>;
      _unifiedRecords = lb[5] as List<UnifiedRecordItem>;

      final recentIds = lb[6] as List<String>;
      if (_progress != null) {
        final byId = {for (final cp in _progress!.chapters) cp.chapter.id: cp};
        _recentChapters = recentIds
            .map((id) => byId[id])
            .whereType<ChapterProgress>()
            .toList();
      }
    }

    notifyListeners();
  }

  // ==================== EXPERIENCE METHODS ====================

  Future<void> updateExperienceFilter(ExperienceFilterState filter) async {
    _experienceFilter = filter;
    _filteredExperienceItems = await repository.getExperienceItems(
      filter: _experienceFilter,
    );
    notifyListeners();
  }

  Future<void> clearExperienceFilter() async {
    _experienceFilter = const ExperienceFilterState();
    _filteredExperienceItems = await repository.getExperienceItems(
      filter: _experienceFilter,
    );
    notifyListeners();
  }

  Future<ExperienceItemModel?> getLastExperienceItemForDefaults() async {
    return repository.getLastCreatedExperienceItem();
  }

  Future<String> _resolveSupervisorId(
    String supervisorNameOrId, {
    required bool isNewSupervisorName,
  }) async {
    final trimmed = supervisorNameOrId.trim();
    if (trimmed.isEmpty) return '';
    final exists = _supervisors.any((s) => s.id == trimmed);
    if (!isNewSupervisorName && exists) return trimmed;
    final sup = await repository.getOrCreateValidSupervisor(trimmed);
    return sup?.id ?? '';
  }

  Future<ExperienceItemModel> saveNewExperienceItem({
    required String ataCode,
    required String description,
    required DateTime tarih,
    required String acModel,
    required String acReg,
    required String location,
    required String refNo,
    double? durationHours,
    required String supervisorNameOrId,
    required bool isNewSupervisorName,
    required String notes,
    required ExperienceSource source,
    required List<String> photoPaths,
  }) async {
    final supervisorId = await _resolveSupervisorId(
      supervisorNameOrId,
      isNewSupervisorName: isNewSupervisorName,
    );

    final saved = await repository.addExperienceItem(
      ataCode: ataCode,
      description: description,
      tarih: tarih,
      acModel: acModel,
      acReg: acReg,
      location: location,
      refNo: refNo,
      durationHours: durationHours,
      supervisorId: supervisorId,
      notes: notes,
      source: source,
      photoPaths: photoPaths,
    );

    final logbook = _activeLogbook;
    if (logbook != null) {
      await repository.deleteDraft(
        logbookId: logbook.id,
        taskKey: 'experience_item',
      );
    }

    await refreshAllData();
    return saved;
  }

  Future<ExperienceItemModel> updateExistingExperienceItem({
    required ExperienceItemModel item,
    required String supervisorNameOrId,
    required bool isNewSupervisorName,
    required List<String> photoPaths,
  }) async {
    final supervisorId = await _resolveSupervisorId(
      supervisorNameOrId,
      isNewSupervisorName: isNewSupervisorName,
    );

    final saved = await repository.updateExperienceItem(
      updated: item.copyWith(supervisorId: supervisorId),
      photoPaths: photoPaths,
    );
    await refreshAllData();
    return saved;
  }

  Future<DeletedExperienceSnapshot?> deleteExperienceItem(String itemId) async {
    final snap = await repository.deleteExperienceItem(itemId);
    await refreshAllData();
    return snap;
  }

  Future<void> undoDeleteExperienceItem(
    DeletedExperienceSnapshot snapshot,
  ) async {
    await repository.restoreDeletedExperienceItem(snapshot);
    await refreshAllData();
  }

  Future<int> getUnsyncedLogbookRecordsCount() async {
    final logbook = _activeLogbook;
    if (logbook == null) return 0;
    return repository.countUnsyncedLogbookRecords(logbook.id);
  }

  Future<int> setLogbookToExperience(
    bool enabled, {
    bool syncExisting = false,
  }) async {
    await repository.setLogbookToExperienceEnabled(enabled);
    _logbookToExperience = enabled;
    int syncedCount = 0;
    if (enabled && syncExisting && _activeLogbook != null) {
      syncedCount = await repository.syncExistingLogbookRecordsToExperience(
        _activeLogbook!.id,
      );
    }
    await refreshAllData();
    return syncedCount;
  }

  Future<ExcelExportResult> generateExperienceExcelOutput({
    required List<ExperienceItemModel> items,
    required ExperienceExcelSortOrder sortOrder,
  }) async {
    final sups = await repository.getSupervisors();
    final supMap = {for (final s in sups) s.id: s.adSoyad};
    final svc = excelService;
    final input = ExperienceExcelExportInput(
      licenseCategory: _licenseCategory,
      profile: _profile,
      trainingInfo: trainingInfo,
      ataChapters: _ataChapters,
      items: items,
      supervisorNamesById: supMap,
      sortOrder: sortOrder,
    );
    return Isolate.run(() => svc.generateExperienceExcel(input));
  }

  Future<ExcelExportResult> generateExperiencePhotosZipOutput(
    List<ExperienceItemModel> items,
  ) {
    final svc = excelService;
    return Isolate.run(() => svc.generateExperiencePhotosZip(items: items));
  }

  // ==================== LOGBOOK METHODS ====================

  Future<void> markChapterOpened(String chapterId) async {
    final logbook = _activeLogbook;
    if (logbook == null) return;
    await repository.recordRecentChapter(logbook.id, chapterId);
    final recentIds = await repository.getRecentChapterIds(logbook.id);
    if (_progress != null) {
      final byId = {for (final cp in _progress!.chapters) cp.chapter.id: cp};
      _recentChapters = recentIds
          .map((id) => byId[id])
          .whereType<ChapterProgress>()
          .toList();
      notifyListeners();
    }
  }

  List<TaskWithStatus> searchCatalogTasks(String query) {
    return TurkishSearch.searchTasks(_allTasksWithStatus, query);
  }

  TaskWithStatus? findSimilarCatalogTask(String chapterNo, String description) {
    return TurkishSearch.findSimilarCatalogTask(
      _allTasksWithStatus,
      chapterNo,
      description,
    );
  }

  List<TaskWithStatus> getTasksForChapter(String chapterId) {
    return _allTasksWithStatus
        .where((t) => t.chapter.id == chapterId)
        .toList();
  }

  List<ExtraTaskModel> getExtraTasksForChapterAta(String ataNo) {
    return _extraTasks
        .where((e) => e.chapterNo.padLeft(2, '0') == ataNo.padLeft(2, '0'))
        .toList();
  }

  Future<EntryModel?> getLastEntryForDefaults() async {
    final logbook = _activeLogbook;
    if (logbook == null) return null;
    return repository.getLastCreatedEntry(logbook.id);
  }

  Future<List<EntryModel>> getEntriesForTask(String taskId) async {
    final logbook = _activeLogbook;
    if (logbook == null) return const [];
    return repository.getEntriesForTask(
      logbookId: logbook.id,
      taskId: taskId,
    );
  }

  Future<bool> hasDuplicateEntry({
    required String taskId,
    required DateTime tarih,
    required String registration,
    String? excludeEntryId,
  }) async {
    final logbook = _activeLogbook;
    if (logbook == null) return false;
    return repository.hasDuplicateEntry(
      logbookId: logbook.id,
      taskId: taskId,
      tarih: tarih,
      registration: registration,
      excludeEntryId: excludeEntryId,
    );
  }

  Future<EntryModel> saveNewEntry({
    required String taskId,
    required String chapterId,
    required DateTime tarih,
    required String location,
    required String acType,
    required String registration,
    required String kayitRef,
    required String supervisorNameOrId,
    required bool isNewSupervisorName,
    String bakimTipi = 'Line',
    double? sureSaat,
    required bool makeActive,
    required List<String> photoPaths,
  }) async {
    final logbook = _activeLogbook!;
    final supervisorId = await _resolveSupervisorId(
      supervisorNameOrId,
      isNewSupervisorName: isNewSupervisorName,
    );

    final saved = await repository.addEntry(
      logbookId: logbook.id,
      taskId: taskId,
      tarih: tarih,
      location: location,
      acType: acType,
      registration: registration,
      kayitRef: kayitRef,
      supervisorId: supervisorId,
      bakimTipi: bakimTipi,
      sureSaat: sureSaat,
      makeActive: makeActive,
      photoPaths: photoPaths,
    );

    await repository.deleteDraft(logbookId: logbook.id, taskKey: taskId);
    await repository.recordRecentChapter(logbook.id, chapterId);
    await refreshAllData();
    return saved;
  }

  Future<EntryModel> updateExistingEntry({
    required EntryModel entry,
    required String supervisorNameOrId,
    required bool isNewSupervisorName,
    required List<String> photoPaths,
  }) async {
    final supervisorId = await _resolveSupervisorId(
      supervisorNameOrId,
      isNewSupervisorName: isNewSupervisorName,
    );

    final saved = await repository.updateEntry(
      updated: entry.copyWith(supervisorId: supervisorId),
      photoPaths: photoPaths,
    );
    await refreshAllData();
    return saved;
  }

  Future<void> setActiveEntry(String entryId) async {
    await repository.setActiveEntry(entryId);
    await refreshAllData();
  }

  Future<DeletedEntrySnapshot?> deleteEntry(
    String entryId, {
    String? replacementActiveEntryId,
  }) async {
    final snap = await repository.deleteEntry(
      entryId,
      replacementActiveEntryId: replacementActiveEntryId,
    );
    await refreshAllData();
    return snap;
  }

  Future<void> undoDeleteEntry(DeletedEntrySnapshot snapshot) async {
    await repository.restoreDeletedEntry(snapshot);
    await refreshAllData();
  }

  Future<ExtraTaskModel> saveNewExtraTask({
    required String chapterNo,
    required String aciklama,
    required DateTime tarih,
    required String location,
    required String acType,
    required String registration,
    required String kayitRef,
    required String supervisorNameOrId,
    required bool isNewSupervisorName,
    String bakimTipi = 'Line',
    double? sureSaat,
    TaskType isTipi = TaskType.none,
    required List<String> photoPaths,
  }) async {
    final logbook = _activeLogbook!;
    final supervisorId = await _resolveSupervisorId(
      supervisorNameOrId,
      isNewSupervisorName: isNewSupervisorName,
    );

    final saved = await repository.addExtraTask(
      logbookId: logbook.id,
      chapterNo: chapterNo,
      aciklama: aciklama,
      tarih: tarih,
      location: location,
      acType: acType,
      registration: registration,
      kayitRef: kayitRef,
      supervisorId: supervisorId,
      bakimTipi: bakimTipi,
      sureSaat: sureSaat,
      isTipi: isTipi,
      photoPaths: photoPaths,
    );

    await repository.deleteDraft(logbookId: logbook.id, taskKey: 'extra_task');
    await refreshAllData();
    return saved;
  }

  Future<ExtraTaskModel> updateExistingExtraTask({
    required ExtraTaskModel extraTask,
    required String supervisorNameOrId,
    required bool isNewSupervisorName,
    required List<String> photoPaths,
  }) async {
    final supervisorId = await _resolveSupervisorId(
      supervisorNameOrId,
      isNewSupervisorName: isNewSupervisorName,
    );

    final saved = await repository.updateExtraTask(
      updated: extraTask.copyWith(supervisorId: supervisorId),
      photoPaths: photoPaths,
    );
    await refreshAllData();
    return saved;
  }

  Future<ExtraTaskModel?> deleteExtraTask(String extraTaskId) async {
    final deleted = await repository.deleteExtraTask(extraTaskId);
    await refreshAllData();
    return deleted;
  }

  Future<void> undoDeleteExtraTask(ExtraTaskModel extraTask) async {
    await repository.restoreDeletedExtraTask(extraTask);
    await refreshAllData();
  }

  Future<void> updateProfile(ProfileModel updated) async {
    await repository.saveProfile(updated);
    await refreshAllData();
  }

  Future<void> updateTrainingInfo(TrainingInfoModel updated) async {
    await repository.saveTrainingInfo(updated);
    await refreshAllData();
  }

  Future<SupervisorModel> addSupervisor(String fullName) async {
    final sup = await repository.getOrCreateSupervisor(fullName);
    await refreshAllData();
    return sup;
  }

  Future<bool> renameSupervisor(String id, String newName) async {
    final ok = await repository.renameSupervisor(id, newName);
    if (ok) await refreshAllData();
    return ok;
  }

  Future<void> mergeSupervisors({
    required String sourceId,
    required String targetId,
  }) async {
    await repository.mergeSupervisors(
      sourceSupervisorId: sourceId,
      targetSupervisorId: targetId,
    );
    await refreshAllData();
  }

  Future<void> deleteSupervisor(String id) async {
    await repository.deleteSupervisor(id);
    await refreshAllData();
  }

  Future<bool> updateLookupValue(int id, String newValue) async {
    final ok = await repository.updateLookupValue(id, newValue);
    if (ok) await refreshAllData();
    return ok;
  }

  Future<void> updateLookup(int id, String newValue) async {
    await updateLookupValue(id, newValue);
  }

  Future<void> deleteLookup(int id) async {
    await repository.deleteLookup(id);
    await refreshAllData();
  }

  Future<bool> hasShownFirstPhotoNotice() async {
    final v = await repository.getSetting('first_photo_notice_shown');
    return v == '1';
  }

  Future<void> markFirstPhotoNoticeShown() async {
    await repository.setSetting('first_photo_notice_shown', '1');
  }

  /// Faz 3 ve Faz 7: kullanıcının kataloğu, geçmiş istasyon/tescil/tip
  /// kayıtları ve öğrendiği etiket eşlemelerinden tarama bağlamı üretir.
  ExtractionContext buildExtractionContext() {
    final validAta = _ataChapters.isNotEmpty
        ? {for (final c in _ataChapters) c.code.padLeft(2, '0')}
        : TaskCardExtractor.validAtaChapters;

    final locations = <String>{
      for (final l in _locationLookups) l.deger,
      ..._scanLearningState.frequentStations,
      for (final e in _experienceItems)
        if (e.location.trim().isNotEmpty) e.location.trim(),
    }.toList();

    final regs = <String>{
      for (final r in _registrationLookups) r.deger,
      for (final e in _experienceItems)
        if (e.acReg.trim().isNotEmpty) e.acReg.trim(),
    }.toList();

    final acTypes = <String>{
      for (final t in _acTypeLookups) t.deger,
      for (final e in _experienceItems)
        if (e.acModel.trim().isNotEmpty) e.acModel.trim(),
    }.toList();

    final supNames = [for (final s in _supervisors) s.adSoyad];

    return ExtractionContext(
      validAtaChapters: validAta,
      knownLocations: locations,
      knownRegistrations: regs,
      knownAcTypes: acTypes,
      knownSupervisors: supNames,
      learnedLabelAliases: _scanLearningState.learnedLabelAliases,
    );
  }

  /// Kullanıcının onay ekranında yaptığı alan düzeltmelerini cihazda saklar.
  Future<void> recordScanCorrections({
    required OcrResult? ocr,
    required TaskCardExtractionResult? extraction,
    required String ataCode,
    required String location,
    required String acReg,
    required String acModel,
    required String refNo,
    required String supervisorId,
  }) async {
    if (extraction == null) return;
    var next = _scanLearningState;

    if (ataCode.isNotEmpty && ataCode != extraction.ataChapter.value) {
      next = next.recordCorrection(
        ocr: ocr,
        fieldKey: 'ata',
        savedValue: ataCode,
      );
    }
    if (location.isNotEmpty) {
      next = next.recordCorrection(
        ocr: ocr,
        fieldKey: 'location',
        savedValue: location,
      );
    }
    if (acReg.isNotEmpty && acReg != extraction.registration.value) {
      next = next.recordCorrection(
        ocr: ocr,
        fieldKey: 'registration',
        savedValue: acReg,
      );
    }
    if (acModel.isNotEmpty && acModel != extraction.acType.value) {
      next = next.recordCorrection(
        ocr: ocr,
        fieldKey: 'acType',
        savedValue: acModel,
      );
    }
    if (refNo.isNotEmpty && refNo != extraction.recordRef.value) {
      next = next.recordCorrection(
        ocr: ocr,
        fieldKey: 'recordRef',
        savedValue: refNo,
      );
    }
    if ((extraction.approverStamp.value ?? '').isNotEmpty &&
        supervisorId.isNotEmpty) {
      next = next.recordStampSupervisor(
        stampCode: extraction.approverStamp.value,
        supervisorId: supervisorId,
      );
    }

    _scanLearningState = next;
    await repository.setSetting('scan_learned_rules', next.toJsonString());
  }

  Future<ExcelExportResult> generateExcelOutput(
    ExcelExportMode mode, {
    bool includeExtraTasks = true,
  }) async {
    final logbook = _activeLogbook!;
    final chapters = await repository.getChapters(logbook.catalog);
    final tasks = await repository.getTasksForCatalog(logbook.catalog);
    final activeEntries =
        await repository.getActiveEntriesForLogbook(logbook.id);
    final extraTasks = await repository.getExtraTasks(logbook.id);
    final sups = await repository.getSupervisors();
    final supMap = {for (final s in sups) s.id: s.adSoyad};

    Uint8List? templateBytes;
    final isB1 = logbook.catalog.toUpperCase().startsWith('B1');
    final templateAsset = isB1
        ? 'assets/templates/B1.1_Temel_Bakim_Deneyimi_Kayit_Defteri.xlsx'
        : 'assets/templates/ojt_template.xlsx';
    try {
      final byteData = await rootBundle.load(templateAsset);
      templateBytes = byteData.buffer.asUint8List();
    } catch (_) {
      templateBytes = null;
    }

    final svc = excelService;
    final input = ExcelExportInput(
      catalogCode: logbook.catalog,
      profile: _profile,
      trainingInfo: trainingInfo,
      chapters: chapters,
      tasks: tasks,
      activeEntries: activeEntries,
      extraTasks: extraTasks,
      supervisorNamesById: supMap,
      mode: mode,
      includeExtraTasks: includeExtraTasks,
    );
    return Isolate.run(
      () => svc.generateExcel(input, templateBytes: templateBytes),
    );
  }

  Future<PdfExportResult> generatePdfOutput({
    bool includeExtraTasks = true,
  }) async {
    final logbook = _activeLogbook!;
    final chapters = await repository.getChapters(logbook.catalog);
    final tasks = await repository.getTasksForCatalog(logbook.catalog);
    final activeEntries =
        await repository.getActiveEntriesForLogbook(logbook.id);
    final extraTasks = await repository.getExtraTasks(logbook.id);
    final sups = await repository.getSupervisors();
    final supMap = {for (final s in sups) s.id: s.adSoyad};

    Uint8List? templateBytes;
    try {
      final byteData = await rootBundle.load(
        'assets/templates/B1.1_Temel_Bakim_Deneyimi_Kayit_Defteri_sablon.pdf',
      );
      templateBytes = byteData.buffer.asUint8List();
    } catch (_) {
      templateBytes = null;
    }

    Uint8List? fontBytes;
    try {
      final byteData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
      fontBytes = byteData.buffer.asUint8List();
    } catch (_) {
      fontBytes = null;
    }

    return pdfService.generatePdf(
      PdfExportInput(
        catalogCode: logbook.catalog,
        profile: _profile,
        chapters: chapters,
        tasks: tasks,
        activeEntries: activeEntries,
        extraTasks: extraTasks,
        supervisorNamesById: supMap,
        includeExtraTasks: includeExtraTasks,
      ),
      templateBytes: templateBytes,
      fontBytes: fontBytes,
    );
  }

  Future<File> createBackup({bool includePhotos = true}) async {
    final file = await backupService.createBackupZip(
      includePhotos: includePhotos,
    );
    await refreshAllData();
    return file;
  }

  Future<void> restoreBackup(Uint8List zipBytes) async {
    await backupService.restoreFromBackupBytes(zipBytes);
    await repository.cleanupPollutedLookupsAndSupervisors();
    await _loadSettings();
    _activeLogbook = await repository.getActiveLogbook();
    await refreshAllData(syncNotifications: true);
  }

  // ==================== FOLLOW-UP METHODS ====================

  List<FollowUpNoteModel> sortFollowUpNotes(
    List<FollowUpNoteModel> notes,
    FollowUpSortOrder sortOrder,
  ) {
    final copy = List<FollowUpNoteModel>.from(notes);
    copy.sort((a, b) {
      if (a.pinned != b.pinned) {
        return a.pinned ? -1 : 1;
      }
      return switch (sortOrder) {
        FollowUpSortOrder.updatedDesc => b.updatedAt.compareTo(a.updatedAt),
        FollowUpSortOrder.createdDesc => b.createdAt.compareTo(a.createdAt),
        FollowUpSortOrder.followUpAsc => () {
          final ad = a.followUpDate;
          final bd = b.followUpDate;
          if (ad == null && bd == null) {
            return b.updatedAt.compareTo(a.updatedAt);
          }
          if (ad == null) return 1;
          if (bd == null) return -1;
          final cmp = ad.compareTo(bd);
          return cmp != 0 ? cmp : b.updatedAt.compareTo(a.updatedAt);
        }(),
        FollowUpSortOrder.ataAsc => () {
          final aa = a.ataChapter.trim().isEmpty
              ? '99'
              : a.ataChapter.trim().padLeft(2, '0');
          final ba = b.ataChapter.trim().isEmpty
              ? '99'
              : b.ataChapter.trim().padLeft(2, '0');
          final cmp = aa.compareTo(ba);
          return cmp != 0 ? cmp : b.updatedAt.compareTo(a.updatedAt);
        }(),
      };
    });
    return copy;
  }

  Future<void> updateFollowUpFilter(FollowUpFilterState filter) async {
    _followUpFilter = filter;
    _invalidateFollowUpCache();
    notifyListeners();
    await repository.setSetting('followup_last_filter', filter.toJsonString());
  }

  Future<void> clearFollowUpFilter() async {
    _followUpFilter = const FollowUpFilterState();
    _invalidateFollowUpCache();
    notifyListeners();
    await repository.setSetting(
      'followup_last_filter',
      _followUpFilter.toJsonString(),
    );
  }

  Future<void> setFollowUpGroupingMode(FollowUpGroupingMode mode) async {
    if (_followUpGroupingMode != mode) {
      _followUpGroupingMode = mode;
      notifyListeners();
      await repository.setSetting('followup_last_grouping', mode.code);
    }
  }

  List<FollowUpGroupFolder> buildFollowUpGroups() {
    final ataTitleByCode = {
      for (final ch in _ataChapters)
        ch.ataCode.padLeft(2, '0'): ch.title,
    };
    final map = <String, List<FollowUpNoteModel>>{};
    final subtitleMap = <String, String>{};

    for (final note in _followUpNotes) {
      switch (_followUpGroupingMode) {
        case FollowUpGroupingMode.ata:
          final code = note.ataChapter.trim();
          if (code.isEmpty) continue;
          final padded = code.padLeft(2, '0');
          final key = 'ATA $padded';
          map.putIfAbsent(key, () => []).add(note);
          subtitleMap[key] = ataTitleByCode[padded] ?? '';
        case FollowUpGroupingMode.aircraftType:
          final ac = note.aircraftType.trim().toUpperCase();
          if (ac.isEmpty) continue;
          map.putIfAbsent(ac, () => []).add(note);
        case FollowUpGroupingMode.registration:
          final reg = note.registration.trim().toUpperCase();
          if (reg.isEmpty) continue;
          map.putIfAbsent(reg, () => []).add(note);
        case FollowUpGroupingMode.tag:
          for (final rawTag in note.tags) {
            final t = rawTag.trim();
            if (t.isEmpty) continue;
            map.putIfAbsent(t, () => []).add(note);
          }
        case FollowUpGroupingMode.month:
          final ym =
              '${note.occurredDate.year}-${note.occurredDate.month.toString().padLeft(2, '0')}';
          map.putIfAbsent(ym, () => []).add(note);
      }
    }

    final folders = <FollowUpGroupFolder>[];
    for (final entry in map.entries) {
      if (entry.value.isEmpty) continue;
      final sortedNotes =
          sortFollowUpNotes(entry.value, FollowUpSortOrder.updatedDesc);
      final openOrWatchingCount = sortedNotes
          .where(
            (n) =>
                n.type == FollowUpNoteType.fault &&
                (n.status == FollowUpStatus.open ||
                    n.status == FollowUpStatus.watching),
          )
          .length;
      folders.add(
        FollowUpGroupFolder(
          key: entry.key,
          title: entry.key,
          subtitle: subtitleMap[entry.key] ?? '',
          noteCount: sortedNotes.length,
          openOrWatchingCount: openOrWatchingCount,
          notes: sortedNotes,
        ),
      );
    }

    folders.sort((a, b) {
      if (_followUpGroupingMode == FollowUpGroupingMode.month) {
        return b.key.compareTo(a.key);
      }
      if (_followUpGroupingMode == FollowUpGroupingMode.ata) {
        return a.key.compareTo(b.key);
      }
      final cntCmp = b.noteCount.compareTo(a.noteCount);
      return cntCmp != 0 ? cntCmp : a.title.compareTo(b.title);
    });
    return folders;
  }

  FollowUpSearchResponse searchFollowUpNotes(
    String query, {
    FollowUpFilterState? filter,
  }) {
    final baseNotes = filter == null
        ? _followUpNotes
        : _followUpNotes.where((n) => filter.matches(n)).toList();
    return FollowUpSearchEngine.search(baseNotes, query);
  }

  List<FollowUpNoteModel> findSimilarFollowUpNotes({
    required String title,
    required String faultMessage,
    String? excludeNoteId,
  }) {
    return FollowUpSearchEngine.findSimilarNotes(
      allNotes: _followUpNotes,
      title: title,
      faultMessage: faultMessage,
      excludeNoteId: excludeNoteId,
    );
  }

  Future<FollowUpNoteModel> saveFollowUpNote({
    String? existingId,
    required String title,
    required FollowUpNoteType type,
    required FollowUpStatus status,
    required String faultMessage,
    required String ataChapter,
    required String aircraftType,
    required String registration,
    required String station,
    required DateTime occurredDate,
    required String symptom,
    required String cause,
    required String solution,
    required List<FollowUpReferenceItem> references,
    required List<FollowUpPartItem> parts,
    required List<String> tags,
    required List<String> photoPaths,
    required List<FollowUpRecordLink> links,
    DateTime? followUpDate,
    required bool pinned,
  }) async {
    final faultList = faultMessage
        .trim()
        .split(RegExp(r'[,;\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final saved = await repository.saveFollowUpNote(
      existingId: existingId,
      title: title,
      noteType: type,
      status: status,
      date: occurredDate,
      ataChapter: ataChapter,
      acType: aircraftType,
      registration: registration,
      station: station,
      faultMessages: faultList,
      symptom: symptom,
      cause: cause,
      solution: solution,
      references: references,
      parts: parts,
      tags: tags,
      photoPaths: photoPaths,
      links: [
        for (final l in links)
          (
            targetType: l.targetType,
            targetId: l.targetId,
            targetLabel: l.targetLabel,
          ),
      ],
      followUpDate: followUpDate,
      isPinned: pinned,
    );
    await repository.saveFollowUpDraft(null);
    await notificationService.scheduleForNote(saved);
    await refreshAllData();
    return saved;
  }

  Future<FollowUpNoteModel?> addFollowUpTimelineUpdate({
    required String noteId,
    required String text,
    FollowUpStatus? newStatus,
  }) async {
    final updated = await repository.addFollowUpTimelineEvent(
      noteId: noteId,
      message: text,
      statusAfter: newStatus,
    );
    if (updated != null) {
      await notificationService.scheduleForNote(updated);
    }
    await refreshAllData();
    return updated;
  }

  Future<FollowUpNoteModel?> changeFollowUpStatus(
    String noteId,
    FollowUpStatus newStatus,
  ) async {
    final updated = await repository.updateFollowUpStatus(
      noteId: noteId,
      newStatus: newStatus,
    );
    if (updated != null) {
      await notificationService.scheduleForNote(updated);
    }
    await refreshAllData();
    return updated;
  }

  Future<FollowUpNoteModel?> snoozeFollowUp(
    String noteId, {
    int days = 3,
  }) async {
    final updated = await repository.snoozeFollowUpDate(
      noteId: noteId,
      days: days,
    );
    if (updated != null) {
      await notificationService.scheduleForNote(updated);
    }
    await refreshAllData();
    return updated;
  }

  Future<FollowUpNoteModel?> toggleFollowUpPin(String noteId) async {
    final updated = await repository.toggleFollowUpPin(noteId);
    await refreshAllData();
    return updated;
  }

  Future<DeletedFollowUpNoteSnapshot?> deleteFollowUpNote(String noteId) async {
    final snap = await repository.deleteFollowUpNote(noteId);
    await notificationService.cancelForNote(noteId);
    await refreshAllData();
    return snap;
  }

  Future<void> undoDeleteFollowUpNote(
    DeletedFollowUpNoteSnapshot snapshot,
  ) async {
    await repository.undoDeleteFollowUpNote(snapshot);
    await notificationService.scheduleForNote(snapshot.note);
    await refreshAllData();
  }

  Future<FollowUpSavedFilter> saveFollowUpFilterPreset({
    required String name,
    required FollowUpFilterState filter,
  }) async {
    final saved = await repository.saveFollowUpFilter(
      name: name,
      filter: filter,
    );
    _followUpSavedFilters = await repository.getFollowUpSavedFilters();
    notifyListeners();
    return saved;
  }

  Future<void> deleteFollowUpFilterPreset(String id) async {
    await repository.deleteFollowUpSavedFilter(id);
    _followUpSavedFilters = await repository.getFollowUpSavedFilters();
    notifyListeners();
  }

  Future<void> recordFollowUpSearchQuery(String query) async {
    await repository.recordFollowUpSearch(query);
    _followUpRecentSearches = await repository.getFollowUpRecentSearches();
    notifyListeners();
  }

  Future<void> clearFollowUpRecentSearches() async {
    await repository.clearFollowUpRecentSearches();
    _followUpRecentSearches = const [];
    notifyListeners();
  }

  Future<List<FollowUpNoteModel>> getLinkedFollowUpNotes({
    required FollowUpLinkTargetType targetType,
    required String targetId,
  }) {
    return repository.getFollowUpNotesForTarget(
      targetType: targetType,
      targetId: targetId,
    );
  }

  String formatNoteShortDate(DateTime date) => DateFormatter.toUiDate(date);

  // ==================== FIREBASE AI SCAN HELPERS ====================

  Future<AiScanEntitlement> getAiScanEntitlement() {
    return aiScanService.checkEntitlement();
  }

  Future<bool> hasAiScanConsent() {
    return aiScanService.hasUserConsent();
  }

  Future<void> setAiScanConsent(bool accepted) async {
    await aiScanService.setUserConsent(accepted);
    notifyListeners();
  }

  Future<bool> isAiScanLocalOverrideEnabled() {
    return aiScanService.isLocalOverrideEnabled();
  }

  Future<void> setAiScanLocalOverride(bool enabled) async {
    await aiScanService.setLocalOverrideEnabled(enabled);
    notifyListeners();
  }

  // ==================== ONBOARDING BULK PERMISSIONS (Rapor 3 Böl. 3.2) ====================

  Future<void> saveBulkOnboardingPermissions({
    bool aiConsent = true,
    bool mediaConsent = true,
    bool notificationConsent = true,
  }) async {
    await aiScanService.setUserConsent(aiConsent);
    await repository.setSetting(
      'onboarding_media_permission',
      mediaConsent ? '1' : '0',
    );
    await repository.setSetting(
      'onboarding_notification_permission',
      notificationConsent ? '1' : '0',
    );
    await repository.setSetting('onboarding_bulk_permissions_done', '1');
    if (notificationConsent) {
      try {
        await notificationService.requestPermissions();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<bool> isBulkOnboardingPermissionsDone() async {
    final val = await repository.getSetting('onboarding_bulk_permissions_done');
    return val == '1';
  }

  // ==================== QUICK NOTE (Rapor 3 Böl. 2) ====================

  Future<FollowUpNoteModel> saveQuickNote({
    String? existingId,
    required String ataChapter,
    String registration = '',
    required String subtitle,
    required String noteText,
  }) async {
    FollowUpNoteModel? existing;
    if (existingId != null) {
      for (final n in _followUpNotes) {
        if (n.id == existingId) {
          existing = n;
          break;
        }
      }
    }
    return saveFollowUpNote(
      existingId: existingId,
      title: subtitle.trim(),
      type: FollowUpNoteType.info,
      status: FollowUpStatus.open,
      faultMessage: '',
      ataChapter: ataChapter.trim(),
      aircraftType: '',
      registration: registration.trim().toUpperCase(),
      station: '',
      occurredDate: existing?.occurredDate ?? DateTime.now(),
      symptom: '',
      cause: '',
      solution: noteText.trim(),
      references: const [],
      parts: const [],
      tags: const ['Hızlı Not'],
      photoPaths: const [],
      links: const [],
      followUpDate: null,
      pinned: existing?.pinned ?? false,
    );
  }

  bool isSimpleQuickNote(FollowUpNoteModel note) {
    if (note.tags.any((t) => t.toLowerCase() == 'hızlı not')) return true;
    return note.type != FollowUpNoteType.fault &&
        note.faultMessages.isEmpty &&
        note.aircraftType.trim().isEmpty &&
        note.registration.trim().isEmpty &&
        note.references.isEmpty &&
        note.parts.isEmpty;
  }

  List<FollowUpGroupFolder> getQuickNotesGroupedByChapter({
    List<FollowUpNoteModel>? sourceNotes,
  }) {
    final notes = (sourceNotes ?? _followUpNotes)
        .where(isSimpleQuickNote)
        .toList();
    if (notes.isEmpty) return const [];

    final ataTitles = {
      for (final c in _ataChapters) c.ataCode.padLeft(2, '0'): c.title,
    };
    final map = <String, List<FollowUpNoteModel>>{};
    for (final n in notes) {
      final code = n.ataBaseCode.isEmpty
          ? 'GENEL'
          : n.ataBaseCode.padLeft(2, '0');
      map.putIfAbsent(code, () => []).add(n);
    }

    final keys = map.keys.toList()
      ..sort((a, b) {
        if (a == 'GENEL') return 1;
        if (b == 'GENEL') return -1;
        return a.compareTo(b);
      });

    return [
      for (final k in keys)
        FollowUpGroupFolder(
          key: k,
          title: k == 'GENEL'
              ? (strings.isTr ? 'Genel Hızlı Notlar' : 'General Quick Notes')
              : 'ATA $k${ataTitles.containsKey(k) ? " - ${ataTitles[k]}" : ""}',
          notes: map[k]!,
        ),
    ];
  }

  // ==================== EXCEL BULK IMPORT (Rapor 3 Böl. 1) ====================

  /// Faz A (Experience doğrudan aktarımı) + Faz B (Logbook akıllı eşleştirme adayları üretimi).
  Future<ExcelImportSummary> importExcelToExperienceAndMatchLogbook(
    Uint8List excelBytes,
  ) async {
    final parsedRows = await Isolate.run(
      () => ExcelImportService.parseExcelBytes(excelBytes),
    );
    if (parsedRows.isEmpty) {
      return const ExcelImportSummary(
        rows: [],
        importedExperienceItems: [],
        rowsWithMissingFields: [],
        logbookMatches: [],
      );
    }

    final createdItems = <ExperienceItemModel>[];
    final missingRows = <ExcelImportedRow>[];
    final logbookMatches = <ExcelRowImportMatch>[];

    for (final row in parsedRows) {
      if (row.hasMissingFields) {
        missingRows.add(row);
      }

      // Faz B eşleşmesini de kontrol et ki satırda ATA yoksa eşleşen katalog işinden ATA alabilelim
      final candidates = ExcelImportService.findCatalogMatchesForRow(
        row: row,
        catalogTasks: _allTasksWithStatus,
      );

      final effectiveAta = row.ataCode.trim().isNotEmpty
          ? row.ataCode.trim().padLeft(2, '0')
          : (candidates.isNotEmpty
              ? candidates.first.taskWithStatus.chapter.ataNo.padLeft(2, '0')
              : '05');

      String supervisorId = '';
      if (row.supervisor.trim().isNotEmpty) {
        final sup = await repository.getOrCreateValidSupervisor(
          row.supervisor.trim(),
        );
        supervisorId = sup?.id ?? '';
      }

      final createdExp = await repository.addExperienceItem(
        ataCode: effectiveAta,
        description: row.taskDescription.trim().isNotEmpty
            ? row.taskDescription.trim()
            : 'Imported Excel Row #${row.rowNumber}',
        tarih: row.parsedDate ?? DateTime.now(),
        acModel: row.acType.trim().toUpperCase(),
        acReg: row.registration.trim().toUpperCase(),
        location: row.location.trim().toUpperCase(),
        refNo: row.recordRef.trim(),
        durationHours: row.durationHours,
        supervisorId: supervisorId,
        notes: '',
        source: ExperienceSource.manual,
        photoPaths: const [],
      );

      createdItems.add(createdExp);
      logbookMatches.add(
        ExcelRowImportMatch(
          row: row.copyWith(ataCode: effectiveAta),
          createdExperienceItem: createdExp,
          candidates: candidates,
        ),
      );
    }

    await refreshAllData();

    return ExcelImportSummary(
      rows: parsedRows,
      importedExperienceItems: createdItems,
      rowsWithMissingFields: missingRows,
      logbookMatches: logbookMatches,
    );
  }

  /// Faz B: Kullanıcının onayladığı Excel-Logbook eşleşmelerini Logbook'a yazar.
  Future<int> applyApprovedExcelLogbookMatches(
    List<ExcelRowImportMatch> matches,
  ) async {
    final logbook = _activeLogbook;
    if (logbook == null) return 0;

    var writtenCount = 0;
    for (final m in matches) {
      if (m.decision != ExcelMatchDecision.approved) continue;
      final selectedTask = m.selectedTask;
      if (selectedTask == null) continue;

      final row = m.row;
      String supervisorId = '';
      if (row.supervisor.trim().isNotEmpty) {
        final sup = await repository.getOrCreateValidSupervisor(
          row.supervisor.trim(),
        );
        supervisorId = sup?.id ?? '';
      }

      await repository.addEntry(
        logbookId: logbook.id,
        taskId: selectedTask.task.id,
        tarih: row.parsedDate ?? DateTime.now(),
        location: row.location.trim().toUpperCase(),
        acType: row.acType.trim().toUpperCase(),
        registration: row.registration.trim().toUpperCase(),
        kayitRef: row.recordRef.trim(),
        supervisorId: supervisorId,
        bakimTipi: row.maintenanceType.trim().isEmpty
            ? 'Line'
            : row.maintenanceType.trim(),
        sureSaat: row.durationHours,
        makeActive: true,
        photoPaths: const [],
      );
      writtenCount++;
    }

    if (writtenCount > 0) {
      await refreshAllData();
    }
    return writtenCount;
  }
}

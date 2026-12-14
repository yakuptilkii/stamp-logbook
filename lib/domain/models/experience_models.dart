import 'dart:convert';
import 'logbook_models.dart';

enum PhotoOwnerType {
  entry('entry'),
  extraTask('extra_task'),
  experienceItem('experience_item'),
  followUpNote('followup_note');

  final String dbKey;
  const PhotoOwnerType(this.dbKey);

  static PhotoOwnerType fromKey(String key) {
    return PhotoOwnerType.values.firstWhere(
      (e) => e.dbKey == key,
      orElse: () => PhotoOwnerType.entry,
    );
  }
}

class PhotoModel {
  final String id;
  final PhotoOwnerType ownerType;
  final String ownerId;
  final String path;
  final int sira;
  final bool fromScan;

  const PhotoModel({
    required this.id,
    required this.ownerType,
    required this.ownerId,
    required this.path,
    required this.sira,
    this.fromScan = false,
  });

  String get dosyaYolu => path;

  factory PhotoModel.fromMap(Map<String, dynamic> map) {
    return PhotoModel(
      id: map['id'] as String,
      ownerType: PhotoOwnerType.fromKey(map['owner_type'] as String),
      ownerId: map['owner_id'] as String,
      path: map['path'] as String,
      sira: (map['sira'] as int?) ?? 1,
      fromScan: map['from_scan'] == 1 || map['from_scan'] == true,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'owner_type': ownerType.dbKey,
        'owner_id': ownerId,
        'path': path,
        'sira': sira,
        'from_scan': fromScan ? 1 : 0,
      };

  EntryPhotoModel toEntryPhotoModel() {
    return EntryPhotoModel(
      id: id,
      entryId: ownerType == PhotoOwnerType.entry ? ownerId : null,
      extraTaskId: ownerType == PhotoOwnerType.extraTask ? ownerId : null,
      dosyaYolu: path,
      sira: sira,
    );
  }
}

class AtaChapterModel {
  final String ataNo;
  final String ad;

  const AtaChapterModel({
    required this.ataNo,
    required this.ad,
  });

  String get code => ataNo;
  String get ataCode => ataNo;
  String get name => ad;
  String get title => ad;
  String get displayLabel => '$ataNo · $ad';

  factory AtaChapterModel.fromMap(Map<String, dynamic> map) {
    return AtaChapterModel(
      ataNo: (map['ata_no'] as String).padLeft(2, '0'),
      ad: map['ad'] as String,
    );
  }

  Map<String, dynamic> toMap() => {
        'ata_no': ataNo,
        'ad': ad,
      };
}

enum ExperienceSource {
  manual('manual'),
  scan('scan'),
  logbook('logbook');

  final String dbKey;
  const ExperienceSource(this.dbKey);

  static ExperienceSource fromKey(String? key) {
    return ExperienceSource.values.firstWhere(
      (e) => e.dbKey == key,
      orElse: () => ExperienceSource.manual,
    );
  }
}

enum ExperienceSortOrder {
  dateDesc('date_desc'),
  dateAsc('date_asc'),
  ataAsc('chapter');

  final String key;
  const ExperienceSortOrder(this.key);

  static ExperienceSortOrder fromKey(String? key) {
    return ExperienceSortOrder.values.firstWhere(
      (e) => e.key == key,
      orElse: () => ExperienceSortOrder.dateDesc,
    );
  }
}

enum ExperienceExcelSortMode {
  byChapter,
  byDate,
}

typedef ExperienceExcelSortOrder = ExperienceExcelSortMode;

typedef DeletedExperienceSnapshot = ExperienceItemModel;

class ExperienceItemModel {
  final String id;
  final String ataChapter; // 2-digit ATA e.g. '32'
  final String description;
  final DateTime date;
  final String acType;
  final String registration;
  final String supervisorId;
  final String? supervisorName;
  final String location;
  final String recordRef;
  final double? durationHours;
  final String maintenanceType;
  final String note;
  final ExperienceSource source;
  final String? logbookEntryId;
  final String? logbookExtraId;
  final Map<String, double> scanFields;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<PhotoModel> photos;

  const ExperienceItemModel({
    required this.id,
    required this.ataChapter,
    required this.description,
    required this.date,
    this.acType = '',
    this.registration = '',
    this.supervisorId = '',
    this.supervisorName,
    this.location = '',
    this.recordRef = '',
    this.durationHours,
    this.maintenanceType = '',
    this.note = '',
    this.source = ExperienceSource.manual,
    this.logbookEntryId,
    this.logbookExtraId,
    this.scanFields = const {},
    required this.createdAt,
    required this.updatedAt,
    this.photos = const [],
  });

  String get ataCode => ataChapter;
  DateTime get tarih => date;
  String get acModel => acType;
  String get acReg => registration;
  String get refNo => recordRef;
  String get notes => note;
  String? get linkedEntryId => logbookEntryId ?? logbookExtraId;

  /// Section 5.2:
  /// "Önerilen alanları (Uçak modeli, Uçak tescili, Onaylayıcı) boş olan item'lar listede küçük bir 'Eksik' rozetiyle görünür"
  bool get isMissingRecommendedFields {
    return acType.trim().isEmpty ||
        registration.trim().isEmpty ||
        supervisorId.trim().isEmpty;
  }

  bool get isIncomplete => isMissingRecommendedFields;

  bool get isFromLogbook => source == ExperienceSource.logbook;

  ExperienceItemModel copyWith({
    String? id,
    String? ataChapter,
    String? ataCode,
    String? description,
    DateTime? date,
    DateTime? tarih,
    String? acType,
    String? acModel,
    String? registration,
    String? acReg,
    String? supervisorId,
    String? supervisorName,
    String? location,
    String? recordRef,
    String? refNo,
    double? durationHours,
    bool clearDuration = false,
    bool clearDurationHours = false,
    String? maintenanceType,
    String? note,
    String? notes,
    ExperienceSource? source,
    String? logbookEntryId,
    String? logbookExtraId,
    Map<String, double>? scanFields,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<PhotoModel>? photos,
  }) {
    final shouldClearDur = clearDuration || clearDurationHours;
    return ExperienceItemModel(
      id: id ?? this.id,
      ataChapter: ataChapter ?? ataCode ?? this.ataChapter,
      description: description ?? this.description,
      date: date ?? tarih ?? this.date,
      acType: acType ?? acModel ?? this.acType,
      registration: registration ?? acReg ?? this.registration,
      supervisorId: supervisorId ?? this.supervisorId,
      supervisorName: supervisorName ?? this.supervisorName,
      location: location ?? this.location,
      recordRef: recordRef ?? refNo ?? this.recordRef,
      durationHours:
          shouldClearDur ? null : (durationHours ?? this.durationHours),
      maintenanceType: maintenanceType ?? this.maintenanceType,
      note: note ?? notes ?? this.note,
      source: source ?? this.source,
      logbookEntryId: logbookEntryId ?? this.logbookEntryId,
      logbookExtraId: logbookExtraId ?? this.logbookExtraId,
      scanFields: scanFields ?? this.scanFields,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      photos: photos ?? this.photos,
    );
  }

  factory ExperienceItemModel.fromMap(
    Map<String, dynamic> map, {
    List<PhotoModel> photos = const [],
  }) {
    final rawScan = (map['scan_fields'] as String?) ?? '';
    Map<String, double> parsedScan = const {};
    if (rawScan.isNotEmpty) {
      try {
        final decoded = json.decode(rawScan) as Map<String, dynamic>;
        parsedScan = decoded.map(
          (k, v) => MapEntry(k, (v as num).toDouble()),
        );
      } catch (_) {
        parsedScan = const {};
      }
    }

    final rawDur = map['duration_h'] ?? map['duration_hours'];
    final double? durationVal = rawDur is num ? rawDur.toDouble() : null;

    final rawAta =
        (map['ata_chapter'] ?? map['ata_code'] ?? '00') as String;
    final rawDate = (map['date'] ?? map['tarih']) as String;
    final rawAc = (map['ac_type'] ?? map['ac_model'] ?? '') as String;
    final rawReg = (map['registration'] ?? map['ac_reg'] ?? '') as String;
    final rawRef = (map['record_ref'] ?? map['ref_no'] ?? '') as String;
    final rawNote = (map['note'] ?? map['notes'] ?? '') as String;
    final rawMaintType =
        (map['maintenance_type'] ?? map['bakim_tipi'] ?? '') as String;
    final rawLinkedEntry =
        (map['logbook_entry_id'] ?? map['linked_entry_id']) as String?;

    return ExperienceItemModel(
      id: map['id'] as String,
      ataChapter: rawAta.padLeft(2, '0'),
      description: map['description'] as String,
      date: DateTime.parse(rawDate),
      acType: rawAc,
      registration: rawReg.toUpperCase(),
      supervisorId: (map['supervisor_id'] as String?) ?? '',
      supervisorName: map['supervisor_name'] as String?,
      location: ((map['location'] as String?) ?? '').toUpperCase(),
      recordRef: rawRef,
      durationHours: durationVal,
      maintenanceType: rawMaintType,
      note: rawNote,
      source: ExperienceSource.fromKey(map['source'] as String?),
      logbookEntryId: rawLinkedEntry,
      logbookExtraId: map['logbook_extra_id'] as String?,
      scanFields: parsedScan,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      photos: photos,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'ata_chapter': ataChapter.trim().padLeft(2, '0'),
        'description': description.trim(),
        'date': DateTime(date.year, date.month, date.day).toIso8601String(),
        'ac_type': acType.trim(),
        'registration': registration.trim().toUpperCase(),
        'supervisor_id': supervisorId.trim(),
        'location': location.trim().toUpperCase(),
        'record_ref': recordRef.trim(),
        'duration_h': durationHours,
        'maintenance_type': maintenanceType.trim(),
        'note': note.trim(),
        'source': source.dbKey,
        'logbook_entry_id': logbookEntryId,
        'logbook_extra_id': logbookExtraId,
        'scan_fields': scanFields.isEmpty ? '' : json.encode(scanFields),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}

class ExperienceFilterState {
  final String searchQuery;
  final Set<String> acTypes;
  final Set<String> registrations;
  final Set<String> supervisorIds;
  final Set<String> ataChapters;
  final Set<String> locations;
  final String? dateRangePreset;
  final DateTime? customStartDate;
  final DateTime? customEndDate;
  final bool? hasPhotosFilter;
  final bool onlyIncomplete;
  final ExperienceSource? sourceFilter;
  final Set<ExperienceSource> sources;
  final String sortBy;

  const ExperienceFilterState({
    this.searchQuery = '',
    Set<String>? acTypes,
    Set<String>? acModels,
    Set<String>? registrations,
    Set<String>? acRegs,
    this.supervisorIds = const {},
    Set<String>? ataChapters,
    Set<String>? ataCodes,
    this.locations = const {},
    this.dateRangePreset,
    DateTime? customStartDate,
    DateTime? startDate,
    DateTime? customEndDate,
    DateTime? endDate,
    bool? hasPhotosFilter,
    bool? hasPhotos,
    this.onlyIncomplete = false,
    this.sourceFilter,
    this.sources = const {},
    String? sortBy,
    ExperienceSortOrder? sortOrder,
  })  : acTypes = acTypes ?? acModels ?? const {},
        registrations = registrations ?? acRegs ?? const {},
        ataChapters = ataChapters ?? ataCodes ?? const {},
        customStartDate = customStartDate ?? startDate,
        customEndDate = customEndDate ?? endDate,
        hasPhotosFilter = hasPhotosFilter ?? hasPhotos,
        sortBy = sortBy ??
            (sortOrder == ExperienceSortOrder.dateAsc
                ? 'date_asc'
                : (sortOrder == ExperienceSortOrder.ataAsc
                    ? 'chapter'
                    : 'date_desc'));

  Set<String> get ataCodes => ataChapters;
  Set<String> get acModels => acTypes;
  Set<String> get acRegs => registrations;
  DateTime? get startDate => customStartDate;
  DateTime? get endDate => customEndDate;
  bool? get hasPhotos => hasPhotosFilter;
  ExperienceSortOrder get sortOrder => ExperienceSortOrder.fromKey(sortBy);

  bool get hasAnyActiveFilter =>
      searchQuery.trim().isNotEmpty ||
      acTypes.isNotEmpty ||
      registrations.isNotEmpty ||
      supervisorIds.isNotEmpty ||
      ataChapters.isNotEmpty ||
      locations.isNotEmpty ||
      dateRangePreset != null ||
      customStartDate != null ||
      customEndDate != null ||
      hasPhotosFilter != null ||
      onlyIncomplete ||
      sourceFilter != null ||
      sources.isNotEmpty;

  ExperienceFilterState copyWith({
    String? searchQuery,
    Set<String>? acTypes,
    Set<String>? acModels,
    Set<String>? registrations,
    Set<String>? acRegs,
    Set<String>? supervisorIds,
    Set<String>? ataChapters,
    Set<String>? ataCodes,
    Set<String>? locations,
    String? dateRangePreset,
    bool clearDatePreset = false,
    DateTime? customStartDate,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? customEndDate,
    DateTime? endDate,
    bool clearEndDate = false,
    bool? hasPhotosFilter,
    bool? hasPhotos,
    bool clearPhotosFilter = false,
    bool clearHasPhotos = false,
    bool? onlyIncomplete,
    ExperienceSource? sourceFilter,
    Set<ExperienceSource>? sources,
    bool clearSourceFilter = false,
    String? sortBy,
    ExperienceSortOrder? sortOrder,
  }) {
    final clrStart = clearDatePreset || clearStartDate;
    final clrEnd = clearDatePreset || clearEndDate;
    final clrPhotos = clearPhotosFilter || clearHasPhotos;
    return ExperienceFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      acTypes: acTypes ?? acModels ?? this.acTypes,
      registrations: registrations ?? acRegs ?? this.registrations,
      supervisorIds: supervisorIds ?? this.supervisorIds,
      ataChapters: ataChapters ?? ataCodes ?? this.ataChapters,
      locations: locations ?? this.locations,
      dateRangePreset:
          clearDatePreset ? null : (dateRangePreset ?? this.dateRangePreset),
      customStartDate:
          clrStart ? null : (customStartDate ?? startDate ?? this.customStartDate),
      customEndDate:
          clrEnd ? null : (customEndDate ?? endDate ?? this.customEndDate),
      hasPhotosFilter:
          clrPhotos ? null : (hasPhotosFilter ?? hasPhotos ?? this.hasPhotosFilter),
      onlyIncomplete: onlyIncomplete ?? this.onlyIncomplete,
      sourceFilter:
          clearSourceFilter ? null : (sourceFilter ?? this.sourceFilter),
      sources: sources ?? this.sources,
      sortBy: sortBy ?? (sortOrder?.key ?? this.sortBy),
    );
  }
}

class ExperienceOverviewStats {
  final int totalItems;
  final int activeChaptersCount;
  final int addedThisMonth;
  final String? topChapterAta;
  final int topChapterCount;
  final Map<String, int> countsByAta;

  const ExperienceOverviewStats({
    required this.totalItems,
    int? activeChaptersCount,
    int? filledChaptersCount,
    int? addedThisMonth,
    int? addedThisMonthCount,
    String? topChapterAta,
    String? topAtaCode,
    int? topChapterCount,
    int? topAtaCount,
    Map<String, int>? countsByAta,
    Map<String, int>? countsByAtaCode,
  })  : activeChaptersCount =
            activeChaptersCount ?? filledChaptersCount ?? 0,
        addedThisMonth = addedThisMonth ?? addedThisMonthCount ?? 0,
        topChapterAta = topChapterAta ?? topAtaCode,
        topChapterCount = topChapterCount ?? topAtaCount ?? 0,
        countsByAta = countsByAta ?? countsByAtaCode ?? const {};

  int get filledChaptersCount => activeChaptersCount;
  int get addedThisMonthCount => addedThisMonth;
  String? get topAtaCode => topChapterAta;
  int get topAtaCount => topChapterCount;
  Map<String, int> get countsByAtaCode => countsByAta;
}

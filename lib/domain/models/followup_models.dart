import 'dart:convert';
import 'logbook_models.dart';

enum FollowUpNoteType {
  fault('fault'),
  tip('tip'),
  procedure('procedure'),
  info('info');

  final String code;
  const FollowUpNoteType(this.code);

  static FollowUpNoteType fromCode(String? code) {
    final norm = (code ?? '').trim().toLowerCase();
    for (final v in FollowUpNoteType.values) {
      if (v.code == norm) return v;
    }
    return FollowUpNoteType.fault;
  }

  String label({required bool isTr}) => switch (this) {
        FollowUpNoteType.fault => isTr ? 'Arıza' : 'Fault',
        FollowUpNoteType.tip => isTr ? 'İpucu' : 'Tip',
        FollowUpNoteType.procedure => isTr ? 'Prosedür' : 'Procedure',
        FollowUpNoteType.info => isTr ? 'Bilgi' : 'Info',
      };
}

enum FollowUpStatus {
  open('open'),
  watching('watching'),
  resolved('resolved');

  final String code;
  const FollowUpStatus(this.code);

  static FollowUpStatus fromCode(String? code) {
    final norm = (code ?? '').trim().toLowerCase();
    for (final v in FollowUpStatus.values) {
      if (v.code == norm) return v;
    }
    return FollowUpStatus.open;
  }

  FollowUpStatus nextInCycle() => switch (this) {
        FollowUpStatus.open => FollowUpStatus.watching,
        FollowUpStatus.watching => FollowUpStatus.resolved,
        FollowUpStatus.resolved => FollowUpStatus.open,
      };

  String label({required bool isTr}) => switch (this) {
        FollowUpStatus.open => isTr ? 'Açık' : 'Open',
        FollowUpStatus.watching => isTr ? 'İzleniyor' : 'Watching',
        FollowUpStatus.resolved => isTr ? 'Çözüldü' : 'Resolved',
      };
}

enum FollowUpReferenceType {
  amm('AMM'),
  tsm('TSM'),
  ipc('IPC'),
  sb('SB'),
  mel('MEL');

  final String code;
  const FollowUpReferenceType(this.code);

  String get label => code;

  static FollowUpReferenceType fromCode(String? raw) {
    final norm = (raw ?? '').trim().toUpperCase();
    for (final v in FollowUpReferenceType.values) {
      if (v.code == norm) return v;
    }
    return FollowUpReferenceType.amm;
  }
}

class FollowUpReferenceItem {
  final FollowUpReferenceType type;
  final String code;

  const FollowUpReferenceItem({
    required this.type,
    String? code,
    String? number,
  }) : code = code ?? number ?? '';

  String get number => code;
  String get display => '${type.code} $code'.trim();
  String get displayLabel => display;

  Map<String, dynamic> toMap() => {
        'type': type.code,
        'code': code,
        'number': code,
      };

  factory FollowUpReferenceItem.fromMap(Map<String, dynamic> map) {
    final rawCode = (map['code'] ?? map['number'] ?? '').toString().trim();
    return FollowUpReferenceItem(
      type: FollowUpReferenceType.fromCode(map['type'] as String?),
      code: rawCode,
    );
  }

  static List<FollowUpReferenceItem> decodeList(String? jsonStr) {
    if (jsonStr == null || jsonStr.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(jsonStr) as List<dynamic>;
      return [
        for (final e in list)
          if (e is Map)
            FollowUpReferenceItem.fromMap(Map<String, dynamic>.from(e))
          else if (e is String && e.trim().isNotEmpty)
            _parseLegacyString(e.trim()),
      ];
    } catch (_) {
      return const [];
    }
  }

  static FollowUpReferenceItem _parseLegacyString(String s) {
    final parts = s.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      final t = FollowUpReferenceType.fromCode(parts.first);
      return FollowUpReferenceItem(type: t, code: parts.sublist(1).join(' '));
    }
    return FollowUpReferenceItem(type: FollowUpReferenceType.amm, code: s);
  }

  static String encodeList(List<FollowUpReferenceItem> items) {
    return jsonEncode([
      for (final i in items)
        if (i.code.trim().isNotEmpty) i.toMap(),
    ]);
  }
}

enum FollowUpPartAction {
  removed('removed'),
  installed('installed'),
  swapped('swapped');

  final String code;
  const FollowUpPartAction(this.code);

  static FollowUpPartAction fromCode(String? code) {
    final norm = (code ?? '').trim().toLowerCase();
    for (final v in FollowUpPartAction.values) {
      if (v.code == norm) return v;
    }
    return FollowUpPartAction.removed;
  }

  String label({required bool isTr}) => switch (this) {
        FollowUpPartAction.removed => isTr ? 'Sökülen' : 'Removed',
        FollowUpPartAction.installed => isTr ? 'Takılan' : 'Installed',
        FollowUpPartAction.swapped => isTr ? 'Sök-Tak' : 'Swapped',
      };
}

class FollowUpPartItem {
  final String pn;
  final String snOff;
  final String snOn;
  final FollowUpPartAction action;

  const FollowUpPartItem({
    this.pn = '',
    this.snOff = '',
    this.snOn = '',
    this.action = FollowUpPartAction.removed,
  });

  String get display {
    final parts = <String>[];
    if (pn.trim().isNotEmpty) parts.add('P/N $pn');
    if (snOff.trim().isNotEmpty) parts.add('S/N OFF $snOff');
    if (snOn.trim().isNotEmpty) parts.add('S/N ON $snOn');
    return parts.join(' · ');
  }

  Map<String, dynamic> toMap() => {
        'pn': pn.trim(),
        'sn_off': snOff.trim(),
        'sn_on': snOn.trim(),
        'action': action.code,
      };

  factory FollowUpPartItem.fromMap(Map<String, dynamic> map) {
    return FollowUpPartItem(
      pn: (map['pn'] ?? '').toString().trim(),
      snOff: (map['sn_off'] ?? map['snOff'] ?? '').toString().trim(),
      snOn: (map['sn_on'] ?? map['snOn'] ?? '').toString().trim(),
      action: FollowUpPartAction.fromCode(map['action'] as String?),
    );
  }

  static List<FollowUpPartItem> decodeList(String? jsonStr) {
    if (jsonStr == null || jsonStr.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(jsonStr) as List<dynamic>;
      return [
        for (final e in list)
          if (e is Map) FollowUpPartItem.fromMap(Map<String, dynamic>.from(e)),
      ];
    } catch (_) {
      return const [];
    }
  }

  static String encodeList(List<FollowUpPartItem> items) {
    return jsonEncode([
      for (final i in items)
        if (i.pn.trim().isNotEmpty ||
            i.snOff.trim().isNotEmpty ||
            i.snOn.trim().isNotEmpty)
          i.toMap(),
    ]);
  }
}

class FollowUpTimelineEvent {
  final String id;
  final String noteId;
  final DateTime date;
  final String message;
  final FollowUpStatus? statusChange;

  FollowUpTimelineEvent({
    required this.id,
    required this.noteId,
    DateTime? date,
    DateTime? createdAt,
    String? message,
    String? text,
    this.statusChange,
  })  : date = date ?? createdAt ?? DateTime.now(),
        message = message ?? text ?? '';

  DateTime get createdAt => date;
  String get text => message;

  Map<String, dynamic> toMap() => {
        'id': id,
        'note_id': noteId,
        'date': date.toIso8601String(),
        'message': message,
        'status_after': statusChange?.code,
      };

  factory FollowUpTimelineEvent.fromMap(Map<String, dynamic> map) {
    final rawDate = (map['date'] ?? map['created_at']) as String?;
    final rawStatus =
        (map['status_after'] ?? map['status_change'] ?? map['new_status'])
            as String?;
    return FollowUpTimelineEvent(
      id: (map['id'] ?? '').toString(),
      noteId: (map['note_id'] ?? '').toString(),
      date: rawDate != null
          ? (DateTime.tryParse(rawDate) ?? DateTime.now())
          : DateTime.now(),
      message: (map['message'] ?? map['text'] ?? '').toString(),
      statusChange:
          rawStatus != null && rawStatus.trim().isNotEmpty
              ? FollowUpStatus.fromCode(rawStatus)
              : null,
    );
  }
}

enum FollowUpLinkTargetType {
  logbookEntry('logbook_entry'),
  extraTask('extra_task'),
  experienceItem('experience_item');

  final String code;
  const FollowUpLinkTargetType(this.code);

  static FollowUpLinkTargetType fromCode(String? code) {
    final norm = (code ?? '').trim().toLowerCase();
    for (final v in FollowUpLinkTargetType.values) {
      if (v.code == norm) return v;
    }
    return FollowUpLinkTargetType.experienceItem;
  }

  String label({required bool isTr}) => switch (this) {
        FollowUpLinkTargetType.logbookEntry =>
          isTr ? 'Logbook Görevi' : 'Logbook Entry',
        FollowUpLinkTargetType.extraTask =>
          isTr ? 'Logbook Ek İş' : 'Extra Task',
        FollowUpLinkTargetType.experienceItem =>
          isTr ? 'Experience Kaydı' : 'Experience Item',
      };
}

class FollowUpRecordLink {
  final String id;
  final String noteId;
  final FollowUpLinkTargetType targetType;
  final String targetId;
  final String targetLabel;

  const FollowUpRecordLink({
    this.id = '',
    this.noteId = '',
    required this.targetType,
    required this.targetId,
    this.targetLabel = '',
  });

  FollowUpRecordLink copyWith({
    String? id,
    String? noteId,
    FollowUpLinkTargetType? targetType,
    String? targetId,
    String? targetLabel,
  }) {
    return FollowUpRecordLink(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      targetLabel: targetLabel ?? this.targetLabel,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'note_id': noteId,
        'target_type': targetType.code,
        'target_id': targetId,
        'target_label': targetLabel,
      };

  factory FollowUpRecordLink.fromMap(Map<String, dynamic> map) {
    return FollowUpRecordLink(
      id: (map['id'] ?? '').toString(),
      noteId: (map['note_id'] ?? '').toString(),
      targetType: FollowUpLinkTargetType.fromCode(
        map['target_type'] as String?,
      ),
      targetId: (map['target_id'] ?? '').toString(),
      targetLabel: (map['target_label'] ?? '').toString(),
    );
  }
}

class FollowUpNoteModel {
  final String id;
  final String title;
  final FollowUpNoteType noteType;
  final FollowUpStatus status;
  final DateTime date;
  final String ataChapter;
  final String acType;
  final String registration;
  final String station;
  final List<String> faultMessages;
  final String symptom;
  final String cause;
  final String solution;
  final List<FollowUpReferenceItem> references;
  final List<FollowUpPartItem> parts;
  final List<String> tags;
  final DateTime? followUpDate;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<EntryPhotoModel> photos;
  final List<FollowUpTimelineEvent> timeline;
  final List<FollowUpRecordLink> links;

  FollowUpNoteModel({
    required this.id,
    required this.title,
    FollowUpNoteType? noteType,
    FollowUpNoteType? type,
    this.status = FollowUpStatus.open,
    DateTime? date,
    DateTime? occurredDate,
    this.ataChapter = '',
    String? acType,
    String? aircraftType,
    this.registration = '',
    this.station = '',
    List<String>? faultMessages,
    String? faultMessage,
    this.symptom = '',
    this.cause = '',
    this.solution = '',
    this.references = const [],
    this.parts = const [],
    this.tags = const [],
    this.followUpDate,
    bool? isPinned,
    bool? pinned,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.photos = const [],
    this.timeline = const [],
    this.links = const [],
  })  : noteType = noteType ?? type ?? FollowUpNoteType.fault,
        date = date ?? occurredDate ?? DateTime.now(),
        acType = acType ?? aircraftType ?? '',
        faultMessages = faultMessages ??
            _splitFaultMessageString(faultMessage ?? ''),
        isPinned = isPinned ?? pinned ?? false,
        createdAt = createdAt ?? date ?? occurredDate ?? DateTime.now(),
        updatedAt = updatedAt ?? date ?? occurredDate ?? DateTime.now();

  static List<String> _splitFaultMessageString(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const [];
    return trimmed
        .split(RegExp(r'[,;\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  FollowUpNoteType get type => noteType;
  DateTime get occurredDate => date;
  String get aircraftType => acType;
  String get faultMessage =>
      faultMessages.isEmpty ? '' : faultMessages.join(', ');
  bool get pinned => isPinned;
  bool get isDueOrOverdue => isFollowUpDueOrOverdue();

  /// ATA kodunun 2 haneli ana bölümü (örn. "21-51" -> "21")
  String get ataBaseCode {
    final m = RegExp(r'^(\d{2})').firstMatch(ataChapter.trim());
    return m != null ? m.group(1)! : ataChapter.trim();
  }

  /// Çözüm alanının ilk satırı (kart üzerinde doğrudan gösterilir).
  String get solutionFirstLine {
    if (solution.trim().isEmpty) return '';
    return solution.trim().split(RegExp(r'\r?\n')).first.trim();
  }

  bool get hasSolution => solution.trim().isNotEmpty;

  bool get isWatchedOrOpen =>
      noteType == FollowUpNoteType.fault &&
      (status == FollowUpStatus.open || status == FollowUpStatus.watching);

  bool isFollowUpDueOrOverdue([DateTime? now]) {
    if (followUpDate == null) return false;
    if (noteType == FollowUpNoteType.fault &&
        status == FollowUpStatus.resolved) {
      return false;
    }
    final ref = now ?? DateTime.now();
    final todayEnd = DateTime(ref.year, ref.month, ref.day, 23, 59, 59);
    return !followUpDate!.isAfter(todayEnd);
  }

  bool isFollowUpOverdue([DateTime? now]) {
    if (followUpDate == null) return false;
    if (noteType == FollowUpNoteType.fault &&
        status == FollowUpStatus.resolved) {
      return false;
    }
    final ref = now ?? DateTime.now();
    final todayStart = DateTime(ref.year, ref.month, ref.day);
    return followUpDate!.isBefore(todayStart);
  }

  FollowUpNoteModel copyWith({
    String? id,
    String? title,
    FollowUpNoteType? noteType,
    FollowUpNoteType? type,
    FollowUpStatus? status,
    DateTime? date,
    DateTime? occurredDate,
    String? ataChapter,
    String? acType,
    String? aircraftType,
    String? registration,
    String? station,
    List<String>? faultMessages,
    String? faultMessage,
    String? symptom,
    String? cause,
    String? solution,
    List<FollowUpReferenceItem>? references,
    List<FollowUpPartItem>? parts,
    List<String>? tags,
    DateTime? followUpDate,
    bool clearFollowUpDate = false,
    bool? isPinned,
    bool? pinned,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<EntryPhotoModel>? photos,
    List<FollowUpTimelineEvent>? timeline,
    List<FollowUpRecordLink>? links,
  }) {
    return FollowUpNoteModel(
      id: id ?? this.id,
      title: title ?? this.title,
      noteType: noteType ?? type ?? this.noteType,
      status: status ?? this.status,
      date: date ?? occurredDate ?? this.date,
      ataChapter: ataChapter ?? this.ataChapter,
      acType: acType ?? aircraftType ?? this.acType,
      registration: registration ?? this.registration,
      station: station ?? this.station,
      faultMessages: faultMessages ??
          (faultMessage != null
              ? _splitFaultMessageString(faultMessage)
              : this.faultMessages),
      symptom: symptom ?? this.symptom,
      cause: cause ?? this.cause,
      solution: solution ?? this.solution,
      references: references ?? this.references,
      parts: parts ?? this.parts,
      tags: tags ?? this.tags,
      followUpDate:
          clearFollowUpDate ? null : (followUpDate ?? this.followUpDate),
      isPinned: isPinned ?? pinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      photos: photos ?? this.photos,
      timeline: timeline ?? this.timeline,
      links: links ?? this.links,
    );
  }

  factory FollowUpNoteModel.fromMap(
    Map<String, dynamic> map, {
    List<EntryPhotoModel> photos = const [],
    List<FollowUpTimelineEvent> timeline = const [],
    List<FollowUpRecordLink> links = const [],
  }) {
    List<String> decodeStrList(String? raw) {
      if (raw == null || raw.trim().isEmpty) return const [];
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        return [
          for (final e in decoded)
            if (e.toString().trim().isNotEmpty) e.toString().trim(),
        ];
      } catch (_) {
        return _splitFaultMessageString(raw);
      }
    }

    final followUpRaw = map['follow_up_date'] as String?;
    final rawDateStr =
        (map['date'] ?? map['occurred_date'] ?? map['created_at']) as String?;
    final parsedDate = rawDateStr != null
        ? (DateTime.tryParse(rawDateStr) ?? DateTime.now())
        : DateTime.now();

    final faultJsonRaw = map['fault_messages_json'] as String?;
    final faultSingleRaw = map['fault_message'] as String?;
    final parsedFaults = (faultJsonRaw != null && faultJsonRaw.trim().isNotEmpty)
        ? decodeStrList(faultJsonRaw)
        : _splitFaultMessageString(faultSingleRaw ?? '');

    final pinnedVal = map['is_pinned'] ?? map['pinned'];

    return FollowUpNoteModel(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      noteType: FollowUpNoteType.fromCode(
        (map['note_type'] ?? map['type']) as String?,
      ),
      status: FollowUpStatus.fromCode(map['status'] as String?),
      date: parsedDate,
      ataChapter: (map['ata_chapter'] as String?) ?? '',
      acType: ((map['ac_type'] ?? map['aircraft_type']) as String?) ?? '',
      registration: (map['registration'] as String?) ?? '',
      station: (map['station'] as String?) ?? '',
      faultMessages: parsedFaults,
      symptom: (map['symptom'] as String?) ?? '',
      cause: (map['cause'] as String?) ?? '',
      solution: (map['solution'] as String?) ?? '',
      references:
          FollowUpReferenceItem.decodeList(map['references_json'] as String?),
      parts: FollowUpPartItem.decodeList(map['parts_json'] as String?),
      tags: decodeStrList(map['tags_json'] as String?),
      followUpDate: followUpRaw != null && followUpRaw.trim().isNotEmpty
          ? DateTime.tryParse(followUpRaw)
          : null,
      isPinned: pinnedVal == 1 || pinnedVal == true,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          parsedDate,
      updatedAt: DateTime.tryParse((map['updated_at'] ?? '').toString()) ??
          parsedDate,
      photos: photos,
      timeline: timeline,
      links: links,
    );
  }

  Map<String, dynamic> toMap({
    String searchTextNorm = '',
    String searchCodesNorm = '',
  }) =>
      {
        'id': id,
        'title': title,
        'note_type': noteType.code,
        'status': status.code,
        'date': date.toIso8601String(),
        'ata_chapter': ataChapter,
        'ac_type': acType,
        'registration': registration,
        'station': station,
        'fault_messages_json': jsonEncode(faultMessages),
        'symptom': symptom,
        'cause': cause,
        'solution': solution,
        'references_json': FollowUpReferenceItem.encodeList(references),
        'parts_json': FollowUpPartItem.encodeList(parts),
        'tags_json': jsonEncode(tags),
        'follow_up_date': followUpDate?.toIso8601String(),
        'is_pinned': isPinned ? 1 : 0,
        'search_text_norm': searchTextNorm,
        'search_codes_norm': searchCodesNorm,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}

enum FollowUpGroupingMode {
  ata('ata'),
  aircraftType('aircraft_type'),
  registration('registration'),
  tag('tag'),
  month('month');

  static const FollowUpGroupingMode ataChapter = FollowUpGroupingMode.ata;
  static const FollowUpGroupingMode acType = FollowUpGroupingMode.aircraftType;

  final String code;
  const FollowUpGroupingMode(this.code);

  static FollowUpGroupingMode fromCode(String? code) {
    final norm = (code ?? '').trim().toLowerCase();
    if (norm == 'ata_chapter' || norm == 'ata') return FollowUpGroupingMode.ata;
    if (norm == 'ac_type' || norm == 'aircraft_type') {
      return FollowUpGroupingMode.aircraftType;
    }
    for (final v in FollowUpGroupingMode.values) {
      if (v.code == norm) return v;
    }
    return FollowUpGroupingMode.ata;
  }
}

enum FollowUpSortOrder {
  updatedDesc('updated_desc'),
  createdDesc('created_desc'),
  followUpAsc('followup_asc'),
  ataAsc('ata_asc');

  static const FollowUpSortOrder followUpDateAsc = FollowUpSortOrder.followUpAsc;

  final String code;
  const FollowUpSortOrder(this.code);

  static FollowUpSortOrder fromCode(String? code) {
    final norm = (code ?? '').trim().toLowerCase();
    for (final v in FollowUpSortOrder.values) {
      if (v.code == norm) return v;
    }
    return FollowUpSortOrder.updatedDesc;
  }
}

class FollowUpFilterState {
  final Set<String> ataCodes;
  final Set<String> acTypes;
  final Set<String> registrations;
  final Set<String> stations;
  final Set<FollowUpStatus> statuses;
  final Set<FollowUpNoteType> noteTypes;
  final Set<String> tags;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final bool onlyDueFollowUp;
  final bool onlyMissingSolution;
  final FollowUpSortOrder sortOrder;

  const FollowUpFilterState({
    Set<String>? ataCodes,
    Set<String>? ataChapters,
    Set<String>? acTypes,
    Set<String>? aircraftTypes,
    this.registrations = const {},
    this.stations = const {},
    this.statuses = const {},
    Set<FollowUpNoteType>? noteTypes,
    Set<FollowUpNoteType>? types,
    this.tags = const {},
    this.dateFrom,
    this.dateTo,
    this.onlyDueFollowUp = false,
    this.onlyMissingSolution = false,
    this.sortOrder = FollowUpSortOrder.updatedDesc,
  })  : ataCodes = ataCodes ?? ataChapters ?? const {},
        acTypes = acTypes ?? aircraftTypes ?? const {},
        noteTypes = noteTypes ?? types ?? const {};

  Set<String> get ataChapters => ataCodes;
  Set<String> get aircraftTypes => acTypes;
  Set<FollowUpNoteType> get types => noteTypes;

  bool get isEmpty =>
      ataCodes.isEmpty &&
      acTypes.isEmpty &&
      registrations.isEmpty &&
      stations.isEmpty &&
      statuses.isEmpty &&
      noteTypes.isEmpty &&
      tags.isEmpty &&
      dateFrom == null &&
      dateTo == null &&
      !onlyDueFollowUp &&
      !onlyMissingSolution;

  bool get isNotEmpty => !isEmpty;
  bool get hasActiveFilters => isNotEmpty;

  /// Hazır görünüm 1: Açık arızalar
  factory FollowUpFilterState.openFaults() => const FollowUpFilterState(
        noteTypes: {FollowUpNoteType.fault},
        statuses: {FollowUpStatus.open, FollowUpStatus.watching},
      );

  /// Hazır görünüm 2: Takibi gelenler
  factory FollowUpFilterState.dueFollowUps() => const FollowUpFilterState(
        onlyDueFollowUp: true,
      );

  /// Hazır görünüm 3: Çözümü eksik
  factory FollowUpFilterState.missingSolutions() => const FollowUpFilterState(
        noteTypes: {FollowUpNoteType.fault},
        onlyMissingSolution: true,
      );

  factory FollowUpFilterState.missingSolution() =>
      FollowUpFilterState.missingSolutions();

  FollowUpFilterState copyWith({
    Set<String>? ataCodes,
    Set<String>? ataChapters,
    Set<String>? acTypes,
    Set<String>? aircraftTypes,
    Set<String>? registrations,
    Set<String>? stations,
    Set<FollowUpStatus>? statuses,
    Set<FollowUpNoteType>? noteTypes,
    Set<FollowUpNoteType>? types,
    Set<String>? tags,
    DateTime? dateFrom,
    bool clearDateFrom = false,
    DateTime? dateTo,
    bool clearDateTo = false,
    bool? onlyDueFollowUp,
    bool? onlyMissingSolution,
    FollowUpSortOrder? sortOrder,
  }) {
    return FollowUpFilterState(
      ataCodes: ataCodes ?? ataChapters ?? this.ataCodes,
      acTypes: acTypes ?? aircraftTypes ?? this.acTypes,
      registrations: registrations ?? this.registrations,
      stations: stations ?? this.stations,
      statuses: statuses ?? this.statuses,
      noteTypes: noteTypes ?? types ?? this.noteTypes,
      tags: tags ?? this.tags,
      dateFrom: clearDateFrom ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDateTo ? null : (dateTo ?? this.dateTo),
      onlyDueFollowUp: onlyDueFollowUp ?? this.onlyDueFollowUp,
      onlyMissingSolution: onlyMissingSolution ?? this.onlyMissingSolution,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  /// Faz 3: Aynı filtre içinde VEYA (OR), farklı filtreler arasında VE (AND).
  bool matches(FollowUpNoteModel note, {DateTime? now}) {
    if (ataCodes.isNotEmpty) {
      final base = note.ataBaseCode;
      final full = note.ataChapter.trim();
      if (!ataCodes.contains(base) && !ataCodes.contains(full)) {
        return false;
      }
    }
    if (acTypes.isNotEmpty) {
      if (!acTypes.contains(note.acType.trim().toUpperCase()) &&
          !acTypes.contains(note.acType.trim())) {
        return false;
      }
    }
    if (registrations.isNotEmpty) {
      if (!registrations.contains(note.registration.trim().toUpperCase()) &&
          !registrations.contains(note.registration.trim())) {
        return false;
      }
    }
    if (stations.isNotEmpty) {
      if (!stations.contains(note.station.trim().toUpperCase()) &&
          !stations.contains(note.station.trim())) {
        return false;
      }
    }
    if (noteTypes.isNotEmpty) {
      if (!noteTypes.contains(note.noteType)) return false;
    }
    if (statuses.isNotEmpty) {
      if (note.noteType != FollowUpNoteType.fault) return false;
      if (!statuses.contains(note.status)) return false;
    }
    if (tags.isNotEmpty) {
      final noteTagsLower =
          note.tags.map((t) => t.trim().toLowerCase()).toSet();
      final anyTagMatch =
          tags.any((t) => noteTagsLower.contains(t.trim().toLowerCase()));
      if (!anyTagMatch) return false;
    }
    if (dateFrom != null) {
      final start = DateTime(dateFrom!.year, dateFrom!.month, dateFrom!.day);
      if (note.date.isBefore(start)) return false;
    }
    if (dateTo != null) {
      final end =
          DateTime(dateTo!.year, dateTo!.month, dateTo!.day, 23, 59, 59);
      if (note.date.isAfter(end)) return false;
    }
    if (onlyDueFollowUp) {
      if (!note.isFollowUpDueOrOverdue(now)) return false;
    }
    if (onlyMissingSolution) {
      if (note.noteType != FollowUpNoteType.fault || note.hasSolution) {
        return false;
      }
    }
    return true;
  }

  String toJson() => jsonEncode({
        'ata_codes': ataCodes.toList(),
        'ac_types': acTypes.toList(),
        'registrations': registrations.toList(),
        'statuses': statuses.map((s) => s.code).toList(),
        'note_types': noteTypes.map((t) => t.code).toList(),
        'tags': tags.toList(),
        'date_from': dateFrom?.toIso8601String(),
        'date_to': dateTo?.toIso8601String(),
        'only_due': onlyDueFollowUp,
        'only_missing_solution': onlyMissingSolution,
      });

  String toJsonString() => toJson();

  factory FollowUpFilterState.fromJson(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const FollowUpFilterState();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      Set<String> strSet(String key, [String? altKey]) => {
            for (final e
                in ((map[key] ?? (altKey != null ? map[altKey] : null))
                        as List? ??
                    const []))
              if (e.toString().trim().isNotEmpty) e.toString().trim(),
          };
      return FollowUpFilterState(
        ataCodes: strSet('ata_codes', 'ataChapters'),
        acTypes: strSet('ac_types', 'aircraftTypes'),
        registrations: strSet('registrations'),
        statuses: {
          for (final e in (map['statuses'] as List? ?? const []))
            FollowUpStatus.fromCode(e.toString()),
        },
        noteTypes: {
          for (final e
              in ((map['note_types'] ?? map['types']) as List? ?? const []))
            FollowUpNoteType.fromCode(e.toString()),
        },
        tags: strSet('tags'),
        dateFrom: map['date_from'] != null
            ? DateTime.tryParse(map['date_from'].toString())
            : null,
        dateTo: map['date_to'] != null
            ? DateTime.tryParse(map['date_to'].toString())
            : null,
        onlyDueFollowUp: map['only_due'] == true,
        onlyMissingSolution: map['only_missing_solution'] == true,
      );
    } catch (_) {
      return const FollowUpFilterState();
    }
  }

  static FollowUpFilterState fromJsonString(String? raw) =>
      FollowUpFilterState.fromJson(raw);
}

class FollowUpSavedFilter {
  final String id;
  final String name;
  final FollowUpFilterState filter;
  final bool isBuiltIn;
  final int sira;
  final DateTime createdAt;

  FollowUpSavedFilter({
    required this.id,
    required this.name,
    required this.filter,
    this.isBuiltIn = false,
    this.sira = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  static List<FollowUpSavedFilter> builtInPresets({bool isTr = true}) =>
      const [];

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'filter_json': filter.toJson(),
        'sira': sira,
        'created_at': createdAt.toIso8601String(),
      };

  factory FollowUpSavedFilter.fromMap(Map<String, dynamic> map) {
    return FollowUpSavedFilter(
      id: map['id'] as String,
      name: map['name'] as String,
      filter: FollowUpFilterState.fromJson(map['filter_json'] as String?),
      isBuiltIn: false,
      sira: (map['sira'] as int?) ?? 0,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class FollowUpGroupFolder {
  final String key;
  final String title;
  final String subtitle;
  final int totalCount;
  final int openOrWatchingCount;
  final List<FollowUpNoteModel> notes;

  const FollowUpGroupFolder({
    required this.key,
    required this.title,
    String? subtitle,
    int? totalCount,
    int? noteCount,
    this.openOrWatchingCount = 0,
    required this.notes,
  })  : subtitle = subtitle ?? '',
        totalCount = totalCount ?? noteCount ?? notes.length;

  int get noteCount => totalCount;
}

class FollowUpDraftModel {
  final String title;
  final String quickNoteText;
  final bool isDetailedMode;
  final FollowUpNoteType noteType;
  final FollowUpStatus status;
  final DateTime? date;
  final String ataChapter;
  final String acType;
  final String registration;
  final String station;
  final List<String> faultMessages;
  final String symptom;
  final String cause;
  final String solution;
  final List<FollowUpReferenceItem> references;
  final List<FollowUpPartItem> parts;
  final List<String> tags;
  final DateTime? followUpDate;
  final bool isPinned;
  final List<String> photoPaths;
  final List<FollowUpRecordLink> links;

  const FollowUpDraftModel({
    this.title = '',
    String? quickNoteText,
    String? quickNote,
    this.isDetailedMode = false,
    FollowUpNoteType? noteType,
    FollowUpNoteType? type,
    this.status = FollowUpStatus.open,
    DateTime? date,
    DateTime? occurredDate,
    this.ataChapter = '',
    String? acType,
    String? aircraftType,
    this.registration = '',
    this.station = '',
    List<String>? faultMessages,
    String? faultMessage,
    this.symptom = '',
    this.cause = '',
    this.solution = '',
    this.references = const [],
    this.parts = const [],
    this.tags = const [],
    this.followUpDate,
    bool? isPinned,
    bool? pinned,
    this.photoPaths = const [],
    this.links = const [],
  })  : quickNoteText = quickNoteText ?? quickNote ?? '',
        noteType = noteType ?? type ?? FollowUpNoteType.fault,
        date = date ?? occurredDate,
        acType = acType ?? aircraftType ?? '',
        faultMessages = faultMessages ?? const [],
        _singleFaultMessage = faultMessage ?? '',
        isPinned = isPinned ?? pinned ?? false;

  final String _singleFaultMessage;

  String get quickNote => quickNoteText;
  FollowUpNoteType get type => noteType;
  DateTime? get occurredDate => date;
  String get aircraftType => acType;
  String get faultMessage => _singleFaultMessage.isNotEmpty
      ? _singleFaultMessage
      : (faultMessages.isEmpty ? '' : faultMessages.join(', '));
  bool get pinned => isPinned;
  bool get hasContent => hasMeaningfulContent;

  bool get hasMeaningfulContent =>
      title.trim().isNotEmpty ||
      quickNoteText.trim().isNotEmpty ||
      faultMessage.trim().isNotEmpty ||
      symptom.trim().isNotEmpty ||
      cause.trim().isNotEmpty ||
      solution.trim().isNotEmpty ||
      photoPaths.isNotEmpty;

  String toJson() => jsonEncode({
        'title': title,
        'quick_note_text': quickNoteText,
        'is_detailed_mode': isDetailedMode,
        'note_type': noteType.code,
        'status': status.code,
        'date': date?.toIso8601String(),
        'ata_chapter': ataChapter,
        'ac_type': acType,
        'registration': registration,
        'station': station,
        'fault_messages': faultMessages.isNotEmpty
            ? faultMessages
            : (_singleFaultMessage.trim().isNotEmpty
                ? [_singleFaultMessage.trim()]
                : const <String>[]),
        'fault_message': faultMessage,
        'symptom': symptom,
        'cause': cause,
        'solution': solution,
        'references_json': FollowUpReferenceItem.encodeList(references),
        'parts_json': FollowUpPartItem.encodeList(parts),
        'tags': tags,
        'follow_up_date': followUpDate?.toIso8601String(),
        'is_pinned': isPinned,
        'photo_paths': photoPaths,
        'links': [for (final l in links) l.toMap()],
      });

  String toJsonString() => toJson();

  static FollowUpDraftModel? fromJsonString(String? raw) =>
      raw == null || raw.trim().isEmpty
          ? null
          : FollowUpDraftModel.fromJson(raw);

  factory FollowUpDraftModel.fromJson(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    List<String> strList(String k) => [
          for (final e in (map[k] as List? ?? const []))
            if (e.toString().trim().isNotEmpty) e.toString().trim(),
        ];
    final faults = strList('fault_messages');
    final singleFault = (map['fault_message'] ?? '').toString();
    return FollowUpDraftModel(
      title: (map['title'] ?? '').toString(),
      quickNoteText:
          (map['quick_note_text'] ?? map['quick_note'] ?? '').toString(),
      isDetailedMode: map['is_detailed_mode'] == true,
      noteType: FollowUpNoteType.fromCode(
        (map['note_type'] ?? map['type'])?.toString(),
      ),
      status: FollowUpStatus.fromCode(map['status']?.toString()),
      date: map['date'] != null
          ? DateTime.tryParse(map['date'].toString())
          : null,
      ataChapter: (map['ata_chapter'] ?? '').toString(),
      acType: (map['ac_type'] ?? map['aircraft_type'] ?? '').toString(),
      registration: (map['registration'] ?? '').toString(),
      station: (map['station'] ?? '').toString(),
      faultMessages: faults.isNotEmpty
          ? faults
          : (singleFault.trim().isNotEmpty ? [singleFault.trim()] : const []),
      faultMessage: singleFault.isNotEmpty
          ? singleFault
          : (faults.isEmpty ? '' : faults.join(', ')),
      symptom: (map['symptom'] ?? '').toString(),
      cause: (map['cause'] ?? '').toString(),
      solution: (map['solution'] ?? '').toString(),
      references: FollowUpReferenceItem.decodeList(
        map['references_json']?.toString(),
      ),
      parts: FollowUpPartItem.decodeList(map['parts_json']?.toString()),
      tags: strList('tags'),
      followUpDate: map['follow_up_date'] != null
          ? DateTime.tryParse(map['follow_up_date'].toString())
          : null,
      isPinned: map['is_pinned'] == true || map['pinned'] == true,
      photoPaths: strList('photo_paths'),
      links: [
        for (final e in (map['links'] as List? ?? const []))
          if (e is Map)
            FollowUpRecordLink.fromMap(Map<String, dynamic>.from(e)),
      ],
    );
  }
}

class DeletedFollowUpNoteSnapshot {
  final FollowUpNoteModel note;
  final List<FollowUpTimelineEvent> timeline;
  final List<FollowUpRecordLink> links;
  final List<EntryPhotoModel> photos;

  const DeletedFollowUpNoteSnapshot(
    this.note, {
    this.timeline = const [],
    this.links = const [],
    this.photos = const [],
  });
}

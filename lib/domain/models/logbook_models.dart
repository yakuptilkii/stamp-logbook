import 'catalog_models.dart';

class LogbookModel {
  final String id;
  final String catalog; // 'B1' or 'B2'
  final DateTime olusturma;
  final bool aktifMi;

  const LogbookModel({
    required this.id,
    required this.catalog,
    required this.olusturma,
    required this.aktifMi,
  });

  factory LogbookModel.fromMap(Map<String, dynamic> map) {
    return LogbookModel(
      id: map['id'] as String,
      catalog: map['catalog'] as String,
      olusturma: DateTime.parse(map['olusturma'] as String),
      aktifMi: map['aktif_mi'] == 1 || map['aktif_mi'] == true,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'catalog': catalog,
        'olusturma': olusturma.toIso8601String(),
        'aktif_mi': aktifMi ? 1 : 0,
      };
}

class EntryPhotoModel {
  final String id;
  final String? entryId;
  final String? extraTaskId;
  final String dosyaYolu;
  final int sira;

  const EntryPhotoModel({
    required this.id,
    this.entryId,
    this.extraTaskId,
    required this.dosyaYolu,
    required this.sira,
  });

  factory EntryPhotoModel.fromMap(Map<String, dynamic> map) {
    return EntryPhotoModel(
      id: map['id'] as String,
      entryId: map['entry_id'] as String?,
      extraTaskId: map['extra_task_id'] as String?,
      dosyaYolu: map['dosya_yolu'] as String,
      sira: map['sira'] as int,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'entry_id': entryId,
        'extra_task_id': extraTaskId,
        'dosya_yolu': dosyaYolu,
        'sira': sira,
      };

  String get path => dosyaYolu;
}

class SupervisorModel {
  final String id;
  final String adSoyad;
  final DateTime sonKullanim;

  const SupervisorModel({
    required this.id,
    required this.adSoyad,
    required this.sonKullanim,
  });

  factory SupervisorModel.fromMap(Map<String, dynamic> map) {
    return SupervisorModel(
      id: map['id'] as String,
      adSoyad: map['ad_soyad'] as String,
      sonKullanim: DateTime.parse(map['son_kullanim'] as String),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'ad_soyad': adSoyad,
        'son_kullanim': sonKullanim.toIso8601String(),
      };
}

class EntryModel {
  final String id;
  final String logbookId;
  final String taskId;
  final DateTime tarih;
  final String location;
  final String acType;
  final String registration;
  final String kayitRef;
  final String supervisorId;
  final String? supervisorName;
  final String bakimTipi;
  final double? sureSaat;
  final bool aktifMi;
  final DateTime olusturma;
  final DateTime guncelleme;
  final List<EntryPhotoModel> photos;

  const EntryModel({
    required this.id,
    required this.logbookId,
    required this.taskId,
    required this.tarih,
    required this.location,
    required this.acType,
    required this.registration,
    required this.kayitRef,
    required this.supervisorId,
    this.supervisorName,
    this.bakimTipi = 'Line',
    this.sureSaat,
    required this.aktifMi,
    required this.olusturma,
    required this.guncelleme,
    this.photos = const [],
  });

  EntryModel copyWith({
    String? id,
    String? logbookId,
    String? taskId,
    DateTime? tarih,
    String? location,
    String? acType,
    String? registration,
    String? kayitRef,
    String? supervisorId,
    String? supervisorName,
    String? bakimTipi,
    double? sureSaat,
    bool clearSureSaat = false,
    bool? aktifMi,
    DateTime? olusturma,
    DateTime? guncelleme,
    List<EntryPhotoModel>? photos,
  }) {
    return EntryModel(
      id: id ?? this.id,
      logbookId: logbookId ?? this.logbookId,
      taskId: taskId ?? this.taskId,
      tarih: tarih ?? this.tarih,
      location: location ?? this.location,
      acType: acType ?? this.acType,
      registration: registration ?? this.registration,
      kayitRef: kayitRef ?? this.kayitRef,
      supervisorId: supervisorId ?? this.supervisorId,
      supervisorName: supervisorName ?? this.supervisorName,
      bakimTipi: bakimTipi ?? this.bakimTipi,
      sureSaat: clearSureSaat ? null : (sureSaat ?? this.sureSaat),
      aktifMi: aktifMi ?? this.aktifMi,
      olusturma: olusturma ?? this.olusturma,
      guncelleme: guncelleme ?? this.guncelleme,
      photos: photos ?? this.photos,
    );
  }

  factory EntryModel.fromMap(
    Map<String, dynamic> map, {
    List<EntryPhotoModel> photos = const [],
  }) {
    return EntryModel(
      id: map['id'] as String,
      logbookId: map['logbook_id'] as String,
      taskId: map['task_id'] as String,
      tarih: DateTime.parse(map['tarih'] as String),
      location: (map['location'] as String).toUpperCase(),
      acType: map['ac_type'] as String,
      registration: (map['registration'] as String).toUpperCase(),
      kayitRef: (map['kayit_ref'] as String?) ?? '',
      supervisorId: map['supervisor_id'] as String,
      supervisorName: map['supervisor_name'] as String?,
      bakimTipi: (map['bakim_tipi'] as String?) ?? 'Line',
      sureSaat: (map['sure_saat'] as num?)?.toDouble(),
      aktifMi: map['aktif_mi'] == 1 || map['aktif_mi'] == true,
      olusturma: DateTime.parse(map['olusturma'] as String),
      guncelleme: DateTime.parse(map['guncelleme'] as String),
      photos: photos,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'logbook_id': logbookId,
        'task_id': taskId,
        'tarih': DateTime(tarih.year, tarih.month, tarih.day).toIso8601String(),
        'location': location.trim().toUpperCase(),
        'ac_type': acType.trim(),
        'registration': registration.trim().toUpperCase(),
        'kayit_ref': kayitRef.trim(),
        'supervisor_id': supervisorId,
        'bakim_tipi': bakimTipi,
        'sure_saat': sureSaat,
        'aktif_mi': aktifMi ? 1 : 0,
        'olusturma': olusturma.toIso8601String(),
        'guncelleme': guncelleme.toIso8601String(),
      };
}

class ExtraTaskModel {
  final String id;
  final String logbookId;
  final String chapterNo; // 2-digit ATA e.g. '23'
  final String aciklama;
  final DateTime tarih;
  final String location;
  final String acType;
  final String registration;
  final String kayitRef;
  final String supervisorId;
  final String? supervisorName;
  final String bakimTipi;
  final double? sureSaat;
  final TaskType isTipi;
  final int sira;
  final DateTime olusturma;
  final DateTime guncelleme;
  final List<EntryPhotoModel> photos;

  const ExtraTaskModel({
    required this.id,
    required this.logbookId,
    required this.chapterNo,
    required this.aciklama,
    required this.tarih,
    required this.location,
    required this.acType,
    required this.registration,
    required this.kayitRef,
    required this.supervisorId,
    this.supervisorName,
    this.bakimTipi = 'Line',
    this.sureSaat,
    this.isTipi = TaskType.none,
    required this.sira,
    required this.olusturma,
    required this.guncelleme,
    this.photos = const [],
  });

  ExtraTaskModel copyWith({
    String? id,
    String? logbookId,
    String? chapterNo,
    String? aciklama,
    DateTime? tarih,
    String? location,
    String? acType,
    String? registration,
    String? kayitRef,
    String? supervisorId,
    String? supervisorName,
    String? bakimTipi,
    double? sureSaat,
    bool clearSureSaat = false,
    TaskType? isTipi,
    int? sira,
    DateTime? olusturma,
    DateTime? guncelleme,
    List<EntryPhotoModel>? photos,
  }) {
    return ExtraTaskModel(
      id: id ?? this.id,
      logbookId: logbookId ?? this.logbookId,
      chapterNo: chapterNo ?? this.chapterNo,
      aciklama: aciklama ?? this.aciklama,
      tarih: tarih ?? this.tarih,
      location: location ?? this.location,
      acType: acType ?? this.acType,
      registration: registration ?? this.registration,
      kayitRef: kayitRef ?? this.kayitRef,
      supervisorId: supervisorId ?? this.supervisorId,
      supervisorName: supervisorName ?? this.supervisorName,
      bakimTipi: bakimTipi ?? this.bakimTipi,
      sureSaat: clearSureSaat ? null : (sureSaat ?? this.sureSaat),
      isTipi: isTipi ?? this.isTipi,
      sira: sira ?? this.sira,
      olusturma: olusturma ?? this.olusturma,
      guncelleme: guncelleme ?? this.guncelleme,
      photos: photos ?? this.photos,
    );
  }

  factory ExtraTaskModel.fromMap(
    Map<String, dynamic> map, {
    List<EntryPhotoModel> photos = const [],
  }) {
    return ExtraTaskModel(
      id: map['id'] as String,
      logbookId: map['logbook_id'] as String,
      chapterNo: map['chapter_no'] as String,
      aciklama: map['aciklama'] as String,
      tarih: DateTime.parse(map['tarih'] as String),
      location: (map['location'] as String).toUpperCase(),
      acType: map['ac_type'] as String,
      registration: (map['registration'] as String).toUpperCase(),
      kayitRef: (map['kayit_ref'] as String?) ?? '',
      supervisorId: map['supervisor_id'] as String,
      supervisorName: map['supervisor_name'] as String?,
      bakimTipi: (map['bakim_tipi'] as String?) ?? 'Line',
      sureSaat: (map['sure_saat'] as num?)?.toDouble(),
      isTipi: TaskType.fromString(map['is_tipi'] as String?),
      sira: map['sira'] as int,
      olusturma: DateTime.parse(map['olusturma'] as String),
      guncelleme: DateTime.parse(map['guncelleme'] as String),
      photos: photos,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'logbook_id': logbookId,
        'chapter_no': chapterNo.trim().padLeft(2, '0'),
        'aciklama': aciklama.trim(),
        'tarih': DateTime(tarih.year, tarih.month, tarih.day).toIso8601String(),
        'location': location.trim().toUpperCase(),
        'ac_type': acType.trim(),
        'registration': registration.trim().toUpperCase(),
        'kayit_ref': kayitRef.trim(),
        'supervisor_id': supervisorId,
        'bakim_tipi': bakimTipi,
        'sure_saat': sureSaat,
        'is_tipi': isTipi.key,
        'sira': sira,
        'olusturma': olusturma.toIso8601String(),
        'guncelleme': guncelleme.toIso8601String(),
      };
}

class ProfileModel {
  final String adSoyad;
  final DateTime? dogumTarihi;
  final String lisansNo;
  final String lisansKategorisi;

  const ProfileModel({
    this.adSoyad = '',
    this.dogumTarihi,
    this.lisansNo = '',
    this.lisansKategorisi = 'B1.1',
  });

  ProfileModel copyWith({
    String? adSoyad,
    DateTime? dogumTarihi,
    bool clearDogumTarihi = false,
    String? lisansNo,
    String? lisansKategorisi,
  }) {
    return ProfileModel(
      adSoyad: adSoyad ?? this.adSoyad,
      dogumTarihi: clearDogumTarihi ? null : (dogumTarihi ?? this.dogumTarihi),
      lisansNo: lisansNo ?? this.lisansNo,
      lisansKategorisi: lisansKategorisi ?? this.lisansKategorisi,
    );
  }

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    final dobStr = map['dogum_tarihi'] as String?;
    return ProfileModel(
      adSoyad: (map['ad_soyad'] as String?) ?? '',
      dogumTarihi:
          (dobStr != null && dobStr.isNotEmpty) ? DateTime.tryParse(dobStr) : null,
      lisansNo: (map['lisans_no'] as String?) ?? '',
      lisansKategorisi: (map['lisans_kategorisi'] as String?) ?? 'B1.1',
    );
  }

  Map<String, dynamic> toMap() => {
        'id': 1,
        'ad_soyad': adSoyad.trim(),
        'dogum_tarihi': dogumTarihi?.toIso8601String() ?? '',
        'lisans_no': lisansNo.trim(),
        'lisans_kategorisi': lisansKategorisi.trim(),
      };
}

class TrainingInfoModel {
  final String logbookId;
  final String kurulus;
  final String onayNo;
  final String location;
  final DateTime? baslangicTarihi;
  final DateTime? bitisTarihi;

  const TrainingInfoModel({
    required this.logbookId,
    this.kurulus = '',
    this.onayNo = '',
    this.location = '',
    this.baslangicTarihi,
    this.bitisTarihi,
  });

  TrainingInfoModel copyWith({
    String? kurulus,
    String? onayNo,
    String? location,
    DateTime? baslangicTarihi,
    bool clearBaslangic = false,
    DateTime? bitisTarihi,
    bool clearBitis = false,
  }) {
    return TrainingInfoModel(
      logbookId: logbookId,
      kurulus: kurulus ?? this.kurulus,
      onayNo: onayNo ?? this.onayNo,
      location: location ?? this.location,
      baslangicTarihi:
          clearBaslangic ? null : (baslangicTarihi ?? this.baslangicTarihi),
      bitisTarihi: clearBitis ? null : (bitisTarihi ?? this.bitisTarihi),
    );
  }

  factory TrainingInfoModel.fromMap(Map<String, dynamic> map) {
    final startStr = map['baslangic_tarihi'] as String?;
    final endStr = map['bitis_tarihi'] as String?;
    return TrainingInfoModel(
      logbookId: map['logbook_id'] as String,
      kurulus: (map['kurulus'] as String?) ?? '',
      onayNo: (map['onay_no'] as String?) ?? '',
      location: (map['location'] as String?) ?? '',
      baslangicTarihi: (startStr != null && startStr.isNotEmpty)
          ? DateTime.tryParse(startStr)
          : null,
      bitisTarihi: (endStr != null && endStr.isNotEmpty)
          ? DateTime.tryParse(endStr)
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'logbook_id': logbookId,
        'kurulus': kurulus.trim(),
        'onay_no': onayNo.trim(),
        'location': location.trim().toUpperCase(),
        'baslangic_tarihi': baslangicTarihi?.toIso8601String() ?? '',
        'bitis_tarihi': bitisTarihi?.toIso8601String() ?? '',
      };
}

enum LookupType {
  location('location'),
  acType('tip'),
  registration('tescil');

  final String dbKey;
  const LookupType(this.dbKey);

  static LookupType fromKey(String key) {
    return LookupType.values.firstWhere(
      (e) => e.dbKey == key,
      orElse: () => LookupType.location,
    );
  }
}

class LookupModel {
  final int? id;
  final LookupType tur;
  final String deger;
  final DateTime sonKullanim;

  const LookupModel({
    this.id,
    required this.tur,
    required this.deger,
    required this.sonKullanim,
  });

  factory LookupModel.fromMap(Map<String, dynamic> map) {
    return LookupModel(
      id: map['id'] as int?,
      tur: LookupType.fromKey(map['tur'] as String),
      deger: map['deger'] as String,
      sonKullanim: DateTime.parse(map['son_kullanim'] as String),
    );
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'tur': tur.dbKey,
        'deger': deger,
        'son_kullanim': sonKullanim.toIso8601String(),
      };
}

class TaskDraftModel {
  final String taskKey; // task_id or 'extra_task'
  final String logbookId;
  final DateTime tarih;
  final String location;
  final String acType;
  final String registration;
  final String kayitRef;
  final String supervisorId;
  final String chapterNo;
  final String extraDescription;
  final String bakimTipi;
  final double? sureSaat;
  final TaskType isTipi;
  final List<String> photoPaths;
  final DateTime updatedAt;

  const TaskDraftModel({
    required this.taskKey,
    required this.logbookId,
    required this.tarih,
    required this.location,
    required this.acType,
    required this.registration,
    required this.kayitRef,
    required this.supervisorId,
    this.chapterNo = '',
    this.extraDescription = '',
    this.bakimTipi = 'Line',
    this.sureSaat,
    this.isTipi = TaskType.none,
    this.photoPaths = const [],
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'task_key': taskKey,
        'logbook_id': logbookId,
        'tarih': tarih.toIso8601String(),
        'location': location,
        'ac_type': acType,
        'registration': registration,
        'kayit_ref': kayitRef,
        'supervisor_id': supervisorId,
        'chapter_no': chapterNo,
        'extra_description': extraDescription,
        'bakim_tipi': bakimTipi,
        'sure_saat': sureSaat,
        'is_tipi': isTipi.key,
        'photo_paths': photoPaths.join('|'),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory TaskDraftModel.fromMap(Map<String, dynamic> map) {
    final rawPhotos = (map['photo_paths'] as String?) ?? '';
    return TaskDraftModel(
      taskKey: map['task_key'] as String,
      logbookId: map['logbook_id'] as String,
      tarih: DateTime.parse(map['tarih'] as String),
      location: (map['location'] as String?) ?? '',
      acType: (map['ac_type'] as String?) ?? '',
      registration: (map['registration'] as String?) ?? '',
      kayitRef: (map['kayit_ref'] as String?) ?? '',
      supervisorId: (map['supervisor_id'] as String?) ?? '',
      chapterNo: (map['chapter_no'] as String?) ?? '',
      extraDescription: (map['extra_description'] as String?) ?? '',
      bakimTipi: (map['bakim_tipi'] as String?) ?? 'Line',
      sureSaat: (map['sure_saat'] as num?)?.toDouble(),
      isTipi: TaskType.fromString(map['is_tipi'] as String?),
      photoPaths: rawPhotos.isEmpty
          ? const []
          : rawPhotos.split('|').where((e) => e.isNotEmpty).toList(),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

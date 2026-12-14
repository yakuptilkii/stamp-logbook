import '../../core/utils/date_formatter.dart';
import '../../domain/models/logbook_models.dart';
import '../../domain/models/pre_audit_models.dart';
import '../../domain/models/progress_models.dart';

class PreAuditService {
  const PreAuditService();

  static DateTime _dayOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Rapor 5 Bölüm 1:
  /// Defterdeki tüm aktif kayıtları, ek işleri ve profil/eğitim kapak verilerini
  /// tamamen çevrimdışı tarayarak hazırlık yüzdesi ve etkileşimli bulgu listesi üretir.
  PreAuditReport analyze({
    required ProfileModel profile,
    required TrainingInfoModel trainingInfo,
    required List<TaskWithStatus> tasksWithStatus,
    required List<ExtraTaskModel> extraTasks,
    required Map<String, String> supervisorNamesById,
    bool isTr = true,
  }) {
    final findings = <PreAuditFinding>[];

    final startDay = trainingInfo.baslangicTarihi != null
        ? _dayOnly(trainingInfo.baslangicTarihi!)
        : null;
    final endDay = trainingInfo.bitisTarihi != null
        ? _dayOnly(trainingInfo.bitisTarihi!)
        : null;

    // 1. Kapak Bilgi Eksikleri (Orta / Uyarı)
    final missingCoverNames = <String>[];
    if (profile.adSoyad.trim().isEmpty) {
      missingCoverNames.add(isTr ? 'Ad Soyad' : 'Full Name');
    }
    if (profile.dogumTarihi == null) {
      missingCoverNames.add(isTr ? 'Doğum Tarihi' : 'Date of Birth');
    }
    if (profile.lisansNo.trim().isEmpty) {
      missingCoverNames.add(isTr ? 'Lisans No' : 'Licence No');
    }
    if (profile.lisansKategorisi.trim().isEmpty) {
      missingCoverNames.add(isTr ? 'Lisans Kategorisi' : 'Licence Category');
    }
    if (trainingInfo.kurulus.trim().isEmpty) {
      missingCoverNames.add(isTr ? 'Kuruluş Adı' : 'Organization');
    }
    if (trainingInfo.onayNo.trim().isEmpty) {
      missingCoverNames.add(isTr ? 'Onay No' : 'Approval No');
    }
    if (startDay == null) {
      missingCoverNames.add(
        isTr ? 'Eğitim Başlangıç Tarihi' : 'Training Start Date',
      );
    }
    if (endDay == null) {
      missingCoverNames.add(
        isTr ? 'Eğitim Bitiş Tarihi' : 'Training End Date',
      );
    }

    if (missingCoverNames.isNotEmpty) {
      findings.add(
        PreAuditFinding(
          id: 'cover_missing',
          category: PreAuditCategory.missingCoverField,
          severity: PreAuditSeverity.warning,
          title: isTr
              ? 'Eksik Kapak Bilgisi (${missingCoverNames.length} alan)'
              : 'Missing Cover Information (${missingCoverNames.length} fields)',
          description: isTr
              ? 'Kapakta boş kalacak alanlar: ${missingCoverNames.join(", ")}.'
              : 'Missing cover fields: ${missingCoverNames.join(", ")}.',
          targetKind: PreAuditTargetKind.coverSettings,
        ),
      );
    }

    // Aktif katalog kayıtları ve ek işleri tek tip sarmalayıcıda topla
    final allRecords = <_RecordRef>[];
    for (final tws in tasksWithStatus) {
      final entry = tws.activeEntry;
      if (entry == null || !entry.aktifMi) continue;
      allRecords.add(
        _RecordRef.fromCatalog(
          entry: entry,
          tws: tws,
        ),
      );
    }
    for (final extra in extraTasks) {
      allRecords.add(_RecordRef.fromExtra(extra));
    }

    // 2. Eğitim Tarih Aralığı Dışı & 3. Eksik Zorunlu Kayıt Alanı
    for (final rec in allRecords) {
      final recDay = _dayOnly(rec.date);
      if (startDay != null && recDay.isBefore(startDay)) {
        findings.add(
          PreAuditFinding(
            id: 'date_before_${rec.id}',
            category: PreAuditCategory.outOfTrainingDateRange,
            severity: PreAuditSeverity.critical,
            title: isTr
                ? 'Eğitim Başlangıcından Önceki Kayıt (${rec.shortLabel})'
                : 'Entry Before Training Start (${rec.shortLabel})',
            description: isTr
                ? '${DateFormatter.toUiDate(rec.date)} tarihli kayıt, eğitim başlangıç tarihinden (${DateFormatter.toUiDate(startDay)}) önce görünüyor.'
                : 'Record dated ${DateFormatter.toUiDate(rec.date)} is earlier than training start (${DateFormatter.toUiDate(startDay)}).',
            targetKind: rec.targetKind,
            entry: rec.entry,
            catalogTask: rec.tws,
            extraTask: rec.extraTask,
          ),
        );
      } else if (endDay != null && recDay.isAfter(endDay)) {
        findings.add(
          PreAuditFinding(
            id: 'date_after_${rec.id}',
            category: PreAuditCategory.outOfTrainingDateRange,
            severity: PreAuditSeverity.critical,
            title: isTr
                ? 'Eğitim Bitişinden Sonraki Kayıt (${rec.shortLabel})'
                : 'Entry After Training End (${rec.shortLabel})',
            description: isTr
                ? '${DateFormatter.toUiDate(rec.date)} tarihli kayıt, eğitim bitiş tarihinden (${DateFormatter.toUiDate(endDay)}) sonra görünüyor.'
                : 'Record dated ${DateFormatter.toUiDate(rec.date)} is after training end (${DateFormatter.toUiDate(endDay)}).',
            targetKind: rec.targetKind,
            entry: rec.entry,
            catalogTask: rec.tws,
            extraTask: rec.extraTask,
          ),
        );
      }

      // Eksik zorunlu kayıt alanı kontrolü
      final missingRecFields = <String>[];
      if (rec.location.trim().isEmpty) {
        missingRecFields.add(isTr ? 'İstasyon' : 'Location');
      }
      if (rec.acType.trim().isEmpty) {
        missingRecFields.add(isTr ? 'Uçak Tipi' : 'A/C Type');
      }
      if (rec.registration.trim().isEmpty) {
        missingRecFields.add(isTr ? 'Tescil' : 'Registration');
      }
      final resolvedSupervisor = (rec.supervisorName ?? '').trim().isNotEmpty
          ? rec.supervisorName!.trim()
          : (supervisorNamesById[rec.supervisorId]?.trim() ?? '');
      if (rec.supervisorId.trim().isEmpty || resolvedSupervisor.isEmpty) {
        missingRecFields.add(isTr ? 'Onaylayıcı' : 'Supervisor');
      }

      if (missingRecFields.isNotEmpty) {
        findings.add(
          PreAuditFinding(
            id: 'missing_req_${rec.id}',
            category: PreAuditCategory.missingRequiredEntryField,
            severity: PreAuditSeverity.critical,
            title: isTr
                ? 'Eksik Zorunlu Alan (${rec.shortLabel})'
                : 'Missing Required Field (${rec.shortLabel})',
            description: isTr
                ? '${rec.taskSummary} kaydında eksik alan: ${missingRecFields.join(", ")}.'
                : 'Missing in ${rec.taskSummary}: ${missingRecFields.join(", ")}.',
            targetKind: rec.targetKind,
            entry: rec.entry,
            catalogTask: rec.tws,
            extraTask: rec.extraTask,
          ),
        );
      }
    }

    // 4. Aynı Gün Farklı İstasyon Çakışması (Kritik)
    final recordsByDay = <DateTime, List<_RecordRef>>{};
    for (final rec in allRecords) {
      if (rec.location.trim().isEmpty) continue;
      recordsByDay.putIfAbsent(_dayOnly(rec.date), () => []).add(rec);
    }
    final sortedDays = recordsByDay.keys.toList()..sort();
    for (final day in sortedDays) {
      final dayRecords = recordsByDay[day]!;
      final stations = <String>{
        for (final r in dayRecords) r.location.trim().toUpperCase(),
      };
      if (stations.length >= 2) {
        final primaryStation = dayRecords.first.location.trim().toUpperCase();
        final conflictingRec = dayRecords.firstWhere(
          (r) => r.location.trim().toUpperCase() != primaryStation,
          orElse: () => dayRecords.last,
        );
        final stationList = stations.join(' / ');
        findings.add(
          PreAuditFinding(
            id: 'station_conflict_${day.toIso8601String()}_${conflictingRec.id}',
            category: PreAuditCategory.sameDayStationConflict,
            severity: PreAuditSeverity.critical,
            title: isTr
                ? 'Aynı Gün Farklı İstasyon ($stationList)'
                : 'Same-Day Station Conflict ($stationList)',
            description: isTr
                ? '${DateFormatter.toUiDate(day)} tarihinde hem $stationList istasyonlarında aktif kayıt bulunuyor (${conflictingRec.shortLabel}).'
                : 'Active records on ${DateFormatter.toUiDate(day)} span multiple stations ($stationList).',
            targetKind: conflictingRec.targetKind,
            entry: conflictingRec.entry,
            catalogTask: conflictingRec.tws,
            extraTask: conflictingRec.extraTask,
          ),
        );
      }
    }

    // 5. Mükerrer Referans Numarası (Orta / Uyarı)
    final recordsByRef = <String, List<_RecordRef>>{};
    for (final rec in allRecords) {
      final normRef = rec.kayitRef.trim().toUpperCase();
      if (normRef.isEmpty) continue;
      recordsByRef.putIfAbsent(normRef, () => []).add(rec);
    }
    for (final entry in recordsByRef.entries) {
      if (entry.value.length >= 2) {
        final dupList = entry.value;
        final target = dupList.last;
        final labels = dupList.map((r) => r.shortLabel).take(3).join(', ');
        findings.add(
          PreAuditFinding(
            id: 'dup_ref_${entry.key}_${target.id}',
            category: PreAuditCategory.duplicateReference,
            severity: PreAuditSeverity.warning,
            title: isTr
                ? 'Mükerrer Referans No: ${entry.key}'
                : 'Duplicate Reference: ${entry.key}',
            description: isTr
                ? '"${entry.key}" referans numarası ${dupList.length} farklı kayıtta tekrarlanıyor ($labels).'
                : 'Reference "${entry.key}" is used in ${dupList.length} records ($labels).',
            targetKind: target.targetKind,
            entry: target.entry,
            catalogTask: target.tws,
            extraTask: target.extraTask,
          ),
        );
      }
    }

    // Kritikler önce, uyarılar sonra sıralansın
    findings.sort((a, b) {
      if (a.isCritical != b.isCritical) {
        return a.isCritical ? -1 : 1;
      }
      return a.category.index.compareTo(b.category.index);
    });

    // Hazırlık skoru hesabı
    final criticalCount = findings.where((f) => f.isCritical).length;
    final warningCount =
        findings.where((f) => f.severity == PreAuditSeverity.warning).length;
    final int readinessPct;
    if (findings.isEmpty) {
      readinessPct = 100;
    } else {
      final totalWeight = (allRecords.length * 4) + 12;
      final penalty = (criticalCount * 6) + (warningCount * 3);
      final rawPct =
          (((totalWeight - penalty) / totalWeight) * 100).round().clamp(15, 99);
      readinessPct = rawPct;
    }

    // Özet cümlesi oluştur
    final String headline;
    final String detail;
    if (findings.isEmpty) {
      headline = isTr
          ? 'Defterin teslim için hazır ✓'
          : 'Your logbook is ready for submission ✓';
      detail = isTr
          ? 'Taranan ${allRecords.length} aktif kayıtta ve kapak bilgilerinde hiçbir çakışma veya eksik bulunmadı.'
          : 'No conflicts or missing fields found across ${allRecords.length} active records and cover details.';
    } else if (criticalCount == 0) {
      headline = isTr
          ? 'Defterin teslim için hazır ✓ (%$readinessPct)'
          : 'Ready for submission ✓ ($readinessPct%)';
      detail = isTr
          ? 'Kritik hata bulunmadı. Teslim öncesi $warningCount uyarıyı gözden geçirebilirsin.'
          : 'No critical issues found. You may review $warningCount warning(s) before export.';
    } else {
      headline = isTr
          ? 'Defterin %$readinessPct hazır'
          : 'Your logbook is $readinessPct% ready';
      final parts = <String>[];
      if (criticalCount > 0) {
        parts.add(
          isTr ? '$criticalCount kritik sorunu' : '$criticalCount critical issue(s)',
        );
      }
      if (warningCount > 0) {
        parts.add(
          isTr ? '$warningCount uyarıyı' : '$warningCount warning(s)',
        );
      }
      detail = isTr
          ? 'Teslim öncesi şu ${parts.join(" ve ")} düzelt.'
          : 'Fix ${parts.join(" and ")} before submission.';
    }

    return PreAuditReport(
      readinessPercentage: readinessPct,
      totalCheckedRecords: allRecords.length,
      findings: findings,
      summaryHeadline: headline,
      summaryDetail: detail,
    );
  }
}

class _RecordRef {
  final String id;
  final DateTime date;
  final String location;
  final String acType;
  final String registration;
  final String kayitRef;
  final String supervisorId;
  final String? supervisorName;
  final String shortLabel;
  final String taskSummary;
  final PreAuditTargetKind targetKind;
  final EntryModel? entry;
  final TaskWithStatus? tws;
  final ExtraTaskModel? extraTask;

  const _RecordRef({
    required this.id,
    required this.date,
    required this.location,
    required this.acType,
    required this.registration,
    required this.kayitRef,
    required this.supervisorId,
    this.supervisorName,
    required this.shortLabel,
    required this.taskSummary,
    required this.targetKind,
    this.entry,
    this.tws,
    this.extraTask,
  });

  factory _RecordRef.fromCatalog({
    required EntryModel entry,
    required TaskWithStatus tws,
  }) {
    final ata = tws.chapter.ataNo.padLeft(2, '0');
    final no = tws.task.no;
    return _RecordRef(
      id: entry.id,
      date: entry.tarih,
      location: entry.location,
      acType: entry.acType,
      registration: entry.registration,
      kayitRef: entry.kayitRef,
      supervisorId: entry.supervisorId,
      supervisorName: entry.supervisorName,
      shortLabel: 'ATA $ata #$no',
      taskSummary: 'ATA $ata #$no (${tws.task.aciklama})',
      targetKind: PreAuditTargetKind.catalogEntry,
      entry: entry,
      tws: tws,
    );
  }

  factory _RecordRef.fromExtra(ExtraTaskModel extra) {
    final ata = extra.chapterNo.padLeft(2, '0');
    return _RecordRef(
      id: extra.id,
      date: extra.tarih,
      location: extra.location,
      acType: extra.acType,
      registration: extra.registration,
      kayitRef: extra.kayitRef,
      supervisorId: extra.supervisorId,
      supervisorName: extra.supervisorName,
      shortLabel: 'ATA $ata Ek #${extra.sira}',
      taskSummary: 'ATA $ata Ek İş (${extra.aciklama})',
      targetKind: PreAuditTargetKind.extraTask,
      extraTask: extra,
    );
  }
}

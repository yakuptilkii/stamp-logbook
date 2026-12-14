import 'logbook_models.dart';
import 'progress_models.dart';

enum PreAuditSeverity {
  critical,
  warning,
}

enum PreAuditCategory {
  outOfTrainingDateRange,
  sameDayStationConflict,
  duplicateReference,
  missingCoverField,
  missingRequiredEntryField,
}

enum PreAuditTargetKind {
  catalogEntry,
  extraTask,
  coverSettings,
}

class PreAuditFinding {
  final String id;
  final PreAuditCategory category;
  final PreAuditSeverity severity;
  final String title;
  final String description;
  final PreAuditTargetKind targetKind;
  final EntryModel? entry;
  final TaskWithStatus? catalogTask;
  final ExtraTaskModel? extraTask;

  const PreAuditFinding({
    required this.id,
    required this.category,
    required this.severity,
    required this.title,
    required this.description,
    required this.targetKind,
    this.entry,
    this.catalogTask,
    this.extraTask,
  });

  bool get isCritical => severity == PreAuditSeverity.critical;
}

class PreAuditReport {
  final int readinessPercentage;
  final int totalCheckedRecords;
  final List<PreAuditFinding> findings;
  final String summaryHeadline;
  final String summaryDetail;

  const PreAuditReport({
    required this.readinessPercentage,
    required this.totalCheckedRecords,
    required this.findings,
    required this.summaryHeadline,
    required this.summaryDetail,
  });

  int get criticalCount => findings.where((f) => f.isCritical).length;

  int get warningCount =>
      findings.where((f) => f.severity == PreAuditSeverity.warning).length;

  bool get isReadyForSubmission => criticalCount == 0;

  bool get isCompletelyClean => findings.isEmpty;
}

import 'catalog_models.dart';
import 'logbook_models.dart';

class ChapterProgress {
  final ChapterModel chapter;
  final int completedTasks;
  final int totalTasks;
  final int extraTasksCount;

  const ChapterProgress({
    required this.chapter,
    required this.completedTasks,
    required this.totalTasks,
    this.extraTasksCount = 0,
  });

  /// Percentage calculation rule (Section 7):
  /// Rounded to integer; 100% is ONLY shown if all tasks are completed.
  int get percentage {
    if (totalTasks <= 0 || completedTasks <= 0) return 0;
    if (completedTasks >= totalTasks) return 100;
    final raw = (completedTasks * 100 / totalTasks).round();
    return raw >= 100 ? 99 : raw;
  }

  bool get isFullyCompleted => totalTasks > 0 && completedTasks >= totalTasks;
  int get missingTasks => (totalTasks - completedTasks).clamp(0, totalTasks);
}

class OverallProgress {
  final int completedTasks;
  final int totalTasks;
  final int addedThisMonth;
  final int completedChapters;
  final int totalChapters;
  final int extraTasksCount;
  final List<ChapterProgress> chapters;

  const OverallProgress({
    required this.completedTasks,
    required this.totalTasks,
    required this.addedThisMonth,
    required this.completedChapters,
    required this.totalChapters,
    required this.extraTasksCount,
    required this.chapters,
  });

  /// Overall percentage rule (Section 7):
  /// Active entries / total catalog tasks (B1: 441).
  /// Passive entries and extra tasks do NOT enter the percentage.
  /// 100% is ONLY shown if all tasks are completed.
  int get percentage {
    if (totalTasks <= 0 || completedTasks <= 0) return 0;
    if (completedTasks >= totalTasks) return 100;
    final raw = (completedTasks * 100 / totalTasks).round();
    return raw >= 100 ? 99 : raw;
  }

  /// "En eksik 3 chapter" card: chapters with lowest percentage (and most missing work).
  List<ChapterProgress> get mostMissingThreeChapters {
    final incomplete = chapters.where((c) => !c.isFullyCompleted).toList();
    incomplete.sort((a, b) {
      final pctCmp = a.percentage.compareTo(b.percentage);
      if (pctCmp != 0) return pctCmp;
      return b.missingTasks.compareTo(a.missingTasks);
    });
    return incomplete.take(3).toList();
  }
}

class TaskWithStatus {
  final TaskModel task;
  final ChapterModel chapter;
  final EntryModel? activeEntry;
  final int totalEntryCount;

  const TaskWithStatus({
    required this.task,
    required this.chapter,
    this.activeEntry,
    this.totalEntryCount = 0,
  });

  bool get isCompleted => activeEntry != null;
}

class UnifiedRecordItem {
  final bool isExtraTask;
  final EntryModel? entry;
  final ExtraTaskModel? extraTask;
  final TaskModel? task;
  final ChapterModel? chapter;

  const UnifiedRecordItem({
    required this.isExtraTask,
    this.entry,
    this.extraTask,
    this.task,
    this.chapter,
  });

  DateTime get tarih => isExtraTask ? extraTask!.tarih : entry!.tarih;
  String get registration =>
      isExtraTask ? extraTask!.registration : entry!.registration;
  String get location => isExtraTask ? extraTask!.location : entry!.location;
  String get acType => isExtraTask ? extraTask!.acType : entry!.acType;
  String get kayitRef => isExtraTask ? extraTask!.kayitRef : entry!.kayitRef;
  String get supervisorName =>
      (isExtraTask ? extraTask!.supervisorName : entry!.supervisorName) ?? '';
  bool get isActive => isExtraTask ? true : (entry?.aktifMi ?? false);
  bool get hasPhotos => isExtraTask
      ? extraTask!.photos.isNotEmpty
      : (entry?.photos.isNotEmpty ?? false);
  String get title => isExtraTask
      ? extraTask!.aciklama
      : (task?.aciklama ?? 'Eşleşmeyen İş (${entry?.taskId})');
  String get chapterLabel => isExtraTask
      ? '${extraTask!.chapterNo}-00 · Ek İş'
      : (chapter != null
          ? '${chapter!.ataNo}-00 / ${task?.no ?? ''}'
          : 'Eşleşmeyen Kayıt');
  String? get chapterAtaNo =>
      isExtraTask ? extraTask!.chapterNo : chapter?.ataNo;
}

import '../../l10n/app_localizations.dart';

class DateFormatter {
  /// Excel format: DD/MM/YY (e.g. 07/11/26)
  static String toExcelDisplay(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = (date.year % 100).toString().padLeft(2, '0');
    return '$d/$m/$y';
  }

  /// UI format: DD.MM.YYYY (e.g. 07.11.2026)
  static String toUiDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString();
    return '$d.$m.$y';
  }

  /// Filename format: DDMMYYYY (e.g. 07112026)
  static String toFileStamp(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString();
    return '$d$m$y';
  }

  /// Photo ZIP filename format: YYYYMMDD (e.g. 20261108)
  static String toSortableDateStamp(DateTime date) {
    final y = date.year.toString();
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  /// ISO date string: YYYY-MM-DD
  static String toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Returns true if [selected] is after today (Section 4 & 8.12: future dates blocked).
  static bool isFutureDate(DateTime selected, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final selDay = DateTime(selected.year, selected.month, selected.day);
    return selDay.isAfter(today);
  }

  /// Returns true if [selected] is more than 2 years before today (Section 8.12: ask confirmation).
  static bool isMoreThanTwoYearsOld(DateTime selected, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final cutoff = DateTime(ref.year - 2, ref.month, ref.day);
    final selDay = DateTime(selected.year, selected.month, selected.day);
    return selDay.isBefore(cutoff);
  }

  /// Groups dates into 'Bu hafta', 'Bu ay', 'Daha eski' (Logbook Section 8.9).
  static String dateGroupLabel(DateTime date, {DateTime? now, AppStrings? s}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays <= 7 && diffDays >= 0) {
      return s?.groupThisWeek ?? 'Bu hafta';
    }
    if (target.year == today.year && target.month == today.month) {
      return s?.groupThisMonth ?? 'Bu ay';
    }
    return s?.groupOlder ?? 'Daha eski';
  }

  /// Groups dates into 'Bugün', 'Bu hafta', 'Bu ay', 'Daha eski' (Experience Section 5.3).
  static String experienceDateGroupLabel(
    DateTime date, {
    DateTime? now,
    AppStrings? s,
    bool english = false,
  }) {
    final resolvedStrings =
        s ?? (english ? const AppStrings('en') : const AppStrings('tr'));
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) {
      return resolvedStrings.groupToday;
    }
    if (diffDays <= 7 && diffDays > 0) {
      return resolvedStrings.groupThisWeek;
    }
    if (target.year == today.year && target.month == today.month) {
      return resolvedStrings.groupThisMonth;
    }
    return resolvedStrings.groupOlder;
  }
}

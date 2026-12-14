import '../../domain/models/progress_models.dart';

class TurkishSearch {
  static String normalize(String input) {
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      switch (ch) {
        case 'İ':
        case 'I':
        case 'ı':
        case 'i':
          buffer.write('i');
        case 'Ş':
        case 'ş':
          buffer.write('s');
        case 'Ğ':
        case 'ğ':
          buffer.write('g');
        case 'Ü':
        case 'ü':
          buffer.write('u');
        case 'Ö':
        case 'ö':
          buffer.write('o');
        case 'Ç':
        case 'ç':
          buffer.write('c');
        default:
          buffer.write(ch.toLowerCase());
      }
    }
    return buffer.toString().trim();
  }

  static List<String> tokenize(String query) {
    final norm = normalize(query);
    if (norm.isEmpty) return const [];
    return norm
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();
  }

  /// Searches tasks across all chapters according to Section 8.4 rules:
  /// - Matches: task description, index no, ATA no, chapter name
  /// - Case and Turkish character insensitive
  /// - Multi-word: all words must be present
  static List<TaskWithStatus> searchTasks(
    List<TaskWithStatus> allTasks,
    String query,
  ) {
    final tokens = tokenize(query);
    if (tokens.isEmpty) return const [];

    final tokenBoundaryRegexes = [
      for (final token in tokens)
        RegExp('(^|[^a-z0-9])${RegExp.escape(token)}'),
    ];
    final scored = <({TaskWithStatus item, int score})>[];

    for (final item in allTasks) {
      final descNorm = normalize(item.task.aciklama);
      final chapterNorm = normalize(item.chapter.ad);
      final ataNorm = normalize(item.chapter.ataNo);
      final ataFullNorm = '$ataNorm-00';
      final noNorm = item.task.no.toString();
      final combinedRef = '$ataNorm/$noNorm $ataFullNorm/$noNorm $ataNorm-$noNorm';
      final haystack = '$descNorm $chapterNorm $ataNorm $ataFullNorm $noNorm $combinedRef';

      var matchesAll = true;
      for (final token in tokens) {
        if (!haystack.contains(token)) {
          matchesAll = false;
          break;
        }
      }
      if (!matchesAll) continue;

      var score = 0;
      for (var i = 0; i < tokens.length; i++) {
        final token = tokens[i];
        if (ataNorm == token || ataFullNorm == token) {
          score += 50;
        }
        if (descNorm.startsWith(token)) {
          score += 40;
        } else if (tokenBoundaryRegexes[i].hasMatch(descNorm)) {
          score += 30;
        } else if (descNorm.contains(token)) {
          score += 20;
        }
        if (chapterNorm.contains(token)) {
          score += 15;
        }
      }

      scored.add((item: item, score: score));
    }

    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      final chCmp = a.item.chapter.sira.compareTo(b.item.chapter.sira);
      if (chCmp != 0) return chCmp;
      return a.item.task.no.compareTo(b.item.task.no);
    });

    return scored.map((e) => e.item).toList();
  }

  /// Finds a similar task in the catalog before saving an Extra Task (Section 8.6):
  /// "Bu iş listede var olabilir: Replace HF/VHF com unit (23-00 / 1). Onu mu seçmek istersin?"
  static TaskWithStatus? findSimilarCatalogTask(
    List<TaskWithStatus> allTasks,
    String chapterNo,
    String description,
  ) {
    final rawTokens = tokenize(description)
        .where((w) => w.length >= 3 && !_stopWords.contains(w))
        .toList();
    if (rawTokens.isEmpty) return null;

    final paddedChapter = chapterNo.trim().padLeft(2, '0');
    TaskWithStatus? bestMatch;
    double bestScore = 0;

    for (final item in allTasks) {
      final taskTokens = tokenize(item.task.aciklama)
          .where((w) => w.length >= 3 && !_stopWords.contains(w))
          .toSet();
      if (taskTokens.isEmpty) continue;

      var matchedCount = 0;
      for (final token in rawTokens) {
        if (taskTokens.any((tw) => tw == token || tw.contains(token) || token.contains(tw))) {
          matchedCount++;
        }
      }
      if (matchedCount == 0) continue;

      var ratio = matchedCount / rawTokens.length;
      if (item.chapter.ataNo == paddedChapter) {
        ratio += 0.25;
      }

      if (ratio >= 0.65 && ratio > bestScore) {
        bestScore = ratio;
        bestMatch = item;
      }
    }

    return bestMatch;
  }

  static const Set<String> _stopWords = {
    'the',
    'and',
    'for',
    'with',
    'from',
    'check',
    'inspect',
    'perform',
    'system',
    'aircraft',
  };
}

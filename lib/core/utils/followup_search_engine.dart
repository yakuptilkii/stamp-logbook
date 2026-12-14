import 'dart:math' as math;
import '../../domain/models/followup_models.dart';

class FollowUpSearchHit {
  final FollowUpNoteModel note;
  final int score;
  final String matchedFieldLabel;
  final String snippet;
  final String highlightQuery;

  const FollowUpSearchHit({
    required this.note,
    required this.score,
    required this.matchedFieldLabel,
    required this.snippet,
    required this.highlightQuery,
  });
}

class FollowUpSearchResponse {
  final List<FollowUpSearchHit> hits;
  final String? didYouMeanSuggestion;

  const FollowUpSearchResponse({
    required this.hits,
    this.didYouMeanSuggestion,
  });

  String? get didYouMean => didYouMeanSuggestion;
}

class FollowUpSearchEngine {
  static final Expando<
      ({
        String ataName,
        bool isTr,
        List<_SearchFieldEntry> fields,
        String allTextNorm,
        String allCodesNorm,
      })> _noteCache = Expando();

  /// Metni Türkçe karakterlerden arındırır ve küçük harfe çevirir.
  static String normalizeText(String input) {
    if (input.isEmpty) return '';
    final sb = StringBuffer();
    var lastWasSpace = true;
    for (var i = 0; i < input.length; i++) {
      final cu = input.codeUnitAt(i);
      if (cu <= 32) {
        if (!lastWasSpace) {
          sb.writeCharCode(32);
          lastWasSpace = true;
        }
        continue;
      }
      lastWasSpace = false;
      if (cu >= 65 && cu <= 90) {
        // 'A'..'Z' -> 'a'..'z' (includes 'I' -> 'i')
        sb.writeCharCode(cu + 32);
      } else {
        switch (cu) {
          case 0x0130: // İ
          case 0x0131: // ı
            sb.writeCharCode(105); // i
          case 0x015E: // Ş
          case 0x015F: // ş
            sb.writeCharCode(115); // s
          case 0x011E: // Ğ
          case 0x011F: // ğ
            sb.writeCharCode(103); // g
          case 0x00DC: // Ü
          case 0x00FC: // ü
            sb.writeCharCode(117); // u
          case 0x00D6: // Ö
          case 0x00F6: // ö
            sb.writeCharCode(111); // o
          case 0x00C7: // Ç
          case 0x00E7: // ç
            sb.writeCharCode(99); // c
          case 0x00C2: // Â
          case 0x00E2: // â
            sb.writeCharCode(97); // a
          case 0x00CE: // Î
          case 0x00EE: // î
            sb.writeCharCode(105); // i
          case 0x00DB: //Û
          case 0x00FB: // û
            sb.writeCharCode(117); // u
          default:
            sb.writeCharCode(cu);
        }
      }
    }
    final res = sb.toString();
    if (res.endsWith(' ')) {
      return res.substring(0, res.length - 1);
    }
    return res;
  }

  /// Kodları ve parça numaralarını normalize eder: tire, boşluk, nokta ve eğik çizgileri kaldırır.
  /// Örn: "21-51-51", "21.51.51" ve "21 51 51" -> "215151"
  /// Örn: "3291578-4" ve "3291578 4" -> "32915784"
  static String normalizeCode(String input) {
    if (input.isEmpty) return '';
    return _stripCodeSeparators(normalizeText(input));
  }

  static String _stripCodeSeparators(String s) {
    if (s.isEmpty) return '';
    final sb = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      // '-', ' ', '\t', '\n', '\r', '.', '/', ':', '#', '_'
      if (c == 45 ||
          c == 32 ||
          c == 9 ||
          c == 10 ||
          c == 13 ||
          c == 46 ||
          c == 47 ||
          c == 58 ||
          c == 35 ||
          c == 95) {
        continue;
      }
      sb.writeCharCode(c);
    }
    return sb.toString();
  }

  /// Veritabanına kaydedilecek `search_text_norm` ve `search_codes_norm` alanlarını üretir.
  static ({String searchTextNorm, String searchCodesNorm})
      buildIndexedColumns(
    FollowUpNoteModel note, {
    String ataChapterName = '',
  }) {
    final textParts = <String>[
      note.title,
      note.ataChapter,
      ataChapterName,
      note.acType,
      note.registration,
      note.station,
      ...note.faultMessages,
      note.symptom,
      note.cause,
      note.solution,
      ...note.references.map((r) => '${r.type.code} ${r.code}'),
      ...note.parts.map((p) => '${p.pn} ${p.snOff} ${p.snOn}'),
      ...note.tags,
    ];
    final rawCombined = textParts.where((s) => s.trim().isNotEmpty).join(' ');
    final searchTextNorm = normalizeText(rawCombined);

    final codeCandidates = <String>[
      note.ataChapter,
      note.acType,
      note.registration,
      ...note.faultMessages,
      ...note.references.map((r) => r.code),
      ...note.references.map((r) => r.display),
      ...note.parts.map((p) => p.pn),
      ...note.parts.map((p) => p.snOff),
      ...note.parts.map((p) => p.snOn),
    ];
    // Ayrıca serbest metin içindeki 21-51-51 veya 3291578-4 benzeri kodları da çıkar
    final inlineCodeRegex = RegExp(
      r'\b[A-Za-z0-9]{2,}(?:[\-.][A-Za-z0-9]+)+\b',
    );
    for (final m in inlineCodeRegex.allMatches(rawCombined)) {
      codeCandidates.add(m.group(0)!);
    }

    final normalizedCodes = codeCandidates
        .map(normalizeCode)
        .where((c) => c.length >= 3)
        .toSet()
        .join(' ');

    return (
      searchTextNorm: searchTextNorm,
      searchCodesNorm: normalizedCodes,
    );
  }

  /// Sorguyu tırnak içi tam ifadeler ve kelimeler olarak ayrıştırır.
  static ({List<String> exactPhrases, List<String> tokens, String collapsedCode})
      parseQuery(String rawQuery) {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      return (exactPhrases: const [], tokens: const [], collapsedCode: '');
    }

    final exactPhrases = <String>[];
    final quoteRegex = RegExp(r'"([^"]+)"');
    final withoutQuotes = trimmed.replaceAllMapped(quoteRegex, (m) {
      final phrase = normalizeText(m.group(1) ?? '');
      if (phrase.isNotEmpty) {
        exactPhrases.add(phrase);
      }
      return ' ';
    });

    final tokens = normalizeText(withoutQuotes)
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final collapsedCode =
        exactPhrases.isEmpty ? normalizeCode(withoutQuotes) : '';

    return (
      exactPhrases: exactPhrases,
      tokens: tokens,
      collapsedCode: collapsedCode,
    );
  }

  /// Tam metin, kod/parça no, kelime başı, tam ifade ve yazım hatası toleranslı arama.
  static FollowUpSearchResponse search(
    List<FollowUpNoteModel> notes,
    String query, {
    Map<String, String> ataNamesByCode = const {},
    FollowUpFilterState? filter,
    bool isTr = true,
    DateTime? now,
  }) {
    final filteredNotes = filter == null
        ? notes
        : notes.where((n) => filter.matches(n, now: now)).toList();

    final parsed = parseQuery(query);
    if (parsed.exactPhrases.isEmpty && parsed.tokens.isEmpty) {
      return FollowUpSearchResponse(
        hits: [
          for (final n in filteredNotes)
            FollowUpSearchHit(
              note: n,
              score: 0,
              matchedFieldLabel: '',
              snippet: n.solutionFirstLine,
              highlightQuery: '',
            ),
        ],
      );
    }

    final hits = <FollowUpSearchHit>[];
    final hasDigitInQuery = RegExp(r'\d').hasMatch(query);
    final phraseRegexes = [
      for (final phrase in parsed.exactPhrases)
        RegExp('(^|[^a-z0-9])${RegExp.escape(phrase)}(\$|[^a-z0-9])'),
    ];
    final tokenInfos = [
      for (final token in parsed.tokens)
        (
          token: token,
          code: normalizeCode(token),
          prefixRegex: RegExp('(^|[^a-z0-9])${RegExp.escape(token)}'),
        ),
    ];

    for (final note in filteredNotes) {
      final ataName = ataNamesByCode[note.ataBaseCode] ?? '';
      var cached = _noteCache[note];
      if (cached == null || cached.ataName != ataName || cached.isTr != isTr) {
        final builtFields = _buildNoteSearchFields(note, ataName, isTr: isTr);
        cached = (
          ataName: ataName,
          isTr: isTr,
          fields: builtFields,
          allTextNorm: builtFields.map((f) => f.norm).join(' '),
          allCodesNorm: [for (final f in builtFields) f.codeNorm].join(' '),
        );
        _noteCache[note] = cached;
      }
      final fields = cached.fields;
      final allTextNorm = cached.allTextNorm;
      final allCodesNorm = cached.allCodesNorm;

      // 1. Tırnak içi tam ifadelerin tümü birebir geçmeli
      var phrasesMatch = true;
      for (var i = 0; i < parsed.exactPhrases.length; i++) {
        final phrase = parsed.exactPhrases[i];
        if (!allTextNorm.contains(phrase) &&
            !phraseRegexes[i].hasMatch(allTextNorm)) {
          phrasesMatch = false;
          break;
        }
      }
      if (!phrasesMatch) continue;

      // 2. Kelime listesindeki tüm kelimeler geçmeli (veya çok kelimeli parça/kod birleşimi eşleşmeli, ör. "3291578 4" -> "3291578-4")
      var allTokensMatch = true;
      for (final ti in tokenInfos) {
        final matchesText = allTextNorm.contains(ti.token);
        final matchesCode =
            ti.code.length >= 2 && allCodesNorm.contains(ti.code);
        if (!matchesText && !matchesCode) {
          allTokensMatch = false;
          break;
        }
      }

      if (!allTokensMatch) {
        // "3291578 4" gibi boşlukla ayrılmış parça/referans numarası kontrolü
        if (hasDigitInQuery &&
            parsed.collapsedCode.length >= 4 &&
            allCodesNorm.contains(parsed.collapsedCode)) {
          allTokensMatch = true;
        }
      }

      if (!allTokensMatch) continue;

      // 3. İlgi puanı ve eşleşen alanı / vurguyu belirle
      var totalScore = 0;
      _SearchFieldEntry? bestField;
      var bestFieldWeight = -1;
      String matchedHighlight = parsed.exactPhrases.isNotEmpty
          ? parsed.exactPhrases.first
          : (parsed.tokens.isNotEmpty ? parsed.tokens.first : query.trim());

      for (final f in fields) {
        if (f.raw.isEmpty) continue;
        var fieldMatched = false;

        for (final phrase in parsed.exactPhrases) {
          if (f.norm.contains(phrase)) {
            fieldMatched = true;
            totalScore += f.weight * 3;
            matchedHighlight = phrase;
          }
        }

        for (final ti in tokenInfos) {
          final token = ti.token;
          final tokenCode = ti.code;
          if (f.norm == token || f.codeNorm == tokenCode) {
            fieldMatched = true;
            totalScore += f.weight * 2 + 25;
          } else if (f.norm.contains(token)) {
            fieldMatched = true;
            if (ti.prefixRegex.hasMatch(f.norm)) {
              totalScore += f.weight * 2 + 15;
            } else {
              totalScore += f.weight;
            }
          } else if (tokenCode.length >= 3 && f.codeNorm.contains(tokenCode)) {
            fieldMatched = true;
            totalScore += f.weight + 18;
          }
        }

        if (!fieldMatched &&
            hasDigitInQuery &&
            parsed.collapsedCode.length >= 4 &&
            f.codeNorm.contains(parsed.collapsedCode)) {
          fieldMatched = true;
          totalScore += f.weight * 2 + 20;
        }

        if (fieldMatched && f.weight > bestFieldWeight) {
          bestFieldWeight = f.weight;
          bestField = f;
        }
      }

      final chosenField = bestField ?? fields.first;
      final snippet = _extractSnippet(
        chosenField.raw,
        matchedHighlight,
      );

      hits.add(
        FollowUpSearchHit(
          note: note,
          score: totalScore,
          matchedFieldLabel: chosenField.label,
          snippet: snippet,
          highlightQuery: matchedHighlight,
        ),
      );
    }

    // Sıralama: sabitleme -> ilgi puanı -> güncellenme tarihi (yeni not öne geçer)
    hits.sort((a, b) {
      if (a.note.isPinned != b.note.isPinned) {
        return a.note.isPinned ? -1 : 1;
      }
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      return b.note.updatedAt.compareTo(a.note.updatedAt);
    });

    // Sonuç çıkmadıysa yazım hatası toleransı (1 harf farkı: "Bunu mu demek istedin?")
    String? suggestion;
    if (hits.isEmpty &&
        parsed.exactPhrases.isEmpty &&
        parsed.tokens.isNotEmpty) {
      suggestion = _findDidYouMeanSuggestion(
        filteredNotes,
        parsed.tokens,
        ataNamesByCode: ataNamesByCode,
      );
    }

    return FollowUpSearchResponse(
      hits: hits,
      didYouMeanSuggestion: suggestion,
    );
  }

  /// Yeni not eklenirken başlık veya arıza mesajı mevcut bir notla eşleşirse benzer notları döndürür.
  static List<FollowUpNoteModel> findSimilarNotes({
    List<FollowUpNoteModel>? existingNotes,
    List<FollowUpNoteModel>? allNotes,
    required String title,
    List<String>? faultMessages,
    String? faultMessage,
    String? excludeNoteId,
  }) {
    final notesPool = existingNotes ?? allNotes ?? const [];
    final resolvedFaults = faultMessages ??
        (faultMessage != null && faultMessage.trim().isNotEmpty
            ? faultMessage
                .split(RegExp(r'[,;\n]+'))
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList()
            : const <String>[]);
    final normMessages = resolvedFaults
        .map(normalizeCode)
        .where((m) => m.length >= 4)
        .toSet();
    final titleTokens = normalizeText(title)
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 3 && !_stopWords.contains(t))
        .toSet();

    if (normMessages.isEmpty && titleTokens.length < 2) {
      return const [];
    }

    final matches = <({FollowUpNoteModel note, int score})>[];
    for (final note in notesPool) {
      if (excludeNoteId != null && note.id == excludeNoteId) continue;

      var score = 0;
      // Arıza mesajı birebir veya içerik olarak eşleşiyorsa yüksek öncelik
      for (final msg in note.faultMessages) {
        final code = normalizeCode(msg);
        if (code.length >= 4 && normMessages.contains(code)) {
          score += 100;
        }
      }

      if (titleTokens.isNotEmpty) {
        final otherTokens = normalizeText(
          '${note.title} ${note.faultMessages.join(' ')}',
        ).split(RegExp(r'\s+')).where((t) => t.length >= 3).toSet();
        var common = 0;
        for (final t in titleTokens) {
          if (otherTokens.contains(t)) common++;
        }
        if (common >= 2 ||
            (titleTokens.length == 2 && common == 2) ||
            (titleTokens.isNotEmpty && common / titleTokens.length >= 0.65)) {
          score += common * 25;
        }
      }

      if (score >= 50) {
        matches.add((note: note, score: score));
      }
    }

    matches.sort((a, b) => b.score.compareTo(a.score));
    return matches.take(5).map((e) => e.note).toList();
  }

  static List<_SearchFieldEntry> _buildNoteSearchFields(
    FollowUpNoteModel note,
    String ataName, {
    required bool isTr,
  }) {
    return [
      _SearchFieldEntry(
        label: isTr ? 'Başlık' : 'Title',
        raw: note.title,
        weight: 100,
      ),
      _SearchFieldEntry(
        label: isTr ? 'Arıza mesajı' : 'Fault message',
        raw: note.faultMessages.join(' · '),
        weight: 95,
      ),
      _SearchFieldEntry(
        label: isTr ? 'Parça No' : 'Part No',
        raw: note.parts.map((p) => p.display).join(' · '),
        weight: 85,
      ),
      _SearchFieldEntry(
        label: isTr ? 'Referans' : 'Reference',
        raw: note.references.map((r) => r.display).join(' · '),
        weight: 80,
      ),
      _SearchFieldEntry(
        label: isTr ? 'Çözüm' : 'Solution',
        raw: note.solution,
        weight: 65,
      ),
      _SearchFieldEntry(
        label: isTr ? 'Neden' : 'Cause',
        raw: note.cause,
        weight: 55,
      ),
      _SearchFieldEntry(
        label: isTr ? 'Belirti' : 'Symptom',
        raw: note.symptom,
        weight: 50,
      ),
      _SearchFieldEntry(
        label: isTr ? 'Etiket' : 'Tag',
        raw: note.tags.map((t) => '#$t').join(' '),
        weight: 45,
      ),
      _SearchFieldEntry(
        label: 'ATA',
        raw: 'ATA ${note.ataChapter} $ataName'.trim(),
        weight: 40,
      ),
      _SearchFieldEntry(
        label: isTr ? 'Uçak / Tescil' : 'Aircraft / Reg',
        raw: '${note.acType} ${note.registration} ${note.station}'.trim(),
        weight: 35,
      ),
    ];
  }

  static String _extractSnippet(String rawText, String queryToken) {
    final singleLine = rawText.replaceAll('\n', ' ').trim();
    if (singleLine.length <= 90) return singleLine;
    final normRaw = normalizeText(singleLine);
    final normQ = normalizeText(queryToken);
    final idx = normQ.isEmpty ? -1 : normRaw.indexOf(normQ);
    if (idx <= 20) {
      return '${singleLine.substring(0, math.min(90, singleLine.length))}…';
    }
    final start = math.max(0, idx - 22);
    final end = math.min(singleLine.length, idx + normQ.length + 50);
    final prefix = start > 0 ? '…' : '';
    final suffix = end < singleLine.length ? '…' : '';
    return '$prefix${singleLine.substring(start, end)}$suffix';
  }

  static String? _findDidYouMeanSuggestion(
    List<FollowUpNoteModel> notes,
    List<String> queryTokens, {
    required Map<String, String> ataNamesByCode,
  }) {
    final vocabulary = <String>{};
    for (final n in notes) {
      final ataName = ataNamesByCode[n.ataBaseCode] ?? '';
      final words = normalizeText(
        '${n.title} ${n.faultMessages.join(' ')} ${n.symptom} ${n.cause} ${n.solution} ${n.tags.join(' ')} $ataName',
      ).split(RegExp(r'[^a-z0-9]+'));
      for (final w in words) {
        if (w.length >= 4) vocabulary.add(w);
      }
    }
    if (vocabulary.isEmpty) return null;

    var changed = false;
    final corrected = <String>[];
    for (final token in queryTokens) {
      if (token.length < 4 || vocabulary.contains(token)) {
        corrected.add(token);
        continue;
      }
      String? bestWord;
      for (final cand in vocabulary) {
        if ((cand.length - token.length).abs() > 1) continue;
        if (_levenshteinDistanceAtMost1(token, cand)) {
          bestWord = cand;
          break;
        }
      }
      if (bestWord != null) {
        changed = true;
        corrected.add(bestWord);
      } else {
        corrected.add(token);
      }
    }
    return changed ? corrected.join(' ') : null;
  }

  static bool _levenshteinDistanceAtMost1(String a, String b) {
    if (a == b) return true;
    final la = a.length;
    final lb = b.length;
    if ((la - lb).abs() > 1) return false;

    if (la == lb) {
      var diffs = 0;
      for (var i = 0; i < la; i++) {
        if (a.codeUnitAt(i) != b.codeUnitAt(i)) {
          diffs++;
          if (diffs > 1) return false;
        }
      }
      return diffs == 1;
    }

    final shorter = la < lb ? a : b;
    final longer = la < lb ? b : a;
    var i = 0;
    var j = 0;
    var skipped = false;
    while (i < shorter.length && j < longer.length) {
      if (shorter.codeUnitAt(i) == longer.codeUnitAt(j)) {
        i++;
        j++;
      } else {
        if (skipped) return false;
        skipped = true;
        j++;
      }
    }
    return true;
  }

  static const Set<String> _stopWords = {
    'the',
    'and',
    'for',
    'with',
    'check',
    'fault',
    'ariza',
    'arıza',
    'olan',
    'icin',
  };
}

class _SearchFieldEntry {
  static final Map<String, ({String norm, String codeNorm})> _rawCache = {};

  final String label;
  final String raw;
  final String norm;
  final String codeNorm;
  final int weight;

  factory _SearchFieldEntry({
    required String label,
    required String raw,
    required int weight,
  }) {
    if (raw.isEmpty) {
      return _SearchFieldEntry._(
        label: label,
        raw: '',
        norm: '',
        codeNorm: '',
        weight: weight,
      );
    }
    var pair = _rawCache[raw];
    if (pair == null) {
      if (_rawCache.length > 4096) {
        _rawCache.clear();
      }
      final norm = FollowUpSearchEngine.normalizeText(raw);
      final codeNorm = FollowUpSearchEngine._stripCodeSeparators(norm);
      pair = (norm: norm, codeNorm: codeNorm);
      _rawCache[raw] = pair;
    }
    return _SearchFieldEntry._(
      label: label,
      raw: raw,
      norm: pair.norm,
      codeNorm: pair.codeNorm,
      weight: weight,
    );
  }

  const _SearchFieldEntry._({
    required this.label,
    required this.raw,
    required this.norm,
    required this.codeNorm,
    required this.weight,
  });
}

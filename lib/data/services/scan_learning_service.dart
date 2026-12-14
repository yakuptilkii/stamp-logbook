import 'dart:convert';

import 'document_profile_registry.dart';
import 'ocr_service.dart';

/// Faz 7: Kullanıcının onay ekranında yaptığı düzeltmeleri ve sık kullanılan
/// eşleşmeleri cihazda saklayıp sonraki taramalara yansıtır.
class ScanLearningState {
  /// Etiket -> alan eşlemesi için aday sayaçları ("normLabel|fieldKey" -> count).
  final Map<String, int> labelVotes;

  /// En az 2 oyla onaylanmış kalıcı etiket takma adları (normLabel -> fieldKey).
  final Map<String, String> learnedLabelAliases;

  /// Mühür kodu -> onaylayıcı adı/ID eşlemesi ("DMO 4239" -> "sup_id").
  final Map<String, String> stampToSupervisorId;

  /// Kullanıcının son girdiği istasyon kodları (IST, AYT, ...).
  final List<String> frequentStations;

  const ScanLearningState({
    this.labelVotes = const {},
    this.learnedLabelAliases = const {},
    this.stampToSupervisorId = const {},
    this.frequentStations = const [],
  });

  factory ScanLearningState.fromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const ScanLearningState();
    try {
      final map = json.decode(raw) as Map<String, dynamic>;
      return ScanLearningState(
        labelVotes: {
          for (final e in ((map['labelVotes'] as Map?) ?? const {}).entries)
            e.key.toString(): (e.value as num).toInt(),
        },
        learnedLabelAliases: {
          for (final e
              in ((map['learnedLabelAliases'] as Map?) ?? const {}).entries)
            e.key.toString(): e.value.toString(),
        },
        stampToSupervisorId: {
          for (final e
              in ((map['stampToSupervisorId'] as Map?) ?? const {}).entries)
            e.key.toString(): e.value.toString(),
        },
        frequentStations:
            ((map['frequentStations'] as List<dynamic>?) ?? const [])
                .map((e) => e.toString())
                .toList(),
      );
    } catch (_) {
      return const ScanLearningState();
    }
  }

  String toJsonString() {
    return json.encode({
      'labelVotes': labelVotes,
      'learnedLabelAliases': learnedLabelAliases,
      'stampToSupervisorId': stampToSupervisorId,
      'frequentStations': frequentStations,
    });
  }

  /// Kullanıcının onay ekranında yaptığı bir düzeltmeyi kaydeder.
  /// Aynı form etiketinden ikinci kez aynı alana düzeltme yapıldığında
  /// profil kuralı kalıcı hâle gelir (Faz 7).
  ScanLearningState recordCorrection({
    required OcrResult? ocr,
    required String fieldKey,
    required String savedValue,
  }) {
    final trimmed = savedValue.trim();
    if (trimmed.isEmpty) return this;

    final nextVotes = Map<String, int>.from(labelVotes);
    final nextAliases = Map<String, String>.from(learnedLabelAliases);
    final nextStations = List<String>.from(frequentStations);

    if (fieldKey == 'location' && RegExp(r'^[A-Z]{3}$').hasMatch(trimmed.toUpperCase())) {
      final upper = trimmed.toUpperCase();
      nextStations.remove(upper);
      nextStations.insert(0, upper);
      if (nextStations.length > 20) nextStations.removeLast();
    }

    if (ocr != null && ocr.lines.isNotEmpty) {
      final normSaved = trimmed.toUpperCase();
      for (var i = 0; i < ocr.lines.length; i++) {
        final line = ocr.lines[i];
        if (line.text.toUpperCase().contains(normSaved)) {
          // Aynı satırda sol komşu ya da hemen üst satırdaki etiket adayını bul.
          OcrLine? nearestLabel;
          var bestDist = 1e9;
          for (final other in ocr.lines) {
            if (identical(other, line)) continue;
            final sameRowLeft =
                (other.box.center.dy - line.box.center.dy).abs() <
                        line.box.height &&
                    other.box.right <= line.box.left + 8;
            final aboveCol = other.box.bottom <= line.box.top + 8 &&
                (line.box.top - other.box.bottom) < line.box.height * 2.5 &&
                (other.box.center.dx - line.box.center.dx).abs() < 120;
            if (sameRowLeft || aboveCol) {
              final d = (other.box.center - line.box.center).distance;
              if (d < bestDist) {
                bestDist = d;
                nearestLabel = other;
              }
            }
          }
          if (nearestLabel != null) {
            final cleanLabel =
                DocumentProfilesConfig.normalizeLabelToken(nearestLabel.text);
            if (cleanLabel.length >= 2 && cleanLabel.length <= 24) {
              final voteKey = '$cleanLabel|$fieldKey';
              final votes = (nextVotes[voteKey] ?? 0) + 1;
              nextVotes[voteKey] = votes;
              if (votes >= 2) {
                nextAliases[cleanLabel] = fieldKey;
              }
            }
          }
          break;
        }
      }
    }

    return ScanLearningState(
      labelVotes: nextVotes,
      learnedLabelAliases: nextAliases,
      stampToSupervisorId: stampToSupervisorId,
      frequentStations: nextStations,
    );
  }

  ScanLearningState recordStampSupervisor({
    required String? stampCode,
    required String supervisorId,
  }) {
    final cleanStamp = (stampCode ?? '').trim().toUpperCase();
    if (cleanStamp.isEmpty || supervisorId.trim().isEmpty) return this;
    final nextMap = Map<String, String>.from(stampToSupervisorId);
    nextMap[cleanStamp] = supervisorId;
    return ScanLearningState(
      labelVotes: labelVotes,
      learnedLabelAliases: learnedLabelAliases,
      stampToSupervisorId: nextMap,
      frequentStations: frequentStations,
    );
  }
}

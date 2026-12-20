import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/character_curve.dart';
import 'package:life_game/core/domain/character_unlock_catalog.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';

class PointAwardRequest {
  const PointAwardRequest({
    required this.skillXp,
    required this.characterXp,
    required this.source,
    required this.weight,
    required this.idempotencyKey,
    required this.dayKey,
    required this.at,
    this.skillId,
    this.skillKindKey,
  });

  final int skillXp;
  final int characterXp;
  final PointsSourceEnum source;
  final int weight;
  final String idempotencyKey;
  final String dayKey;
  final int at;
  final String? skillId;
  final String? skillKindKey;
}

class PointsAwardResult {
  const PointsAwardResult({
    required this.beforeXp,
    required this.afterXp,
    required this.beforeLevel,
    required this.afterLevel,
    required this.beforePiece,
    required this.afterPiece,
    required this.unlockedItems,
    required this.isDuplicate,
  });

  final int beforeXp;
  final int afterXp;
  final int beforeLevel;
  final int afterLevel;
  final ChessPieceEnum beforePiece;
  final ChessPieceEnum afterPiece;
  final List<CharacterUnlockItem> unlockedItems;
  final bool isDuplicate;

  bool get didLevelUp => afterLevel > beforeLevel && !isDuplicate;
  bool get didChangePiece => beforePiece != afterPiece && !isDuplicate;
}

class PointsService {
  PointsService({
    required this._progressRepository,
    required this._pointsRepository,
    required this._clock,
  });

  final ProgressRepository _progressRepository;
  final PointsRepository _pointsRepository;
  final GuardedClock _clock;
  Future<void> _mutationTail = Future<void>.value();

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _mutationTail = _mutationTail.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<PointsAwardResult> award({
    required int skillXp,
    required int characterXp,
    required PointsSourceEnum source,
    required int weight,
    required String idempotencyKey,
    String? skillId,
    String? skillKindKey,
  }) => _serialize(
    () => _award(
      skillXp: skillXp,
      characterXp: characterXp,
      source: source,
      weight: weight,
      idempotencyKey: idempotencyKey,
      skillId: skillId,
      skillKindKey: skillKindKey,
    ),
  );

  Future<List<PointsAwardResult>> awardMany({
    required List<PointAwardRequest> awards,
    Future<void> Function(int beforeCharacterXp)? beforeCommit,
  }) => _serialize(() => _awardMany(awards, beforeCommit: beforeCommit));

  Future<List<PointsAwardResult>> _awardMany(
    List<PointAwardRequest> awards, {
    Future<void> Function(int beforeCharacterXp)? beforeCommit,
  }) async {
    if (awards.isEmpty) return const [];

    final keys = <String>{};
    for (final award in awards) {
      _validateAward(
        skillXp: award.skillXp,
        characterXp: award.characterXp,
        weight: award.weight,
        idempotencyKey: award.idempotencyKey,
      );
      if (award.at <= 0) {
        throw ArgumentError.value(award.at, 'at', 'must be positive');
      }
      DayKey.parse(award.dayKey);
      if (!keys.add(award.idempotencyKey)) {
        throw ArgumentError('Duplicate idempotency key in award batch.');
      }
    }

    final existingEntries = <String, PointsEntryModel>{};
    for (final award in awards) {
      final existing = _pointsRepository.getByIdempotencyKey(
        award.idempotencyKey,
      );
      if (existing == null) continue;
      if (!_matchesBatchRequest(existing, award)) {
        throw StateError(
          'Idempotency key ${award.idempotencyKey} is already used by a different XP award.',
        );
      }
      existingEntries[award.idempotencyKey] = existing;
    }
    final current = _progressRepository.getCurrent() ?? _initialProgress();
    final totalBeforeBatch = _pointsRepository.totalCharacterXp;
    final alreadyPersistedBatchXp = existingEntries.values.fold<int>(
      0,
      (total, entry) => total + entry.characterXp,
    );
    final beforeCharacterXp = (totalBeforeBatch - alreadyPersistedBatchXp)
        .clamp(0, totalBeforeBatch)
        .toInt();

    // Persist the caller's recovery snapshot while the points mutation queue
    // is still held and before any new ledger entry is written. SessionService
    // uses this to make a Level Up event recoverable after an interrupted save.
    await beforeCommit?.call(beforeCharacterXp);

    var runningXp = totalBeforeBatch;
    final entries = <String, PointsEntryModel>{};
    final results = <PointsAwardResult>[];

    for (final award in awards) {
      final existing = existingEntries[award.idempotencyKey];
      if (existing != null) {
        results.add(
          _result(beforeXp: runningXp, afterXp: runningXp, duplicate: true),
        );
        continue;
      }

      entries[award.idempotencyKey] = PointsEntryModel.fromSource(
        dayKey: award.dayKey,
        at: award.at,
        source: award.source,
        skillId: award.skillId,
        skillKindKey: award.skillKindKey,
        skillXp: award.skillXp,
        characterXp: award.characterXp,
        weight: award.weight,
      );
      final nextXp = runningXp + award.characterXp;
      results.add(_result(beforeXp: runningXp, afterXp: nextXp));
      runningXp = nextXp;
    }

    final snapshotTimestamp =
        _clock.stamp().toUtc().millisecondsSinceEpoch;
    if (entries.isNotEmpty) {
      await _pointsRepository.saveAll(entries);
    }
    if (entries.isNotEmpty || existingEntries.isNotEmpty) {
      await _tryUpdateProgressSnapshot(
        fallback: current,
        totalCharacterXp: runningXp,
        timestamp: snapshotTimestamp,
      );
    }
    return List.unmodifiable(results);
  }

  bool _matchesBatchRequest(
    PointsEntryModel existing,
    PointAwardRequest request,
  ) =>
      existing.dayKey == request.dayKey &&
      existing.sourceKey == request.source.name &&
      existing.skillId == request.skillId &&
      (existing.skillKindKey == null ||
          request.skillKindKey == null ||
          existing.skillKindKey == request.skillKindKey) &&
      existing.skillXp == request.skillXp &&
      existing.characterXp == request.characterXp &&
      existing.weight == request.weight;

  void _validateAward({
    required int skillXp,
    required int characterXp,
    required int weight,
    required String idempotencyKey,
  }) {
    if (skillXp < 0 || characterXp < 0 || (skillXp == 0 && characterXp == 0)) {
      throw ArgumentError('XP must be non-negative and not both zero.');
    }
    if (![1, 2, 3].contains(weight)) {
      throw ArgumentError.value(weight, 'weight', 'must be 1, 2 or 3');
    }
    if (idempotencyKey.trim().isEmpty) {
      throw ArgumentError.value(idempotencyKey, 'idempotencyKey');
    }
  }

  Future<PointsAwardResult> _award({
    required int skillXp,
    required int characterXp,
    required PointsSourceEnum source,
    required int weight,
    required String idempotencyKey,
    String? skillId,
    String? skillKindKey,
  }) async {
    _validateAward(
      skillXp: skillXp,
      characterXp: characterXp,
      weight: weight,
      idempotencyKey: idempotencyKey,
    );

    final duplicate = _pointsRepository.getByIdempotencyKey(idempotencyKey);
    if (duplicate != null) {
      if (duplicate.skillXp != skillXp ||
          duplicate.characterXp != characterXp ||
          duplicate.sourceKey != source.name ||
          duplicate.weight != weight ||
          duplicate.skillId != skillId ||
          (duplicate.skillKindKey != null &&
              skillKindKey != null &&
              duplicate.skillKindKey != skillKindKey)) {
        throw StateError(
          'Idempotency key $idempotencyKey is already used by a different XP award.',
        );
      }
      final currentXp = _pointsRepository.totalCharacterXp;
      final current = _progressRepository.getCurrent() ?? _initialProgress();
      await _tryUpdateProgressSnapshot(
        fallback: current,
        totalCharacterXp: currentXp,
        timestamp: duplicate.at,
      );
      return _result(
        beforeXp: currentXp,
        afterXp: currentXp,
        duplicate: true,
      );
    }

    final current = _progressRepository.getCurrent() ?? _initialProgress();
    final beforeXp = _pointsRepository.totalCharacterXp;
    final stampedAt = _clock.stamp();

    final entry = PointsEntryModel.fromSource(
      dayKey: DayKey.of(stampedAt),
      at: stampedAt.toUtc().millisecondsSinceEpoch,
      source: source,
      skillId: skillId,
      skillKindKey: skillKindKey,
      skillXp: skillXp,
      characterXp: characterXp,
      weight: weight,
    );

    try {
      await _pointsRepository.save(idempotencyKey, entry);
    } catch (error, stackTrace) {
      // A storage adapter can report an error after the underlying write has
      // reached disk. Verify the idempotency key before asking the user to
      // retry, otherwise a second tap could award the same manual XP again.
      PointsEntryModel? persisted;
      try {
        persisted = _pointsRepository.getByIdempotencyKey(idempotencyKey);
      } catch (_) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      final committed = persisted != null &&
          persisted.skillXp == skillXp &&
          persisted.characterXp == characterXp &&
          persisted.sourceKey == source.name &&
          persisted.weight == weight &&
          persisted.skillId == skillId &&
          (persisted.skillKindKey == null ||
              skillKindKey == null ||
              persisted.skillKindKey == skillKindKey);
      if (!committed) Error.throwWithStackTrace(error, stackTrace);
    }
    final afterXp = beforeXp + characterXp;
    final timestamp = stampedAt.toUtc().millisecondsSinceEpoch;
    await _tryUpdateProgressSnapshot(
      fallback: current,
      totalCharacterXp: afterXp,
      timestamp: timestamp,
    );

    return _result(beforeXp: beforeXp, afterXp: afterXp);
  }

  Future<ProgressModel> rebuild() => _serialize(_rebuild);

  Future<ProgressModel> _rebuild() async {
    final now = _clock.now().toUtc().millisecondsSinceEpoch;
    final latestLedgerAt = _pointsRepository.latestAt ?? 0;
    final fallback = _initialProgress();
    final rebuilt = await _progressRepository.update(
      fallback: fallback,
      transform: (latest) {
        final lastKnownAt = [
          latest.lastKnownAt,
          latestLedgerAt,
          now,
        ].reduce((a, b) => a > b ? a : b);
        return latest.copyWith(
          totalCharacterXp: _pointsRepository.totalCharacterXp,
          lastKnownAt: lastKnownAt,
        );
      },
    );
    _clock.restore(
      DateTime.fromMillisecondsSinceEpoch(rebuilt.lastKnownAt, isUtc: true),
    );
    return rebuilt;
  }

  /// The points ledger is the source of truth. ProgressModel is a cached
  /// projection (the attention balance and other fields live there), so a
  /// projection write must not turn an already-committed XP award into a
  /// reported failure. Startup's SeedService.rebuild repairs this projection.
  Future<void> _tryUpdateProgressSnapshot({
    required ProgressModel fallback,
    required int totalCharacterXp,
    required int timestamp,
  }) async {
    try {
      await _progressRepository.update(
        fallback: fallback,
        transform: (latest) => latest.copyWith(
          totalCharacterXp: totalCharacterXp,
          lastKnownAt: latest.lastKnownAt > timestamp
              ? latest.lastKnownAt
              : timestamp,
        ),
      );
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game points service',
          context: ErrorDescription(
            'while updating the cached progress snapshot after the points ledger was committed',
          ),
          informationCollector: () => [
            DiagnosticsProperty<int>(
              'authoritative total Character XP',
              totalCharacterXp,
            ),
          ],
        ),
      );
    }
  }

  ProgressModel _initialProgress() => ProgressModel(
    totalCharacterXp: 0,
    attention: EconomyConfig.initialAttention,
    lastKnownAt: _clock.now().toUtc().millisecondsSinceEpoch,
  );

  PointsAwardResult _result({
    required int beforeXp,
    required int afterXp,
    bool duplicate = false,
  }) {
    final beforeLevel = CharacterCurve.levelFor(beforeXp);
    final afterLevel = CharacterCurve.levelFor(afterXp);
    return PointsAwardResult(
      beforeXp: beforeXp,
      afterXp: afterXp,
      beforeLevel: beforeLevel,
      afterLevel: afterLevel,
      beforePiece: CharacterCurve.pieceFor(beforeLevel),
      afterPiece: CharacterCurve.pieceFor(afterLevel),
      unlockedItems: duplicate
          ? const []
          : CharacterUnlockCatalog.unlockedBetween(beforeLevel, afterLevel),
      isDuplicate: duplicate,
    );
  }
}

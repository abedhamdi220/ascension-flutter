import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/services/points_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDirectory;
  late Box<ProgressModel> progressBox;
  late Box<PointsEntryModel> pointsBox;
  late Box<AttentionRecordModel> attentionBox;
  late ProgressRepository progressRepository;
  late PointsService pointsService;
  late AttentionService attentionService;
  late GuardedClock clock;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-progress-services-',
    );
    Hive.init(tempDirectory.path);

    if (!Hive.isAdapterRegistered(HiveTypeIds.progress)) {
      Hive.registerAdapter(ProgressModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.pointsEntry)) {
      Hive.registerAdapter(PointsEntryModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.attentionRecord)) {
      Hive.registerAdapter(AttentionRecordModelAdapter());
    }

    progressBox = await Hive.openBox<ProgressModel>(BoxNames.progress);
    pointsBox = await Hive.openBox<PointsEntryModel>(BoxNames.ledger);
    attentionBox = await Hive.openBox<AttentionRecordModel>(
      BoxNames.attentionLog,
    );

    progressRepository = ProgressRepository(progressBox);
    final pointsRepository = PointsRepository(pointsBox);
    final attentionRepository = AttentionRepository(attentionBox);
    clock = GuardedClock(ManualClock(DateTime(2026, 12, 12, 12)));
    final ids = IdGenerator(clock: clock, random: Random(19));

    pointsService = PointsService(
      progressRepository: progressRepository,
      pointsRepository: pointsRepository,
      clock: clock,
    );
    attentionService = AttentionService(
      progressRepository: progressRepository,
      attentionRepository: attentionRepository,
      preferences: PreferencesManager(await SharedPreferences.getInstance()),
      clock: clock,
      idGenerator: ids,
    );

    await progressRepository.save(
      ProgressModel(
        totalCharacterXp: 0,
        attention: 100,
        lastKnownAt: clock.now().toUtc().millisecondsSinceEpoch,
      ),
    );
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test('concurrent XP award and Spend preserve both progress fields', () async {
    await Future.wait<Object>([
      pointsService.award(
        skillXp: 100,
        characterXp: 100,
        source: PointsSourceEnum.skillSession,
        weight: 1,
        idempotencyKey: 'skill-session:1',
        skillId: 'skill-1',
      ),
      attentionService.apply(
        event: AttentionEventEnum.spend,
        delta: -25,
        detail: 'Deep Reading',
        operationKey: 'spend:session-1',
        durationSeconds: 30 * 60,
      ),
    ]);

    final persisted = progressRepository.getCurrent();
    expect(persisted?.totalCharacterXp, 100);
    expect(persisted?.attention, 75);
  });
}

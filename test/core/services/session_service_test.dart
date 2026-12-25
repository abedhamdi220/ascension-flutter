import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/session_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/session_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/services/points_service.dart';
import 'package:life_game/core/services/session_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;
  late Box<SkillModel> skillBox;
  late Box<SessionModel> sessionBox;
  late Box<PointsEntryModel> pointsBox;
  late Box<ProgressModel> progressBox;
  late Box<AttentionRecordModel> attentionBox;
  late PreferencesManager preferences;
  late GuardedClock clock;
  late ManualClock manualClock;
  late SkillRepository skillRepository;
  late SessionRepository sessionRepository;
  late PointsRepository pointsRepository;
  late ProgressRepository progressRepository;
  late AttentionRepository attentionRepository;
  late PointsService pointsService;
  late AttentionService attentionService;
  late SessionService sessionService;
  late SessionService Function() createSessionService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-session-service-',
    );
    Hive.init(tempDirectory.path);
    _registerAdapter<SkillModel>(HiveTypeIds.skill, SkillModelAdapter());
    _registerAdapter<SessionModel>(HiveTypeIds.session, SessionModelAdapter());
    _registerAdapter<PointsEntryModel>(
      HiveTypeIds.pointsEntry,
      PointsEntryModelAdapter(),
    );
    _registerAdapter<ProgressModel>(
      HiveTypeIds.progress,
      ProgressModelAdapter(),
    );
    _registerAdapter<AttentionRecordModel>(
      HiveTypeIds.attentionRecord,
      AttentionRecordModelAdapter(),
    );

    skillBox = await Hive.openBox<SkillModel>(BoxNames.skill);
    sessionBox = await Hive.openBox<SessionModel>(BoxNames.session);
    pointsBox = await Hive.openBox<PointsEntryModel>(BoxNames.ledger);
    progressBox = await Hive.openBox<ProgressModel>(BoxNames.progress);
    attentionBox = await Hive.openBox<AttentionRecordModel>(
      BoxNames.attentionLog,
    );

    manualClock = ManualClock(DateTime(2026, 12, 12, 10));
    clock = GuardedClock(manualClock);
    preferences = PreferencesManager(await SharedPreferences.getInstance());
    skillRepository = SkillRepository(skillBox);
    sessionRepository = SessionRepository(sessionBox);
    pointsRepository = PointsRepository(pointsBox);
    progressRepository = ProgressRepository(progressBox);
    attentionRepository = AttentionRepository(attentionBox);
    final idGenerator = IdGenerator(clock: clock, random: Random(23));
    await progressRepository.save(
      ProgressModel(
        totalCharacterXp: 0,
        attention: 50,
        lastKnownAt: clock.now().toUtc().millisecondsSinceEpoch,
      ),
    );
    pointsService = PointsService(
      progressRepository: progressRepository,
      pointsRepository: pointsRepository,
      clock: clock,
    );
    attentionService = AttentionService(
      progressRepository: progressRepository,
      attentionRepository: attentionRepository,
      preferences: preferences,
      clock: clock,
      idGenerator: idGenerator,
    );
    createSessionService = () => SessionService(
      preferences: preferences,
      skillRepository: skillRepository,
      sessionRepository: sessionRepository,
      pointsRepository: pointsRepository,
      pointsService: pointsService,
      attentionService: attentionService,
      clock: clock,
      idGenerator: idGenerator,
    );
    sessionService = createSessionService();
    await skillRepository.save(_skill('session-skill'));
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  group('ActiveSkillSession persisted payload validation', () {
    test('accepts a completion plan that matches the frozen session', () {
      final startedAt = DateTime(2026, 12, 12, 10).millisecondsSinceEpoch;
      final endedAt = startedAt + 600 * 1000;
      final value = ActiveSkillSession(
        id: 'session-valid',
        skillId: 'session-skill',
        startedAt: startedAt,
        carrySecondsAtStart: 0,
        pausedAt: endedAt,
        activity: null,
        activityKey: null,
        completionPlan: SessionCompletionPlan(
          requestedWeight: 2,
          appliedWeight: 2,
          completedBlocks: 1,
          remainderSeconds: 0,
          dayKey: '2026-12-12',
          endedAt: endedAt,
          activeSeconds: 600,
          skillXp: 2,
          characterXp: 2,
          characterXpPerBlock: 2,
        ),
      );

      final decoded = ActiveSkillSession.fromJson(
        jsonDecode(jsonEncode(value.toJson())) as Map<String, dynamic>,
      );

      expect(decoded.id, 'session-valid');
      expect(decoded.completionPlan?.completedBlocks, 1);
      expect(decoded.completionPlan?.skillXp, 2);
    });

    test('rejects a plan whose active seconds do not match elapsed time', () {
      final startedAt = DateTime(2026, 12, 12, 10).millisecondsSinceEpoch;
      final endedAt = startedAt + 600 * 1000;
      final json = _activeJson(
        startedAt: startedAt,
        endedAt: endedAt,
        activeSeconds: 601,
        completedBlocks: 1,
        remainderSeconds: 1,
        skillXp: 1,
        characterXp: 1,
      );

      expect(
        () => ActiveSkillSession.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });

    test(
      'rejects a plan whose carried seconds disagree with its remainder',
      () {
        final startedAt = DateTime(2026, 12, 12, 10).millisecondsSinceEpoch;
        final endedAt = startedAt + 600 * 1000;
        final json = _activeJson(
          startedAt: startedAt,
          endedAt: endedAt,
          activeSeconds: 600,
          completedBlocks: 1,
          remainderSeconds: 10,
          skillXp: 1,
          characterXp: 1,
        );

        expect(
          () => ActiveSkillSession.fromJson(json),
          throwsA(isA<FormatException>()),
        );
      },
    );

    test('rejects paused seconds longer than the persisted wall duration', () {
      final startedAt = DateTime(2026, 12, 12, 10).millisecondsSinceEpoch;
      final json = <String, dynamic>{
        'id': 'session-invalid-pause',
        'skillId': 'session-skill',
        'startedAt': startedAt,
        'carrySecondsAtStart': 0,
        'pausedAt': startedAt + 60 * 1000,
        'pausedSeconds': 61,
        'completionPlan': null,
        'activity': null,
        'activityKey': null,
      };

      expect(
        () => ActiveSkillSession.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects active duration beyond the unfinished-session cap', () {
      final startedAt = DateTime(2026, 12, 12, 10).millisecondsSinceEpoch;
      final endedAt = startedAt + (4 * 60 * 60 + 1) * 1000;
      final json = _activeJson(
        startedAt: startedAt,
        endedAt: endedAt,
        activeSeconds: 4 * 60 * 60 + 1,
        completedBlocks: 24,
        remainderSeconds: 1,
        skillXp: 24,
        characterXp: 24,
      );

      expect(
        () => ActiveSkillSession.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });
  });

  test(
    'a selected custom activity must still belong to the current skill',
    () async {
      await skillRepository.save(
        _skill('session-skill', customActivities: const ['Study']),
      );

      await expectLater(
        sessionService.startSession(
          skillId: 'session-skill',
          activity: 'Study',
          activityKey: 'skill:another-skill|study',
        ),
        throwsA(isA<StateError>()),
      );
      expect(sessionService.activeSession, isNull);

      final session = await sessionService.startSession(
        skillId: 'session-skill',
        activity: 'Study',
        activityKey: 'skill:session-skill|study',
      );
      expect(session.activity, 'Study');
      expect(session.activityKey, 'skill:session-skill|study');
    },
  );

  test(
    'a Foundation activity must use a preset from its own root skill',
    () async {
      await skillRepository.save(
        SkillModel.fromKind(
          id: 'foundation-muscles',
          kind: SkillKindEnum.foundation,
          name: 'Muscles',
          order: 0,
          remainderSeconds: 0,
          customActivities: const [],
          createdAt: 1,
          systemKey: 'muscles',
        ),
      );

      await expectLater(
        sessionService.startSession(
          skillId: 'foundation-muscles',
          activity: 'Cycling',
          activityKey: 'foundation:heart|cycling',
        ),
        throwsA(isA<StateError>()),
      );
      expect(sessionService.activeSession, isNull);

      final session = await sessionService.startSession(
        skillId: 'foundation-muscles',
        activity: 'Push Ups',
        activityKey: 'foundation:muscles|push_ups',
      );
      expect(session.activityKey, 'foundation:muscles|push_ups');
    },
  );

  test('registers the owning skill screen and releases it on dispose', () {
    sessionService.registerSessionScreen('skill-session-owner');
    sessionService.registerSessionScreen('skill-session-owner');

    expect(
      sessionService.hasRegisteredSessionScreen('skill-session-owner'),
      isTrue,
    );

    sessionService.unregisterSessionScreen('skill-session-owner');
    expect(
      sessionService.hasRegisteredSessionScreen('skill-session-owner'),
      isTrue,
    );

    sessionService.unregisterSessionScreen('skill-session-owner');
    expect(
      sessionService.hasRegisteredSessionScreen('skill-session-owner'),
      isFalse,
    );
  });

  test('notification finish command is consumed only by its owning screen', () {
    sessionService.requestFinishFlow('skill-session-owner');

    expect(
      sessionService.consumeFinishFlowRequest('replacement-session'),
      isFalse,
    );
    expect(
      sessionService.consumeFinishFlowRequest('skill-session-owner'),
      isTrue,
    );
    expect(
      sessionService.consumeFinishFlowRequest('skill-session-owner'),
      isFalse,
    );
  });

  test('start, pause and resume count only non-paused intervals', () async {
    final started = await sessionService.startSession(skillId: 'session-skill');
    manualClock.advance(const Duration(minutes: 5));
    await sessionService.pauseActiveSession();
    final paused = sessionService.activeSession!;
    expect(sessionService.elapsedSeconds(paused), 300);

    manualClock.advance(const Duration(minutes: 20));
    expect(sessionService.elapsedSeconds(paused), 300);

    await sessionService.resumeActiveSession();
    manualClock.advance(const Duration(minutes: 5));
    await sessionService.pauseActiveSession();

    final completion = await sessionService.finishActiveSession(weight: 1);
    expect(completion.session.id, started.id);
    expect(completion.session.activeSeconds, 600);
    expect(completion.session.skillXp, 1);
    expect(completion.session.characterXp, 1);
    // The completed session remains persisted until the result UI acknowledges
    // the presentation (including any Level Up overlay).
    expect(sessionService.activeSession?.id, started.id);
    expect(
      sessionService.activeSession?.pauseReason,
      SkillSessionPauseReason.completion,
    );
    expect(pointsRepository.totalCharacterXp, 1);
    await sessionService.acknowledgeCompletion();
    expect(sessionService.activeSession, isNull);
  });

  test(
    'finishing the same active session twice never awards XP twice',
    () async {
      await sessionService.startSession(skillId: 'session-skill');
      manualClock.advance(const Duration(minutes: 10));

      final firstCompletion = await sessionService.finishActiveSession(
        weight: 1,
      );
      expect(firstCompletion.session.skillXp, 1);

      final retryCompletion = await sessionService.finishActiveSession(
        weight: 3,
      );
      expect(retryCompletion.session.id, firstCompletion.session.id);
      expect(retryCompletion.session.skillXp, firstCompletion.session.skillXp);
      expect(sessionService.activeSession?.id, firstCompletion.session.id);

      expect(pointsBox.length, 1);
      expect(pointsRepository.totalCharacterXp, 1);
      expect(sessionRepository.getAll(), hasLength(1));
      await sessionService.acknowledgeCompletion();
      expect(sessionService.activeSession, isNull);
    },
  );

  test(
    'a previously saved legacy session receives one focus reward on recovery',
    () async {
      const sessionId = 'legacy-completed-session';
      final startedAt = DateTime(2026, 12, 12, 10).millisecondsSinceEpoch;
      final endedAt = startedAt + 600 * 1000;
      final staleActiveSession = ActiveSkillSession(
        id: sessionId,
        skillId: 'session-skill',
        startedAt: startedAt,
        carrySecondsAtStart: 0,
        pausedAt: endedAt,
        activity: null,
        activityKey: null,
      );
      await preferences.setActiveSession(
        jsonEncode(staleActiveSession.toJson()),
      );
      await sessionRepository.save(
        SessionModel(
          id: sessionId,
          skillId: 'session-skill',
          dayKey: '2026-12-12',
          startedAt: startedAt,
          endedAt: endedAt,
          activeSeconds: 600,
          weight: 2,
          skillXp: 2,
          characterXp: 2,
        ),
      );

      final recovered = createSessionService();
      final completion = await recovered.finishActiveSession(weight: 1);

      expect(completion.session.id, sessionId);
      expect(completion.session.skillXp, 2);
      expect(progressRepository.getCurrent()?.attention, closeTo(50.1, 1e-9));
      expect(attentionRepository.getAll(), hasLength(1));
      expect(
        attentionRepository.getLatest()?.operationKey,
        'skill-progress:$sessionId',
      );

      // Simulate a retry after the preference cleanup had not been persisted.
      await preferences.setActiveSession(
        jsonEncode(staleActiveSession.toJson()),
      );
      final retryService = createSessionService();
      await retryService.finishActiveSession(weight: 1);

      expect(progressRepository.getCurrent()?.attention, closeTo(50.1, 1e-9));
      expect(attentionRepository.getAll(), hasLength(1));
      expect(retryService.activeSession, isNull);
    },
  );

  test(
    'earned skill XP restores focus and is recorded as skill progress',
    () async {
      await sessionService.startSession(skillId: 'session-skill');
      manualClock.advance(const Duration(minutes: 10));

      final completion = await sessionService.finishActiveSession(weight: 1);
      final record = attentionRepository.getLatest();

      expect(completion.session.skillXp, 1);
      expect(progressRepository.getCurrent()?.attention, closeTo(50.05, 1e-9));
      expect(record?.event, AttentionEventEnum.skillProgress);
      expect(record?.delta, closeTo(0.05, 1e-9));
      expect(record?.operationKey, 'skill-progress:${completion.session.id}');
      expect(attentionService.recoverGamesToday, 0);
    },
  );

  test('automatic pause does not take ownership of a manual pause', () async {
    await sessionService.startSession(skillId: 'session-skill');
    manualClock.advance(const Duration(minutes: 1));
    await sessionService.pauseActiveSession();
    expect(
      sessionService.activeSession?.pauseReason,
      SkillSessionPauseReason.manual,
    );

    expect(await sessionService.pauseActiveSessionIfRunning(), isFalse);
    manualClock.advance(const Duration(minutes: 5));
    expect(sessionService.elapsedSeconds(sessionService.activeSession!), 60);

    await sessionService.resumeActiveSession();
    manualClock.advance(const Duration(minutes: 9));
    expect(await sessionService.pauseActiveSessionIfRunning(), isTrue);
    manualClock.advance(const Duration(minutes: 5));
    expect(await sessionService.pauseActiveSessionIfRunning(), isFalse);
    expect(sessionService.elapsedSeconds(sessionService.activeSession!), 600);

    await sessionService.resumeActiveSession();
    final completion = await sessionService.finishActiveSession(weight: 1);
    expect(completion.session.activeSeconds, 600);
    expect(completion.session.skillXp, 1);
  });

  test('a stale owner cannot pause a replacement skill session', () async {
    final original = await sessionService.startSession(
      skillId: 'session-skill',
    );
    expect(
      await sessionService.discardActiveSessionIfMatches(original.id),
      isTrue,
    );

    final replacement = await sessionService.startSession(
      skillId: 'session-skill',
    );
    expect(replacement.id, isNot(original.id));

    final paused = await sessionService.pauseActiveSessionIfRunning(
      expectedSessionId: original.id,
    );

    expect(paused, isFalse);
    expect(sessionService.activeSession?.id, replacement.id);
    expect(sessionService.activeSession?.isPaused, isFalse);
  });

  test('skill pause reason is persisted and cleared on resume', () async {
    final session = await sessionService.startSession(skillId: 'session-skill');
    manualClock.advance(const Duration(minutes: 2));

    final paused = await sessionService.pauseActiveSessionIfRunning(
      expectedSessionId: session.id,
      reason: SkillSessionPauseReason.eyeBreak,
    );

    expect(paused, isTrue);
    expect(
      sessionService.activeSession?.pauseReason,
      SkillSessionPauseReason.eyeBreak,
    );

    final persisted =
        jsonDecode(preferences.activeSession!) as Map<String, dynamic>;
    expect(persisted['pauseReason'], 'eyeBreak');

    manualClock.advance(const Duration(minutes: 3));
    final resumed = await sessionService.resumeActiveSessionIfPaused(
      expectedSessionId: session.id,
    );

    expect(resumed, isTrue);
    expect(sessionService.activeSession?.isPaused, isFalse);
    expect(sessionService.activeSession?.pauseReason, isNull);
  });

  test(
    'legacy paused skill sessions default to a non-notification recovery pause',
    () {
      final startedAt = DateTime.utc(2026, 12, 12, 10).millisecondsSinceEpoch;
      final legacy = <String, dynamic>{
        'id': 'legacy-paused-skill',
        'skillId': 'session-skill',
        'startedAt': startedAt,
        'carrySecondsAtStart': 0,
        'pausedAt': startedAt + const Duration(minutes: 5).inMilliseconds,
        'pausedSeconds': 0,
        'activity': null,
        'activityKey': null,
      };

      final restored = ActiveSkillSession.fromJson(legacy);

      expect(restored.isPaused, isTrue);
      expect(restored.pauseReason, SkillSessionPauseReason.recovery);
    },
  );

  test('resumes only the specified paused skill session', () async {
    final session = await sessionService.startSession(skillId: 'session-skill');
    expect(
      await sessionService.pauseActiveSessionIfRunning(
        expectedSessionId: session.id,
      ),
      isTrue,
    );

    final resumed = await sessionService.resumeActiveSessionIfPaused(
      expectedSessionId: session.id,
    );

    expect(resumed, isTrue);
    expect(sessionService.activeSession?.id, session.id);
    expect(sessionService.activeSession?.isPaused, isFalse);
  });

  test('a stale owner cannot resume a replacement skill session', () async {
    final original = await sessionService.startSession(
      skillId: 'session-skill',
    );
    expect(
      await sessionService.discardActiveSessionIfMatches(original.id),
      isTrue,
    );

    final replacement = await sessionService.startSession(
      skillId: 'session-skill',
    );
    expect(replacement.id, isNot(original.id));
    expect(
      await sessionService.pauseActiveSessionIfRunning(
        expectedSessionId: replacement.id,
      ),
      isTrue,
    );

    final resumed = await sessionService.resumeActiveSessionIfPaused(
      expectedSessionId: original.id,
    );

    expect(resumed, isFalse);
    expect(sessionService.activeSession?.id, replacement.id);
    expect(sessionService.activeSession?.isPaused, isTrue);
  });

  test('599, 600 and 601 seconds preserve exact point boundaries', () async {
    final expectations = <(int, int, int)>[
      (599, 0, 599),
      (600, 1, 0),
      (601, 1, 1),
    ];

    for (final item in expectations) {
      final (seconds, expectedXp, expectedRemainder) = item;
      final skillId = 'skill-$seconds';
      await skillRepository.save(_skill(skillId));
      await sessionService.startSession(skillId: skillId);
      manualClock.advance(Duration(seconds: seconds));
      final completion = await sessionService.finishActiveSession(weight: 1);

      expect(completion.session.activeSeconds, seconds);
      expect(completion.session.skillXp, expectedXp);
      expect(completion.remainderSeconds, expectedRemainder);
      expect(
        skillRepository.getById(skillId)?.remainderSeconds,
        expectedRemainder,
      );
      await sessionService.acknowledgeCompletion();
    }

    expect(pointsRepository.totalCharacterXp, 2);
  });

  test(
    'discarding an unfinished session creates no XP or history record',
    () async {
      await sessionService.startSession(skillId: 'session-skill');
      manualClock.advance(const Duration(minutes: 9));

      await sessionService.discardActiveSession();

      expect(sessionService.activeSession, isNull);
      expect(pointsRepository.totalCharacterXp, 0);
      expect(pointsBox.length, 0);
      expect(sessionRepository.getAll(), isEmpty);
      expect(skillRepository.getById('session-skill')?.remainderSeconds, 0);
    },
  );

  test('a paused session stays frozen after service recreation', () async {
    await sessionService.startSession(skillId: 'session-skill');
    manualClock.advance(const Duration(minutes: 5));
    await sessionService.pauseActiveSession();

    manualClock.advance(const Duration(hours: 2));
    final restartedService = createSessionService();
    final restored = restartedService.activeSession!;
    expect(restartedService.elapsedSeconds(restored), 300);

    await restartedService.resumeActiveSession();
    manualClock.advance(const Duration(minutes: 5));
    final completion = await restartedService.finishActiveSession(weight: 1);

    expect(completion.session.activeSeconds, 600);
    expect(completion.session.skillXp, 1);
  });

  test('invalid skill remainder prevents creating a session', () async {
    await skillRepository.save(
      _skill('invalid-remainder-skill', remainderSeconds: 600),
    );

    await expectLater(
      sessionService.startSession(skillId: 'invalid-remainder-skill'),
      throwsA(isA<StateError>()),
    );
    expect(sessionService.activeSession, isNull);
  });

  test(
    'a missing skill without a completion plan clears the unfinished session',
    () async {
      await sessionService.startSession(skillId: 'session-skill');
      await skillRepository.delete('session-skill');

      await expectLater(
        sessionService.finishActiveSession(weight: 1),
        throwsA(isA<StateError>()),
      );

      expect(sessionService.activeSession, isNull);
      expect(pointsRepository.totalCharacterXp, 0);
    },
  );

  test('previous remainder carries into the next session', () async {
    await skillRepository.save(_skill('session-skill', remainderSeconds: 599));
    await sessionService.startSession(skillId: 'session-skill');
    manualClock.advance(const Duration(seconds: 1));

    final completion = await sessionService.finishActiveSession(weight: 1);

    expect(completion.completedBlocks, 1);
    expect(completion.remainderSeconds, 0);
    expect(completion.session.skillXp, 1);
  });

  test('unfinished sessions are capped at four hours', () async {
    await sessionService.startSession(skillId: 'session-skill');
    manualClock.advance(const Duration(hours: 4, seconds: 1));

    final completion = await sessionService.finishActiveSession(weight: 1);

    expect(completion.session.activeSeconds, 4 * 60 * 60);
    expect(completion.completedBlocks, 24);
    expect(completion.session.skillXp, 24);
  });

  test(
    'the fourth weighted session for a skill on one day falls back to x1',
    () async {
      final appliedWeights = <int>[];

      for (var index = 0; index < 4; index++) {
        await sessionService.startSession(skillId: 'session-skill');
        manualClock.advance(const Duration(minutes: 10));
        final completion = await sessionService.finishActiveSession(weight: 2);
        appliedWeights.add(completion.appliedWeight);
        await sessionService.acknowledgeCompletion();
      }

      expect(appliedWeights, [2, 2, 2, 1]);
    },
  );

  test(
    'retry after XP and focus writes is idempotent and keeps the frozen weight',
    () async {
      final startedAt = DateTime(2026, 12, 12, 10).millisecondsSinceEpoch;
      final endedAt = startedAt + 600 * 1000;
      const sessionId = 'session-retry-after-ledger';
      final plan = SessionCompletionPlan(
        requestedWeight: 2,
        appliedWeight: 2,
        completedBlocks: 1,
        remainderSeconds: 0,
        dayKey: '2026-12-12',
        endedAt: endedAt,
        activeSeconds: 600,
        skillXp: 2,
        characterXp: 2,
        characterXpPerBlock: 2,
      );
      final pending = ActiveSkillSession(
        id: sessionId,
        skillId: 'session-skill',
        startedAt: startedAt,
        carrySecondsAtStart: 0,
        pausedAt: endedAt,
        pausedSeconds: 0,
        completionPlan: plan,
        activity: null,
        activityKey: null,
      );
      await preferences.setActiveSession(jsonEncode(pending.toJson()));
      await pointsRepository.save(
        '$sessionId:0',
        PointsEntryModel.fromSource(
          dayKey: plan.dayKey,
          at: plan.endedAt,
          source: PointsSourceEnum.skillSession,
          skillXp: 2,
          characterXp: 2,
          weight: 2,
          skillId: 'session-skill',
          skillKindKey: SkillKindEnum.profession.name,
        ),
      );
      // Simulate a process stop after Focus was logged but before the pending
      // session was finalized. Retrying must reuse the same operation key.
      await attentionService.apply(
        event: AttentionEventEnum.skillProgress,
        delta: 0.1,
        detail: 'Skill improvement',
        operationKey: 'skill-progress:$sessionId',
        durationSeconds: 600,
      );

      final restartedService = createSessionService();
      final completion = await restartedService.finishActiveSession(weight: 3);

      expect(completion.requestedWeight, 2);
      expect(completion.appliedWeight, 2);
      expect(completion.session.skillXp, 2);
      expect(pointsBox.length, 1);
      expect(pointsRepository.totalCharacterXp, 2);
      expect(progressRepository.getCurrent()?.totalCharacterXp, 2);
      expect(progressRepository.getCurrent()?.attention, closeTo(50.1, 1e-9));
      expect(attentionRepository.getAll(), hasLength(1));
      expect(sessionRepository.getById(sessionId), isNotNull);
      expect(restartedService.activeSession?.id, sessionId);
      await restartedService.acknowledgeCompletion();
      expect(restartedService.activeSession, isNull);
    },
  );

  test(
    'pending completion is retained when its skill record is missing',
    () async {
      final startedAt = DateTime(2026, 12, 12, 10).millisecondsSinceEpoch;
      final endedAt = startedAt + 600 * 1000;
      final pending = ActiveSkillSession(
        id: 'session-missing-skill',
        skillId: 'deleted-skill',
        startedAt: startedAt,
        carrySecondsAtStart: 0,
        pausedAt: endedAt,
        completionPlan: SessionCompletionPlan(
          requestedWeight: 1,
          appliedWeight: 1,
          completedBlocks: 1,
          remainderSeconds: 0,
          dayKey: '2026-12-12',
          endedAt: endedAt,
          activeSeconds: 600,
          skillXp: 1,
          characterXp: 1,
          characterXpPerBlock: 1,
        ),
        activity: null,
        activityKey: null,
      );
      await preferences.setActiveSession(jsonEncode(pending.toJson()));

      final restartedService = createSessionService();
      await expectLater(
        restartedService.finishActiveSession(weight: 1),
        throwsA(isA<StateError>()),
      );
      expect(restartedService.activeSession?.id, 'session-missing-skill');
      expect(restartedService.hasPendingCompletion, isTrue);
      await expectLater(
        restartedService.discardActiveSession(),
        throwsA(isA<StateError>()),
      );
      expect(restartedService.activeSession?.id, 'session-missing-skill');
    },
  );

  test('concurrent session starts allow only one active session', () async {
    final results = await Future.wait([
      _settle(sessionService.startSession(skillId: 'session-skill')),
      _settle(sessionService.startSession(skillId: 'session-skill')),
    ]);

    expect(results.where((result) => result.error == null), hasLength(1));
    expect(results.where((result) => result.error != null), hasLength(1));
    expect(sessionService.activeSession, isNotNull);
  });

  test('finish-flow notifications are ignored after service disposal', () {
    sessionService.dispose();

    expect(
      () => sessionService.requestFinishFlow('session-skill'),
      returnsNormally,
    );
    expect(sessionService.consumeFinishFlowRequest('session-skill'), isFalse);
  });
}

Map<String, dynamic> _activeJson({
  required int startedAt,
  required int endedAt,
  required int activeSeconds,
  required int completedBlocks,
  required int remainderSeconds,
  required int skillXp,
  required int characterXp,
}) => {
  'id': 'session-json-test',
  'skillId': 'session-skill',
  'startedAt': startedAt,
  'carrySecondsAtStart': 0,
  'pausedAt': endedAt,
  'pausedSeconds': 0,
  'completionPlan': {
    'requestedWeight': 1,
    'appliedWeight': 1,
    'completedBlocks': completedBlocks,
    'remainderSeconds': remainderSeconds,
    'dayKey': '2026-12-12',
    'endedAt': endedAt,
    'activeSeconds': activeSeconds,
    'skillXp': skillXp,
    'characterXp': characterXp,
    'characterXpPerBlock': completedBlocks == 0 ? 0 : 1,
  },
  'activity': null,
  'activityKey': null,
};

SkillModel _skill(
  String id, {
  int remainderSeconds = 0,
  List<String> customActivities = const [],
}) => SkillModel.fromKind(
  id: id,
  kind: SkillKindEnum.profession,
  name: 'Test Skill',
  order: 0,
  remainderSeconds: remainderSeconds,
  customActivities: customActivities,
  createdAt: 1,
  characteristicId: 'test-characteristic',
);

void _registerAdapter<T>(int typeId, TypeAdapter<T> adapter) {
  if (!Hive.isAdapterRegistered(typeId)) Hive.registerAdapter(adapter);
}

Future<_SettledResult<T>> _settle<T>(Future<T> future) async {
  try {
    return _SettledResult<T>(value: await future);
  } catch (error) {
    return _SettledResult<T>(error: error);
  }
}

class _SettledResult<T> {
  const _SettledResult({this.value, this.error});
  final T? value;
  final Object? error;
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/hive_service.dart';
import 'package:life_game/core/models/project_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-hive-service-',
    );
  });

  tearDown(() async {
    if (HiveService.isReady) {
      await HiveService.close();
    }
    await tempDirectory.delete(recursive: true);
  });

  test(
    'initializes every declared box and registers every model adapter',
    () async {
      await HiveService.init(testPath: tempDirectory.path);

      expect(HiveService.isReady, isTrue);
      for (final boxName in BoxNames.all) {
        expect(
          Hive.isBoxOpen(boxName),
          isTrue,
          reason: 'Box $boxName not open',
        );
      }

      final adapterIds = [
        HiveTypeIds.profile,
        HiveTypeIds.progress,
        HiveTypeIds.pointsEntry,
        HiveTypeIds.profession,
        HiveTypeIds.characteristic,
        HiveTypeIds.skill,
        HiveTypeIds.spendItem,
        HiveTypeIds.attentionRecord,
        HiveTypeIds.project,
        HiveTypeIds.projectTxn,
        HiveTypeIds.goal,
        HiveTypeIds.task,
        HiveTypeIds.achievement,
        HiveTypeIds.inventorySelection,
        HiveTypeIds.session,
        HiveTypeIds.dailyRankSnapshot,
      ];
      for (final typeId in adapterIds) {
        expect(
          Hive.isAdapterRegistered(typeId),
          isTrue,
          reason: 'Adapter $typeId was not registered',
        );
      }

      const probe = ProjectModel(
        id: 'hive-service-probe',
        name: 'Probe',
        typeKey: 'commercial',
        description: '',
        initialBudgetCents: 100,
        createdAt: 1,
      );
      final projectBox = HiveService.box<ProjectModel>(BoxNames.project);
      await projectBox.put(probe.id, probe);
      expect(projectBox.get(probe.id)?.name, 'Probe');
    },
  );

  test(
    'repeated initialization is idempotent until close is requested',
    () async {
      await HiveService.init(testPath: tempDirectory.path);
      final originalProjectBox = HiveService.box<ProjectModel>(
        BoxNames.project,
      );

      // A second call while ready must not attempt to initialize Hive again.
      await HiveService.init(testPath: '${tempDirectory.path}-unused');

      expect(HiveService.isReady, isTrue);
      expect(
        HiveService.box<ProjectModel>(BoxNames.project),
        same(originalProjectBox),
      );

      await HiveService.close();
      expect(HiveService.isReady, isFalse);
      expect(Hive.isBoxOpen(BoxNames.project), isFalse);
    },
  );
}

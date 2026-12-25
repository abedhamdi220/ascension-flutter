import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/repositories/characteristic_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/profession_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/profession_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/services/skill_session_deletion_guard.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/profession/presentation/widgets/profession_characteristic_card.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  late Directory tempDirectory;
  late Box<ProfessionModel> professionBox;
  late Box<CharacteristicModel> characteristicBox;
  late Box<SkillModel> skillBox;
  late Box<PointsEntryModel> pointsBox;
  late ProfessionController professionController;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-profession-responsive-',
    );
    Hive.init(tempDirectory.path);
    _registerAdapter<ProfessionModel>(
      HiveTypeIds.profession,
      ProfessionModelAdapter(),
    );
    _registerAdapter<CharacteristicModel>(
      HiveTypeIds.characteristic,
      CharacteristicModelAdapter(),
    );
    _registerAdapter<SkillModel>(HiveTypeIds.skill, SkillModelAdapter());
    _registerAdapter<PointsEntryModel>(
      HiveTypeIds.pointsEntry,
      PointsEntryModelAdapter(),
    );

    professionBox = await Hive.openBox<ProfessionModel>('professionBox');
    characteristicBox = await Hive.openBox<CharacteristicModel>(
      'characteristicBox',
    );
    skillBox = await Hive.openBox<SkillModel>('skillBox');
    pointsBox = await Hive.openBox<PointsEntryModel>('pointsBox');

    final clock = GuardedClock(ManualClock(DateTime(2026, 12, 24, 12)));
    professionController = ProfessionController(
      professionRepository: ProfessionRepository(professionBox),
      characteristicRepository: CharacteristicRepository(characteristicBox),
      skillRepository: SkillRepository(skillBox),
      pointsRepository: PointsRepository(pointsBox),
      sessionGuard: _NoActiveSkillSessionGuard(),
      idGenerator: IdGenerator(clock: clock, random: Random(7)),
      clock: clock,
    );

    await professionBox.put(
      Constants.singletonKey,
      ProfessionModel(
        id: 'profession-1',
        name: 'Software Engineering',
        createdAt: 1,
      ),
    );
    await characteristicBox.put(
      'characteristic-1',
      const CharacteristicModel(
        id: 'characteristic-1',
        professionId: 'profession-1',
        name: 'Engineering',
        order: 0,
      ),
    );
    await skillBox.put(
      'skill-1',
      SkillModel.fromKind(
        id: 'skill-1',
        kind: SkillKindEnum.profession,
        characteristicId: 'characteristic-1',
        name: 'Advanced User Interface Design Systems',
        order: 0,
        remainderSeconds: 0,
        customActivities: const [],
        createdAt: 1,
      ),
    );
  });

  tearDown(() async {
    professionController.dispose();
    await Future<void>.delayed(Duration.zero);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  testWidgets(
    'profession skill grid avoids vertical overflow across phone widths and text scales',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const configurations =
          <({double width, double height, double textScale})>[
            (width: 320, height: 568, textScale: 1.0),
            (width: 320, height: 640, textScale: 2.0),
            (width: 360, height: 740, textScale: 1.0),
            (width: 390, height: 844, textScale: 1.15),
            (width: 412, height: 915, textScale: 1.3),
            (width: 360, height: 800, textScale: 1.6),
            (width: 600, height: 900, textScale: 1.0),
            (width: 768, height: 1024, textScale: 1.3),
          ];

      for (final configuration in configurations) {
        final viewport = Size(configuration.width, configuration.height);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = viewport;

        await tester.pumpWidget(
          withScreenUtil(
            (_) => MediaQuery(
              data: MediaQueryData(
                size: viewport,
                textScaler: TextScaler.linear(configuration.textScale),
              ),
              child: ChangeNotifierProvider<ProfessionController>.value(
                value: professionController,
                child: MaterialApp(
                  theme: AppTheme.light,
                  home: Scaffold(
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: ProfessionCharacteristicCard(
                        characteristic: const CharacteristicModel(
                          id: 'characteristic-1',
                          professionId: 'profession-1',
                          name: 'Engineering',
                          order: 0,
                        ),
                        onAddSkill: () {},
                        onRename: () {},
                        onDelete: () {},
                        onRenameSkill: (_) {},
                        onDeleteSkill: (_) {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason:
              'Overflow at ${configuration.width}dp width, '
              '${configuration.textScale}x text scale.',
        );
      }
    },
  );
}

void _registerAdapter<T>(int typeId, TypeAdapter<T> adapter) {
  if (!Hive.isAdapterRegistered(typeId)) {
    Hive.registerAdapter(adapter);
  }
}

class _NoActiveSkillSessionGuard implements SkillSessionDeletionGuard {
  @override
  Future<T> runWithNoActiveSessionFor<T>(
    Set<String> skillIds,
    Future<T> Function() operation,
  ) => operation();
}

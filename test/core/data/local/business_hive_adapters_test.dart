import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/business_hive_adapters.dart';
import 'package:life_game/core/enums/project_type_enum.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';

void main() {
  late Directory tempDirectory;
  late Box<ProjectModel> projectBox;
  late Box<ProjectTxnModel> transactionBox;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-business-adapters-',
    );
    Hive.init(tempDirectory.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.project)) {
      Hive.registerAdapter(ProjectModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.projectTxn)) {
      Hive.registerAdapter(ProjectTxnModelAdapter());
    }
    projectBox = await Hive.openBox<ProjectModel>('adapter-projects');
    transactionBox = await Hive.openBox<ProjectTxnModel>(
      'adapter-transactions',
    );
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test(
    'business models retain their reserved non-conflicting Hive type IDs',
    () {
      expect(HiveTypeIds.project, 8);
      expect(HiveTypeIds.projectTxn, 9);
      expect(HiveTypeIds.project, isNot(HiveTypeIds.projectTxn));

      final allIds = [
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
      expect(allIds.toSet(), hasLength(allIds.length));
    },
  );

  test('ProjectModel adapter round-trips every persisted field', () async {
    const original = ProjectModel(
      id: 'project-7',
      name: 'Design Studio',
      typeKey: 'commercial',
      description: 'A persisted project description',
      initialBudgetCents: 123456,
      createdAt: 1798000000000,
    );

    await projectBox.put(original.id, original);
    await projectBox.flush();
    final restored = projectBox.get(original.id);

    expect(restored?.id, original.id);
    expect(restored?.name, original.name);
    expect(restored?.typeKey, original.typeKey);
    expect(restored?.description, original.description);
    expect(restored?.initialBudgetCents, original.initialBudgetCents);
    expect(restored?.createdAt, original.createdAt);
    expect(restored?.type, ProjectTypeEnum.commercial);
  });

  test(
    'ProjectTxnModel adapter round-trips optional and required fields',
    () async {
      const original = ProjectTxnModel(
        id: 'transaction-9',
        projectId: 'project-7',
        typeKey: 'sell',
        amountCents: 9876,
        at: 1798000000123,
        dayKey: '2026-12-23',
        note: 'Customer payment',
      );

      await transactionBox.put(original.id, original);
      await transactionBox.flush();
      final restored = transactionBox.get(original.id);

      expect(restored?.id, original.id);
      expect(restored?.projectId, original.projectId);
      expect(restored?.typeKey, original.typeKey);
      expect(restored?.amountCents, original.amountCents);
      expect(restored?.at, original.at);
      expect(restored?.dayKey, original.dayKey);
      expect(restored?.note, original.note);
      expect(restored?.type, ProjectTxnTypeEnum.sell);
    },
  );

  test('ProjectTxnModel adapter preserves a null note', () async {
    const original = ProjectTxnModel(
      id: 'transaction-no-note',
      projectId: 'project-7',
      typeKey: 'purchase',
      amountCents: 1200,
      at: 1798000000123,
      dayKey: '2026-12-23',
    );

    await transactionBox.put(original.id, original);
    await transactionBox.flush();

    expect(transactionBox.get(original.id)?.note, isNull);
    expect(transactionBox.get(original.id)?.type, ProjectTxnTypeEnum.purchase);
  });
}

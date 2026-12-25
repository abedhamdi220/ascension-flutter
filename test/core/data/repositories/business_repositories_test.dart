import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/repositories/project_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
import 'package:life_game/core/data/local/business_hive_adapters.dart';
import 'package:life_game/core/enums/project_type_enum.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';

void main() {
  late Directory tempDirectory;
  late Box<ProjectModel> projectBox;
  late Box<ProjectTxnModel> transactionBox;
  late ProjectRepository projects;
  late ProjectTxnRepository transactions;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-business-repositories-',
    );
    Hive.init(tempDirectory.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.project)) {
      Hive.registerAdapter(ProjectModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.projectTxn)) {
      Hive.registerAdapter(ProjectTxnModelAdapter());
    }

    projectBox = await Hive.openBox<ProjectModel>(BoxNames.project);
    transactionBox = await Hive.openBox<ProjectTxnModel>(BoxNames.projectTxn);
    projects = ProjectRepository(projectBox);
    transactions = ProjectTxnRepository(transactionBox);
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  ProjectModel project({
    String id = 'project-1',
    String name = 'Studio',
    int createdAt = 100,
  }) => ProjectModel(
    id: id,
    name: name,
    typeKey: ProjectTypeEnum.commercial.name,
    description: 'Test project',
    initialBudgetCents: 100000,
    createdAt: createdAt,
  );

  ProjectTxnModel transaction({
    String id = 'txn-1',
    String projectId = 'project-1',
    int at = 100,
    int amountCents = 2500,
    String? note,
  }) => ProjectTxnModel(
    id: id,
    projectId: projectId,
    typeKey: ProjectTxnTypeEnum.sell.name,
    amountCents: amountCents,
    at: at,
    dayKey: '2026-12-23',
    note: note,
  );

  group('ProjectRepository', () {
    test('saves, retrieves, updates, and deletes a project', () async {
      final original = project();
      await projects.save(original);

      expect(projects.getById(original.id)?.name, 'Studio');
      await projects.update(original.copyWith(name: 'Updated Studio'));
      expect(projects.getById(original.id)?.name, 'Updated Studio');

      await projects.delete(original.id);
      expect(projects.getById(original.id), isNull);
    });

    test('rejects blank IDs and duplicate saves', () async {
      expect(() => projects.save(project(id: '  ')), throwsArgumentError);
      await projects.save(project());

      expect(() => projects.save(project()), throwsStateError);
      expect(() => projects.update(project(id: 'missing')), throwsStateError);
      await expectLater(projects.delete('  '), throwsArgumentError);
    });

    test('deleting a missing project is an idempotent no-op', () async {
      await projects.delete('not-present');
      expect(projects.getAll(), isEmpty);
    });

    test(
      'getAll sorts newest first and uses ID as a deterministic tie-breaker',
      () async {
        await projects.save(project(id: 'z', createdAt: 10));
        await projects.save(project(id: 'b', createdAt: 20));
        await projects.save(project(id: 'a', createdAt: 20));
        await projects.save(project(id: 'old', createdAt: 1));

        expect(projects.getAll().map((item) => item.id), [
          'a',
          'b',
          'z',
          'old',
        ]);
      },
    );

    test('getAll returns an unmodifiable snapshot', () async {
      await projects.save(project());
      final result = projects.getAll();

      expect(() => result.add(project(id: 'another')), throwsUnsupportedError);
      await projects.save(project(id: 'another'));
      expect(result, hasLength(1));
      expect(projects.getAll(), hasLength(2));
    });

    test('watchChanges emits after a persisted mutation', () async {
      final nextChange = projects.watchChanges().first;
      await projects.save(project());

      await expectLater(nextChange, completion(isNull));
    });
  });

  group('ProjectTxnRepository', () {
    test(
      'persists transaction data and queries transactions by project',
      () async {
        await transactions.save(transaction(id: 'one', projectId: 'project-1'));
        await transactions.save(
          transaction(
            id: 'two',
            projectId: 'project-2',
            note: 'Separate ledger',
          ),
        );

        expect(transactions.getForProject('project-1'), hasLength(1));
        expect(transactions.getForProject('project-1').single.id, 'one');
        expect(
          transactions.getForProject('project-2').single.note,
          'Separate ledger',
        );
      },
    );

    test(
      'sorts by transaction time descending and ID descending on ties',
      () async {
        await transactions.save(transaction(id: 'a', at: 20));
        await transactions.save(transaction(id: 'z', at: 20));
        await transactions.save(transaction(id: 'old', at: 10));

        expect(transactions.getAll().map((item) => item.id), ['z', 'a', 'old']);
      },
    );

    test(
      'rejects blank transaction IDs, blank project IDs, and duplicate IDs',
      () async {
        expect(
          () => transactions.save(transaction(id: '  ')),
          throwsArgumentError,
        );
        expect(
          () => transactions.save(transaction(projectId: '  ')),
          throwsArgumentError,
        );
        await transactions.save(transaction());
        expect(() => transactions.save(transaction()), throwsStateError);
      },
    );

    test(
      'saveMany validates the complete batch before writing any entry',
      () async {
        await expectLater(
          transactions.saveMany([
            transaction(id: 'valid'),
            transaction(id: 'invalid', projectId: ' '),
          ]),
          throwsArgumentError,
        );

        expect(transactions.getAll(), isEmpty);
      },
    );

    test('saveMany and deleteMany support bulk ledger operations', () async {
      await transactions.saveMany([
        transaction(id: 'one'),
        transaction(id: 'two'),
      ]);
      expect(transactions.getAll(), hasLength(2));

      await transactions.deleteMany(['one', '', '  ', 'missing']);
      expect(transactions.getAll().map((item) => item.id), ['two']);

      await transactions.deleteMany(['two']);
      expect(transactions.getAll(), isEmpty);
    });

    test('empty bulk operations are safe no-ops', () async {
      await transactions.saveMany(const []);
      await transactions.deleteMany(const []);
      await transactions.deleteMany(['', '  ']);

      expect(transactions.getAll(), isEmpty);
    });

    test('watchChanges emits after a bulk mutation', () async {
      final nextChange = transactions.watchChanges().first;
      await transactions.saveMany([transaction()]);

      await expectLater(nextChange, completion(isNull));
    });
  });
}

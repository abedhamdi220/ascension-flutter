import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/business_hive_adapters.dart';
import 'package:life_game/core/data/repositories/project_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
import 'package:life_game/core/domain/business_rules.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/enums/project_type_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';
import 'package:life_game/features/business/presentation/controllers/business_controller.dart';

void main() {
  late Directory tempDirectory;
  late Box<ProjectModel> projectBox;
  late Box<ProjectTxnModel> transactionBox;
  late ProjectRepository projectRepository;
  late ProjectTxnRepository transactionRepository;
  late BusinessController controller;
  late GuardedClock clock;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-business-',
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
    projectRepository = ProjectRepository(projectBox);
    transactionRepository = ProjectTxnRepository(transactionBox);
    clock = GuardedClock(ManualClock(DateTime(2026, 12, 10, 12)));

    controller = BusinessController(
      projectRepository: projectRepository,
      transactionRepository: transactionRepository,
      idGenerator: IdGenerator(clock: clock, random: Random(23)),
      clock: clock,
    );
  });

  tearDown(() async {
    controller.dispose();
    await Future<void>.delayed(Duration.zero);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test(
    'serializes competing expenses against the latest persisted balance',
    () async {
      final project = await controller.createProject(
        name: 'Local Tour',
        type: ProjectTypeEnum.commercial,
        initialBudgetCents: 10000,
      );

      final results = await Future.wait([
        controller
            .addTransaction(
              projectId: project.id,
              type: ProjectTxnTypeEnum.purchase,
              amountCents: 8000,
            )
            .then((_) => true, onError: (_) => false),
        controller
            .addTransaction(
              projectId: project.id,
              type: ProjectTxnTypeEnum.purchase,
              amountCents: 8000,
            )
            .then((_) => true, onError: (_) => false),
      ]);

      expect(results.where((saved) => saved), hasLength(1));
      expect(transactionRepository.getForProject(project.id), hasLength(1));
      expect(controller.metricsFor(project.id)?.balanceCents, 2000);
    },
  );

  test(
    'all transaction types preserve the ledger-derived totals after reopening',
    () async {
      final project = await controller.createProject(
        name: 'Ledger Test Project',
        type: ProjectTypeEnum.commercial,
        initialBudgetCents: 100000,
      );

      await controller.addTransaction(
        projectId: project.id,
        type: ProjectTxnTypeEnum.promote,
        amountCents: 5000,
        note: 'Campaign',
      );
      await controller.addTransaction(
        projectId: project.id,
        type: ProjectTxnTypeEnum.purchase,
        amountCents: 10000,
        note: 'Equipment',
      );
      await controller.addTransaction(
        projectId: project.id,
        type: ProjectTxnTypeEnum.sell,
        amountCents: 30000,
        note: 'Sale',
      );
      await controller.addTransaction(
        projectId: project.id,
        type: ProjectTxnTypeEnum.newCustomer,
        amountCents: 0,
        note: 'New client',
      );

      expect(controller.metricsFor(project.id)?.balanceCents, 115000);
      expect(controller.metricsFor(project.id)?.salesCents, 30000);
      expect(controller.metricsFor(project.id)?.expensesCents, 15000);
      expect(controller.metricsFor(project.id)?.customerCount, 1);
      expect(controller.summary.totalRevenueCents, 30000);
      expect(controller.summary.totalExpensesCents, 15000);
      expect(controller.summary.totalBalanceCents, 115000);

      controller.dispose();
      await Future<void>.delayed(Duration.zero);
      await Hive.close();

      projectBox = await Hive.openBox<ProjectModel>(BoxNames.project);
      transactionBox = await Hive.openBox<ProjectTxnModel>(BoxNames.projectTxn);
      projectRepository = ProjectRepository(projectBox);
      transactionRepository = ProjectTxnRepository(transactionBox);
      controller = BusinessController(
        projectRepository: projectRepository,
        transactionRepository: transactionRepository,
        idGenerator: IdGenerator(clock: clock, random: Random(23)),
        clock: clock,
      );

      expect(controller.metricsFor(project.id)?.balanceCents, 115000);
      expect(controller.metricsFor(project.id)?.customerCount, 1);
      expect(controller.transactionsFor(project.id), hasLength(4));
    },
  );

  test(
    'rejects overspending and invalid customer amounts without writing',
    () async {
      final project = await controller.createProject(
        name: 'Protected Budget',
        type: ProjectTypeEnum.commercial,
        initialBudgetCents: 10000,
      );

      await expectLater(
        controller.addTransaction(
          projectId: project.id,
          type: ProjectTxnTypeEnum.purchase,
          amountCents: 10001,
        ),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        controller.addTransaction(
          projectId: project.id,
          type: ProjectTxnTypeEnum.newCustomer,
          amountCents: 1,
        ),
        throwsA(isA<Exception>()),
      );

      expect(transactionRepository.getForProject(project.id), isEmpty);
      expect(controller.metricsFor(project.id)?.balanceCents, 10000);

      // A rejected mutation must not poison the serialized mutation queue.
      await controller.addTransaction(
        projectId: project.id,
        type: ProjectTxnTypeEnum.sell,
        amountCents: 500,
      );
      expect(controller.metricsFor(project.id)?.balanceCents, 10500);
    },
  );

  test(
    'Home Business ring follows the strongest project at the highest level',
    () async {
      final stronger = await controller.createProject(
        name: 'Stronger Growing Project',
        type: ProjectTypeEnum.commercial,
        initialBudgetCents: 0,
      );
      final weaker = await controller.createProject(
        name: 'Weaker Growing Project',
        type: ProjectTypeEnum.personalSkill,
        initialBudgetCents: 0,
      );

      for (var index = 0; index < 10; index++) {
        await controller.addTransaction(
          projectId: stronger.id,
          type: ProjectTxnTypeEnum.newCustomer,
          amountCents: 0,
        );
      }
      await controller.addTransaction(
        projectId: stronger.id,
        type: ProjectTxnTypeEnum.sell,
        amountCents: 450000,
      );

      for (var index = 0; index < 15; index++) {
        await controller.addTransaction(
          projectId: weaker.id,
          type: ProjectTxnTypeEnum.newCustomer,
          amountCents: 0,
        );
      }
      await controller.addTransaction(
        projectId: weaker.id,
        type: ProjectTxnTypeEnum.sell,
        amountCents: 250000,
      );

      expect(controller.metricsFor(stronger.id)?.levelNumber, 1);
      expect(controller.metricsFor(weaker.id)?.levelNumber, 1);
      expect(controller.summary.businessLevel, 1);
      expect(controller.overallProgress, closeTo(0.15, 0.000001));
    },
  );

  test('trims project fields and rejects invalid project input without persistence', () async {
    await expectLater(
      controller.createProject(
        name: '   ',
        type: ProjectTypeEnum.commercial,
        initialBudgetCents: 1000,
      ),
      throwsA(
        isA<BusinessRuleException>().having(
          (error) => error.failure,
          'failure',
          BusinessRuleFailure.projectNameRequired,
        ),
      ),
    );
    await expectLater(
      controller.createProject(
        name: 'Budget Overflow',
        type: ProjectTypeEnum.commercial,
        initialBudgetCents: -1,
      ),
      throwsA(
        isA<BusinessRuleException>().having(
          (error) => error.failure,
          'failure',
          BusinessRuleFailure.invalidInitialBudget,
        ),
      ),
    );

    final project = await controller.createProject(
      name: '  Studio  ',
      type: ProjectTypeEnum.personalSkill,
      initialBudgetCents: 2500,
      description: '  Skill practice  ',
    );

    expect(project.name, 'Studio');
    expect(project.description, 'Skill practice');
    expect(project.type, ProjectTypeEnum.personalSkill);
    expect(controller.projects, hasLength(1));
  });

  test(
    'update cannot reduce the initial budget below the historical ledger',
    () async {
      final project = await controller.createProject(
        name: 'Budget Update',
        type: ProjectTypeEnum.commercial,
        initialBudgetCents: 10000,
      );
      await controller.addTransaction(
        projectId: project.id,
        type: ProjectTxnTypeEnum.purchase,
        amountCents: 6000,
      );

      await expectLater(
        controller.updateProject(
          projectId: project.id,
          name: 'Invalid Budget',
          type: ProjectTypeEnum.commercial,
          initialBudgetCents: 5000,
        ),
        throwsA(
          isA<BusinessRuleException>().having(
            (error) => error.failure,
            'failure',
            BusinessRuleFailure.budgetBelowTransactions,
          ),
        ),
      );
      expect(controller.projectById(project.id)?.initialBudgetCents, 10000);

      final updated = await controller.updateProject(
        projectId: project.id,
        name: '  Updated Budget  ',
        type: ProjectTypeEnum.personalSkill,
        initialBudgetCents: 8000,
        description: '  Updated description  ',
      );
      expect(updated.name, 'Updated Budget');
      expect(updated.description, 'Updated description');
      expect(updated.type, ProjectTypeEnum.personalSkill);
      expect(controller.metricsFor(project.id)?.balanceCents, 2000);
    },
  );

  test(
    'deleting a project also removes its complete transaction history',
    () async {
      final project = await controller.createProject(
        name: 'Delete With Ledger',
        type: ProjectTypeEnum.commercial,
        initialBudgetCents: 5000,
      );
      await controller.addTransaction(
        projectId: project.id,
        type: ProjectTxnTypeEnum.sell,
        amountCents: 2000,
      );
      await controller.addTransaction(
        projectId: project.id,
        type: ProjectTxnTypeEnum.newCustomer,
        amountCents: 0,
      );
      expect(transactionRepository.getForProject(project.id), hasLength(2));

      await controller.deleteProject(project.id);

      expect(projectRepository.getById(project.id), isNull);
      expect(transactionRepository.getForProject(project.id), isEmpty);
      expect(controller.projects, isEmpty);
      expect(controller.summary.totalBalanceCents, 0);
    },
  );

  test('failed project deletion restores the project and its ledger', () async {
    final project = await controller.createProject(
      name: 'Rollback Project',
      type: ProjectTypeEnum.commercial,
      initialBudgetCents: 5000,
    );
    await controller.addTransaction(
      projectId: project.id,
      type: ProjectTxnTypeEnum.sell,
      amountCents: 2000,
    );
    final savedTransactions = transactionRepository.getForProject(project.id);

    controller.dispose();
    final failingRepository = _FailOnceDeleteProjectRepository(projectBox);
    projectRepository = failingRepository;
    controller = BusinessController(
      projectRepository: projectRepository,
      transactionRepository: transactionRepository,
      idGenerator: IdGenerator(clock: clock, random: Random(23)),
      clock: clock,
    );

    await expectLater(
      controller.deleteProject(project.id),
      throwsA(isA<StateError>()),
    );

    expect(projectRepository.getById(project.id)?.name, project.name);
    expect(transactionRepository.getForProject(project.id), savedTransactions);
    expect(controller.metricsFor(project.id)?.balanceCents, 7000);
  });

  test(
    'transaction attempts against an unknown project are rejected',
    () async {
      await expectLater(
        controller.addTransaction(
          projectId: 'does-not-exist',
          type: ProjectTxnTypeEnum.sell,
          amountCents: 100,
        ),
        throwsA(
          isA<BusinessRuleException>().having(
            (error) => error.failure,
            'failure',
            BusinessRuleFailure.projectNotFound,
          ),
        ),
      );
      expect(transactionRepository.getAll(), isEmpty);
    },
  );
}

class _FailOnceDeleteProjectRepository extends ProjectRepository {
  _FailOnceDeleteProjectRepository(Box<ProjectModel> box) : super(box);

  bool _shouldFail = true;

  @override
  Future<void> delete(String id) async {
    if (_shouldFail) {
      _shouldFail = false;
      throw StateError('Simulated project deletion failure.');
    }
    await super.delete(id);
  }
}

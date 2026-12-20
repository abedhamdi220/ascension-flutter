import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/business_hive_adapters.dart';
import 'package:life_game/core/data/repositories/project_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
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

      expect(controller.metricsFor(stronger.id)?.levelName, 'Growing');
      expect(controller.metricsFor(weaker.id)?.levelName, 'Growing');
      expect(controller.summary.businessLevel, 2);
      expect(controller.overallProgress, closeTo(0.6666667, 0.000001));
    },
  );
}

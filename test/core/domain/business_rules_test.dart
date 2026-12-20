import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/business_rules.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';

void main() {
  const project = ProjectModel(
    id: 'p1',
    name: 'Tour Guide Business',
    typeKey: 'commercial',
    description: '',
    initialBudgetCents: 100000,
    createdAt: 0,
  );

  ProjectTxnModel txn(
    String id,
    ProjectTxnTypeEnum type,
    int cents, {
    int at = 1,
    String? projectId,
  }) => ProjectTxnModel(
    id: id,
    projectId: projectId ?? project.id,
    typeKey: type.name,
    amountCents: cents,
    at: at,
    dayKey: '2026-12-09',
  );

  group('BusinessRules', () {
    test(
      'derives balance, revenue, expenses and customers from transactions',
      () {
        final metrics = BusinessRules.metricsFor(project, [
          txn('1', ProjectTxnTypeEnum.sell, 50000),
          txn('2', ProjectTxnTypeEnum.promote, 12000),
          txn('3', ProjectTxnTypeEnum.purchase, 30000),
          txn('4', ProjectTxnTypeEnum.newCustomer, 0),
        ]);

        expect(metrics.balanceCents, 108000);
        expect(metrics.salesCents, 50000);
        expect(metrics.expensesCents, 42000);
        expect(metrics.customerCount, 1);
      },
    );

    test('rejects a purchase that would make project budget negative', () {
      expect(
        () => BusinessRules.validateTransaction(
          currentBalanceCents: 10000,
          type: ProjectTxnTypeEnum.purchase,
          amountCents: 10001,
        ),
        throwsA(isA<BusinessRuleException>()),
      );
    });

    test('new customer adds one customer and has no financial effect', () {
      expect(
        BusinessRules.balanceAfter(
          currentBalanceCents: 12500,
          type: ProjectTxnTypeEnum.newCustomer,
          amountCents: 0,
        ),
        12500,
      );
      expect(
        () => BusinessRules.validateTransaction(
          currentBalanceCents: 12500,
          type: ProjectTxnTypeEnum.newCustomer,
          amountCents: 1,
        ),
        throwsA(isA<BusinessRuleException>()),
      );
    });

    test('18 customers remain in Level 1 with 18 percent progress', () {
      final transactions = <ProjectTxnModel>[
        for (var index = 0; index < 18; index++)
          txn('c$index', ProjectTxnTypeEnum.newCustomer, 0),
        txn('sale', ProjectTxnTypeEnum.sell, 1200000),
      ];
      final metrics = BusinessRules.metricsFor(project, transactions);

      expect(metrics.levelNumber, 1);
      expect(metrics.customerCount, 18);
      expect(metrics.nextLevelCustomers, 100);
      expect(metrics.remainingCustomersForNextLevel, 82);
      expect(metrics.progressToNextLevel, closeTo(0.18, 0.000001));
    });

    test('14 customers remain in Level 1 despite sufficient sales', () {
      final transactions = <ProjectTxnModel>[
        for (var index = 0; index < 14; index++)
          txn('c$index', ProjectTxnTypeEnum.newCustomer, 0),
        txn('sale', ProjectTxnTypeEnum.sell, 1200000),
      ];
      final metrics = BusinessRules.metricsFor(project, transactions);

      expect(metrics.levelNumber, 1);
      expect(metrics.progressToNextLevel, closeTo(0.14, 0.000001));
    });

    test(
      'revenue and expenses exclude initial budgets and customer entries',
      () {
        final summary = BusinessRules.summarize(
          [project],
          [
            txn('sale-1', ProjectTxnTypeEnum.sell, 25000),
            txn('sale-2', ProjectTxnTypeEnum.sell, 75000),
            txn('promote', ProjectTxnTypeEnum.promote, 5000),
            txn('purchase', ProjectTxnTypeEnum.purchase, 10000),
            txn('customer', ProjectTxnTypeEnum.newCustomer, 0),
          ],
        );

        expect(summary.totalRevenueCents, 100000);
        expect(summary.totalExpensesCents, 15000);
        expect(summary.totalBalanceCents, 185000);
      },
    );

    test(
      'rejects a historical overdraft even when a later sale restores balance',
      () {
        const lowBudgetProject = ProjectModel(
          id: 'low-budget',
          name: 'Low Budget Project',
          typeKey: 'commercial',
          description: '',
          initialBudgetCents: 10000,
          createdAt: 0,
        );

        expect(
          () => BusinessRules.metricsFor(lowBudgetProject, [
            txn(
              'early-expense',
              ProjectTxnTypeEnum.purchase,
              15000,
              at: 100,
              projectId: lowBudgetProject.id,
            ),
            txn(
              'later-sale',
              ProjectTxnTypeEnum.sell,
              10000,
              at: 200,
              projectId: lowBudgetProject.id,
            ),
          ]),
          throwsA(isA<FormatException>()),
        );
      },
    );

    test('accepts a sale recorded before a later expense', () {
      const noBudgetProject = ProjectModel(
        id: 'no-budget',
        name: 'No Budget Project',
        typeKey: 'commercial',
        description: '',
        initialBudgetCents: 0,
        createdAt: 0,
      );

      final metrics = BusinessRules.metricsFor(noBudgetProject, [
        txn(
          'sale-first',
          ProjectTxnTypeEnum.sell,
          15000,
          at: 100,
          projectId: noBudgetProject.id,
        ),
        txn(
          'expense-second',
          ProjectTxnTypeEnum.purchase,
          10000,
          at: 200,
          projectId: noBudgetProject.id,
        ),
      ]);

      expect(metrics.balanceCents, 5000);
    });

    test('treats same-millisecond transactions as one persisted batch', () {
      const noBudgetProject = ProjectModel(
        id: 'same-timestamp',
        name: 'Same Timestamp Project',
        typeKey: 'commercial',
        description: '',
        initialBudgetCents: 0,
        createdAt: 0,
      );

      final metrics = BusinessRules.metricsFor(noBudgetProject, [
        txn(
          'same-time-expense',
          ProjectTxnTypeEnum.purchase,
          10000,
          at: 100,
          projectId: noBudgetProject.id,
        ),
        txn(
          'same-time-sale',
          ProjectTxnTypeEnum.sell,
          10000,
          at: 100,
          projectId: noBudgetProject.id,
        ),
      ]);

      expect(metrics.balanceCents, 0);
    });

    test('rejects zero and over-limit monetary transactions', () {
      expect(
        () => BusinessRules.validateTransaction(
          currentBalanceCents: 10000,
          type: ProjectTxnTypeEnum.sell,
          amountCents: 0,
        ),
        throwsA(isA<BusinessRuleException>()),
      );
      expect(
        () => BusinessRules.validateTransaction(
          currentBalanceCents: 10000,
          type: ProjectTxnTypeEnum.sell,
          amountCents: 1000000000,
        ),
        throwsA(isA<BusinessRuleException>()),
      );
    });

    test('dashboard derives business level from the strongest project', () {
      final other = const ProjectModel(
        id: 'p2',
        name: 'Photography Course',
        typeKey: 'personalSkill',
        description: '',
        initialBudgetCents: 0,
        createdAt: 0,
      );
      final transactions = <ProjectTxnModel>[
        for (var index = 0; index < 300; index++)
          txn('c$index', ProjectTxnTypeEnum.newCustomer, 0),
        txn('sale', ProjectTxnTypeEnum.sell, 1200000),
      ];
      final summary = BusinessRules.summarize([project, other], transactions);

      expect(summary.totalProjects, 2);
      expect(summary.businessLevel, 3);
      expect(summary.totalRevenueCents, 1200000);
      expect(summary.totalExpensesCents, 0);
      expect(summary.totalBalanceCents, 1300000);
    });
  });
}

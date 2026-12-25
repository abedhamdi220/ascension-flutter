import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';

enum BusinessRuleFailure {
  projectNameRequired,
  invalidInitialBudget,
  budgetBelowTransactions,
  invalidAmount,
  invalidCustomerAmount,
  insufficientBudget,
  projectNotFound,
}

class BusinessRuleException implements Exception {
  const BusinessRuleException(this.failure);

  final BusinessRuleFailure failure;

  @override
  String toString() => failure.name;
}

class BusinessProjectMetrics {
  const BusinessProjectMetrics({
    required this.balanceCents,
    required this.salesCents,
    required this.expensesCents,
    required this.customerCount,
    required this.levelIndex,
    required this.progressToNextLevel,
  });

  final int balanceCents;
  final int salesCents;
  final int expensesCents;
  final int customerCount;
  final int levelIndex;
  final double progressToNextLevel;

  int get levelNumber => levelIndex + 1;
  int get currentLevelCustomers =>
      BusinessRules.customersRequiredForLevelIndex(levelIndex);
  int get nextLevelCustomers =>
      BusinessRules.customersRequiredForLevelIndex(levelIndex + 1);
  int get remainingCustomersForNextLevel =>
      (nextLevelCustomers - customerCount).clamp(0, nextLevelCustomers);
}

class BusinessSummary {
  const BusinessSummary({
    required this.totalBalanceCents,
    required this.totalProjects,
    required this.businessLevel,
    required this.totalRevenueCents,
    required this.totalExpensesCents,
  });

  final int totalBalanceCents;
  final int totalProjects;
  final int businessLevel;
  final int totalRevenueCents;
  final int totalExpensesCents;
}

class _ProjectTotals {
  int salesCents = 0;
  int expensesCents = 0;
  int customerCount = 0;
}

abstract final class BusinessRules {
  /// Additional customers required to advance from [levelIndex] to the next.
  /// Doubles every stage: 100, 200, 400, 800, 1600, ...
  static int customersForLevelBand(int levelIndex) {
    if (levelIndex < 0) return EconomyConfig.businessBaseCustomersPerLevel;
    var band = EconomyConfig.businessBaseCustomersPerLevel;
    for (var i = 0; i < levelIndex; i++) {
      band *= EconomyConfig.businessCustomerMultiplierPerLevel;
    }
    return band;
  }

  /// Cumulative customers required to reach [levelIndex] (0-based).
  /// Level 1 (0) -> 0, Level 2 (1) -> 100, Level 3 (2) -> 300,
  /// Level 4 (3) -> 700, Level 5 (4) -> 1500, Level 6 (5) -> 3100, ...
  static int customersRequiredForLevelIndex(int levelIndex) {
    if (levelIndex <= 0) return 0;
    var total = 0;
    var band = EconomyConfig.businessBaseCustomersPerLevel;
    for (var i = 0; i < levelIndex; i++) {
      total += band;
      band *= EconomyConfig.businessCustomerMultiplierPerLevel;
    }
    return total;
  }

  static BusinessProjectMetrics metricsFor(
    ProjectModel project,
    Iterable<ProjectTxnModel> transactions,
  ) {
    final projectTransactions = transactions.where(
      (transaction) => transaction.projectId == project.id,
    );
    final metrics = metricsForProjects([project], projectTransactions);
    return metrics[project.id]!;
  }

  static Map<String, BusinessProjectMetrics> metricsForProjects(
    Iterable<ProjectModel> projects,
    Iterable<ProjectTxnModel> transactions,
  ) {
    final projectList = projects.toList(growable: false);
    final totals = <String, _ProjectTotals>{};
    for (final project in projectList) {
      if (project.id.trim().isEmpty || project.name.trim().isEmpty) {
        throw const FormatException(
          'A persisted business project has no ID or name.',
        );
      }
      if (totals.containsKey(project.id)) {
        throw FormatException('Duplicate persisted project ID: ${project.id}');
      }
      if (project.initialBudgetCents < 0 ||
          project.initialBudgetCents > EconomyConfig.maxMoneyCents) {
        throw FormatException(
          'Invalid initial budget for project ${project.id}.',
        );
      }
      totals[project.id] = _ProjectTotals();
    }

    final transactionList = transactions.toList(growable: false);
    final seenTransactionIds = <String>{};
    for (final transaction in transactionList) {
      if (transaction.id.trim().isEmpty ||
          !seenTransactionIds.add(transaction.id)) {
        throw FormatException(
          'A persisted business transaction has an empty or duplicate ID: ${transaction.id}',
        );
      }
      final projectTotals = totals[transaction.projectId];
      if (projectTotals == null) {
        throw FormatException(
          'Transaction ${transaction.id} references a missing project ${transaction.projectId}.',
        );
      }
      if (transaction.at <= 0) {
        throw FormatException(
          'Transaction ${transaction.id} has an invalid timestamp.',
        );
      }
      DayKey.parse(transaction.dayKey);
      final type = transaction.typeOrNull;
      if (type == null) {
        throw FormatException(
          'Transaction ${transaction.id} has an unknown persisted type: ${transaction.typeKey}',
        );
      }
      if (type == ProjectTxnTypeEnum.newCustomer) {
        if (transaction.amountCents != 0) {
          throw FormatException(
            'Customer transaction ${transaction.id} must not contain a money amount.',
          );
        }
      } else if (transaction.amountCents <= 0 ||
          transaction.amountCents > EconomyConfig.maxMoneyCents) {
        throw FormatException(
          'Transaction ${transaction.id} has an invalid money amount.',
        );
      }

      switch (type) {
        case ProjectTxnTypeEnum.sell:
          projectTotals.salesCents += transaction.amountCents;
          break;
        case ProjectTxnTypeEnum.promote:
        case ProjectTxnTypeEnum.purchase:
          projectTotals.expensesCents += transaction.amountCents;
          break;
        case ProjectTxnTypeEnum.newCustomer:
          projectTotals.customerCount++;
          break;
      }
    }

    final runningBalances = <String, int>{
      for (final project in projectList) project.id: project.initialBudgetCents,
    };
    final chronologicalTransactions = transactionList.toList()
      ..sort((a, b) => a.at.compareTo(b.at));

    var transactionIndex = 0;
    while (transactionIndex < chronologicalTransactions.length) {
      final batchTimestamp = chronologicalTransactions[transactionIndex].at;
      final balanceDeltas = <String, int>{};

      while (transactionIndex < chronologicalTransactions.length &&
          chronologicalTransactions[transactionIndex].at == batchTimestamp) {
        final transaction = chronologicalTransactions[transactionIndex++];
        final type = transaction.typeOrNull!;
        final delta = switch (type) {
          ProjectTxnTypeEnum.sell => transaction.amountCents,
          ProjectTxnTypeEnum.promote => -transaction.amountCents,
          ProjectTxnTypeEnum.purchase => -transaction.amountCents,
          ProjectTxnTypeEnum.newCustomer => 0,
        };
        balanceDeltas.update(
          transaction.projectId,
          (current) => current + delta,
          ifAbsent: () => delta,
        );
      }

      for (final entry in balanceDeltas.entries) {
        final nextBalance = runningBalances[entry.key]! + entry.value;
        if (nextBalance < 0) {
          throw FormatException(
            'The persisted ledger overdraws project ${entry.key} at timestamp $batchTimestamp.',
          );
        }
        runningBalances[entry.key] = nextBalance;
      }
    }

    final computedMetrics = <String, BusinessProjectMetrics>{};
    for (final project in projectList) {
      final metrics = _metricsFromTotals(project, totals[project.id]!);
      if (metrics.balanceCents < 0) {
        throw FormatException(
          'The persisted ledger overdraws project ${project.id}.',
        );
      }
      computedMetrics[project.id] = metrics;
    }
    return Map.unmodifiable(computedMetrics);
  }

  static BusinessSummary summarize(
    Iterable<ProjectModel> projects,
    Iterable<ProjectTxnModel> transactions,
  ) {
    final projectList = projects.toList(growable: false);
    final metrics = metricsForProjects(projectList, transactions).values;
    return summarizeMetrics(projectList.length, metrics);
  }

  static BusinessSummary summarizeMetrics(
    int projectCount,
    Iterable<BusinessProjectMetrics> metrics,
  ) {
    var balance = 0;
    var revenue = 0;
    var expenses = 0;
    var highestLevel = 0;

    for (final projectMetrics in metrics) {
      balance += projectMetrics.balanceCents;
      revenue += projectMetrics.salesCents;
      expenses += projectMetrics.expensesCents;
      if (projectMetrics.levelIndex > highestLevel) {
        highestLevel = projectMetrics.levelIndex;
      }
    }

    return BusinessSummary(
      totalBalanceCents: balance,
      totalProjects: projectCount,
      businessLevel: highestLevel + 1,
      totalRevenueCents: revenue,
      totalExpensesCents: expenses,
    );
  }

  static BusinessProjectMetrics _metricsFromTotals(
    ProjectModel project,
    _ProjectTotals totals,
  ) {
    final levelIndex = _levelIndex(totals.customerCount);
    final progress = _progressToNextLevel(totals.customerCount, levelIndex);

    return BusinessProjectMetrics(
      balanceCents:
          project.initialBudgetCents + totals.salesCents - totals.expensesCents,
      salesCents: totals.salesCents,
      expensesCents: totals.expensesCents,
      customerCount: totals.customerCount,
      levelIndex: levelIndex,
      progressToNextLevel: progress,
    );
  }

  static int balanceAfter({
    required int currentBalanceCents,
    required ProjectTxnTypeEnum type,
    required int amountCents,
  }) {
    if (type == ProjectTxnTypeEnum.newCustomer) return currentBalanceCents;
    return type.increasesBudget
        ? currentBalanceCents + amountCents
        : currentBalanceCents - amountCents;
  }

  static void validateProject({
    required String name,
    required int initialBudgetCents,
  }) {
    if (name.trim().isEmpty) {
      throw const BusinessRuleException(
        BusinessRuleFailure.projectNameRequired,
      );
    }
    if (initialBudgetCents < 0 ||
        initialBudgetCents > EconomyConfig.maxMoneyCents) {
      throw const BusinessRuleException(
        BusinessRuleFailure.invalidInitialBudget,
      );
    }
  }

  static void validateTransaction({
    required int currentBalanceCents,
    required ProjectTxnTypeEnum type,
    required int amountCents,
  }) {
    if (type == ProjectTxnTypeEnum.newCustomer) {
      if (amountCents != 0) {
        throw const BusinessRuleException(
          BusinessRuleFailure.invalidCustomerAmount,
        );
      }
      return;
    }

    if (amountCents <= 0 || amountCents > EconomyConfig.maxMoneyCents) {
      throw const BusinessRuleException(BusinessRuleFailure.invalidAmount);
    }

    final after = balanceAfter(
      currentBalanceCents: currentBalanceCents,
      type: type,
      amountCents: amountCents,
    );
    if (after < 0) {
      throw const BusinessRuleException(BusinessRuleFailure.insufficientBudget);
    }
  }

  static int _levelIndex(int customers) {
    if (customers <= 0) return 0;
    var index = 0;
    while (customers >= customersRequiredForLevelIndex(index + 1)) {
      index++;
    }
    return index;
  }

  static double _progressToNextLevel(int customers, int levelIndex) {
    final currentThreshold = customersRequiredForLevelIndex(levelIndex);
    final bandSize = customersForLevelBand(levelIndex);
    if (bandSize <= 0) return 1.0;
    return ((customers - currentThreshold) / bandSize)
        .clamp(0.0, 1.0)
        .toDouble();
  }
}

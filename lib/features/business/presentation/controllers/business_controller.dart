import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/data/repositories/project_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
import 'package:life_game/core/domain/business_rules.dart';
import 'package:life_game/core/enums/project_type_enum.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/enums/request_status_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';

/// Owns Business screen state and coordinates repositories. Financial values
/// are derived from each project's initial budget and ledger; an explicit
/// project deletion removes that project's complete ledger history.
class BusinessController extends ChangeNotifier with SafeNotifyMixin {
  BusinessController({
    required this._projectRepository,
    required this._transactionRepository,
    required this._idGenerator,
    required this._clock,
  }) {
    _reload();
    _projectSubscription = _projectRepository.watchChanges().listen((_) {
      if (!_isDeletingProject) _reload();
    });
    _transactionSubscription = _transactionRepository.watchChanges().listen((
      _,
    ) {
      if (!_isDeletingProject) _reload();
    });
  }

  final ProjectRepository _projectRepository;
  final ProjectTxnRepository _transactionRepository;
  final IdGenerator _idGenerator;
  final GuardedClock _clock;

  late final StreamSubscription<void> _projectSubscription;
  late final StreamSubscription<void> _transactionSubscription;
  Future<void> _mutationTail = Future<void>.value();
  bool _isDeletingProject = false;

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _mutationTail = _mutationTail.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  List<ProjectModel> _projects = const [];
  List<ProjectTxnModel> _transactions = const [];
  Map<String, BusinessProjectMetrics> _metricsByProject = const {};
  BusinessSummary _summary = BusinessRules.summarizeMetrics(0, const []);
  RequestStatusEnum _status = RequestStatusEnum.initial;
  Object? _loadError;

  List<ProjectModel> get projects => _projects;
  RequestStatusEnum get status => _status;
  Object? get loadError => _loadError;

  BusinessSummary get summary => _summary;

  /// Home shows progress for the most advanced project at the strongest
  /// business level, matching the level exposed by [summary]. This keeps the
  /// aggregate stable when a less-developed project reaches the same level.
  double get overallProgress {
    if (_metricsByProject.isEmpty) return 0;
    var highestLevel = 0;
    for (final metrics in _metricsByProject.values) {
      if (metrics.levelIndex > highestLevel) highestLevel = metrics.levelIndex;
    }
    final leadingProjects = _metricsByProject.values
        .where((metrics) => metrics.levelIndex == highestLevel)
        .toList(growable: false);
    if (leadingProjects.isEmpty) return 0;
    // The Home aggregate represents the leading project, not an average of
    // projects tied at the same level. Pick the most advanced project at that
    // level so adding a less-developed tie cannot reduce the displayed ring.
    var leadingProgress = 0.0;
    for (final metrics in leadingProjects) {
      if (metrics.progressToNextLevel > leadingProgress) {
        leadingProgress = metrics.progressToNextLevel;
      }
    }
    return leadingProgress.clamp(0.0, 1.0).toDouble();
  }

  ProjectModel? projectById(String id) => _projectRepository.getById(id);

  BusinessProjectMetrics? metricsFor(String projectId) =>
      _metricsByProject[projectId];

  List<ProjectTxnModel> transactionsFor(String projectId) => _transactions
      .where((transaction) => transaction.projectId == projectId)
      .toList(growable: false);

  Future<void> refresh() async {
    try {
      _reload();
    } catch (error) {
      _loadError = error;
      _status = RequestStatusEnum.failure;
      notifyListeners();
    }
  }

  Future<ProjectModel> createProject({
    required String name,
    required ProjectTypeEnum type,
    required int initialBudgetCents,
    String description = '',
  }) => _serialize(() async {
    BusinessRules.validateProject(
      name: name,
      initialBudgetCents: initialBudgetCents,
    );
    final timestamp = _clock.stamp().toUtc();
    final project = ProjectModel(
      id: _idGenerator.next(),
      name: name.trim(),
      typeKey: type.name,
      description: description.trim(),
      initialBudgetCents: initialBudgetCents,
      createdAt: timestamp.millisecondsSinceEpoch,
    );
    await _projectRepository.save(project);
    _reload();
    return project;
  });

  Future<ProjectModel> updateProject({
    required String projectId,
    required String name,
    required ProjectTypeEnum type,
    required int initialBudgetCents,
    String description = '',
  }) => _serialize(() async {
    final existing = _projectRepository.getById(projectId);
    if (existing == null) {
      throw const BusinessRuleException(BusinessRuleFailure.projectNotFound);
    }

    BusinessRules.validateProject(
      name: name,
      initialBudgetCents: initialBudgetCents,
    );

    final updated = existing.copyWith(
      name: name.trim(),
      typeKey: type.name,
      description: description.trim(),
      initialBudgetCents: initialBudgetCents,
    );

    // Ensure lowering the initial budget never overdraws the historical ledger.
    final projectTransactions = _transactionRepository.getForProject(projectId);
    try {
      BusinessRules.metricsFor(updated, projectTransactions);
    } on FormatException {
      throw const BusinessRuleException(
        BusinessRuleFailure.budgetBelowTransactions,
      );
    }

    await _projectRepository.update(updated);
    _reload();
    return updated;
  });

  /// Deletes the project and its complete transaction history as one
  /// serialized operation. Transactions are removed first so no orphan ledger
  /// entries can make the Business summary invalid. A failed deletion restores
  /// the original project and transactions before the error is rethrown.
  Future<void> deleteProject(String projectId) => _serialize(() async {
    final project = _projectRepository.getById(projectId);
    if (project == null) return;

    final transactions = _transactionRepository.getForProject(projectId);
    _isDeletingProject = true;
    try {
      try {
        await _transactionRepository.deleteMany(
          transactions.map((transaction) => transaction.id),
        );
        await _projectRepository.delete(projectId);
      } catch (error, stackTrace) {
        try {
          // Restore the parent first; BusinessRules rejects transactions that
          // reference a missing project.
          if (_projectRepository.getById(projectId) == null) {
            await _projectRepository.save(project);
          }
          await _transactionRepository.saveMany(transactions);
        } catch (rollbackError, rollbackStackTrace) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: rollbackError,
              stack: rollbackStackTrace,
              library: 'life game business',
              context: ErrorDescription(
                'while restoring a Business project after deletion failed',
              ),
              informationCollector: () => [
                DiagnosticsProperty<Object>(
                  'original deletion error',
                  error,
                ),
              ],
            ),
          );
        }
        Error.throwWithStackTrace(error, stackTrace);
      }
    } finally {
      _isDeletingProject = false;
      _reload();
    }
  });

  Future<ProjectTxnModel> addTransaction({
    required String projectId,
    required ProjectTxnTypeEnum type,
    required int amountCents,
    String? note,
  }) => _serialize(() async {
    final project = _projectRepository.getById(projectId);
    if (project == null) {
      throw const BusinessRuleException(BusinessRuleFailure.projectNotFound);
    }

    // Re-read the append-only ledger while holding the controller mutation
    // queue. Cached dashboard metrics may be one event behind another write.
    final latestMetrics = BusinessRules.metricsFor(
      project,
      _transactionRepository.getForProject(projectId),
    );
    BusinessRules.validateTransaction(
      currentBalanceCents: latestMetrics.balanceCents,
      type: type,
      amountCents: amountCents,
    );

    final timestamp = _clock.stamp().toUtc();
    final transaction = ProjectTxnModel(
      id: _idGenerator.next(),
      projectId: projectId,
      typeKey: type.name,
      amountCents: amountCents,
      at: timestamp.millisecondsSinceEpoch,
      dayKey: DayKey.of(timestamp),
      note: (note?.trim().isEmpty ?? true) ? null : note!.trim(),
    );
    await _transactionRepository.save(transaction);
    _reload();
    return transaction;
  });

  void _reload() {
    if (isDisposed) return;
    try {
      _projects = _projectRepository.getAll();
      _transactions = _transactionRepository.getAll();
      _metricsByProject = BusinessRules.metricsForProjects(
        _projects,
        _transactions,
      );
      _summary = BusinessRules.summarizeMetrics(
        _projects.length,
        _metricsByProject.values,
      );
      _loadError = null;
      _status = _projects.isEmpty
          ? RequestStatusEnum.empty
          : RequestStatusEnum.success;
    } catch (error) {
      // Never keep showing stale financial totals when the current ledger
      // cannot be interpreted (for example, an unknown persisted transaction
      // type). The UI switches to its explicit failure state instead.
      _metricsByProject = const {};
      _summary = BusinessRules.summarizeMetrics(0, const []);
      _loadError = error;
      _status = RequestStatusEnum.failure;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_projectSubscription.cancel());
    unawaited(_transactionSubscription.cancel());
    super.dispose();
  }
}

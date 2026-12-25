import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/data/repositories/project_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
import 'package:life_game/core/enums/project_type_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/business/presentation/controllers/business_controller.dart';
import 'package:life_game/features/business/presentation/screens/business_screen.dart';
import 'package:life_game/features/business/presentation/widgets/add_project_fab.dart';
import 'package:life_game/features/business/presentation/widgets/add_project_sheet.dart';
import 'package:life_game/features/business/presentation/widgets/business_primary_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/screen_util_test_harness.dart';

class _InMemoryProjectRepository implements ProjectRepository {
  final Map<String, ProjectModel> _items = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  List<ProjectModel> getAll() {
    final projects = _items.values.toList();
    projects.sort((a, b) {
      final byDate = b.createdAt.compareTo(a.createdAt);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
    return List.unmodifiable(projects);
  }

  @override
  ProjectModel? getById(String id) => _items[id];

  @override
  Future<void> save(ProjectModel project) async {
    if (project.id.trim().isEmpty) {
      throw ArgumentError.value(project.id, 'project.id', 'must not be empty');
    }
    if (_items.containsKey(project.id)) {
      throw StateError('Project ${project.id} already exists.');
    }
    _items[project.id] = project;
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be empty');
    }
    if (!_items.containsKey(id)) return;
    _items.remove(id);
    _changes.add(null);
  }

  @override
  Future<void> update(ProjectModel project) async {
    if (project.id.trim().isEmpty) {
      throw ArgumentError.value(project.id, 'project.id', 'must not be empty');
    }
    if (!_items.containsKey(project.id)) {
      throw StateError('Project ${project.id} does not exist.');
    }
    _items[project.id] = project;
    _changes.add(null);
  }

  @override
  Stream<void> watchChanges() => _changes.stream;

  void close() => unawaited(_changes.close());
}

class _InMemoryProjectTxnRepository implements ProjectTxnRepository {
  final Map<String, ProjectTxnModel> _items = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  List<ProjectTxnModel> getAll() {
    final transactions = _items.values.toList();
    transactions.sort((a, b) {
      final byDate = b.at.compareTo(a.at);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
    return List.unmodifiable(transactions);
  }

  @override
  List<ProjectTxnModel> getForProject(String projectId) => getAll()
      .where((transaction) => transaction.projectId == projectId)
      .toList(growable: false);

  @override
  Future<void> save(ProjectTxnModel transaction) async {
    if (transaction.id.trim().isEmpty) {
      throw ArgumentError.value(
        transaction.id,
        'transaction.id',
        'must not be empty',
      );
    }
    if (transaction.projectId.trim().isEmpty) {
      throw ArgumentError.value(
        transaction.projectId,
        'transaction.projectId',
        'must not be empty',
      );
    }
    if (_items.containsKey(transaction.id)) {
      throw StateError('Transaction ${transaction.id} already exists.');
    }
    _items[transaction.id] = transaction;
    _changes.add(null);
  }

  @override
  Future<void> saveMany(Iterable<ProjectTxnModel> transactions) async {
    final entries = <String, ProjectTxnModel>{};
    for (final transaction in transactions) {
      if (transaction.id.trim().isEmpty) {
        throw ArgumentError.value(
          transaction.id,
          'transaction.id',
          'must not be empty',
        );
      }
      if (transaction.projectId.trim().isEmpty) {
        throw ArgumentError.value(
          transaction.projectId,
          'transaction.projectId',
          'must not be empty',
        );
      }
      entries[transaction.id] = transaction;
    }
    if (entries.isEmpty) return;
    _items.addAll(entries);
    _changes.add(null);
  }

  @override
  Future<void> deleteMany(Iterable<String> ids) async {
    final validIds = ids.where((id) => id.trim().isNotEmpty).toList();
    if (validIds.isEmpty) return;
    for (final id in validIds) {
      _items.remove(id);
    }
    _changes.add(null);
  }

  @override
  Stream<void> watchChanges() => _changes.stream;

  void close() => unawaited(_changes.close());
}

class _TestHarness {
  _TestHarness() {
    projectRepository = _InMemoryProjectRepository();
    transactionRepository = _InMemoryProjectTxnRepository();
    final clock = GuardedClock(ManualClock(DateTime(2026, 12, 23, 10)));
    controller = BusinessController(
      projectRepository: projectRepository,
      transactionRepository: transactionRepository,
      idGenerator: IdGenerator(clock: clock, random: Random(41)),
      clock: clock,
    );
  }

  late final _InMemoryProjectRepository projectRepository;
  late final _InMemoryProjectTxnRepository transactionRepository;
  late final BusinessController controller;

  void dispose() {
    controller.dispose();
    projectRepository.close();
    transactionRepository.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpScreen(
      WidgetTester tester,
      BusinessController controller,
      ) async {
    await tester.pumpWidget(
      withScreenUtil(
            (_) => ChangeNotifierProvider<BusinessController>.value(
          value: controller,
          child: MaterialApp(
            theme: AppTheme.dark,
            darkTheme: AppTheme.dark,
            home: const BusinessScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders the empty state and exposes its create-project action', (
      tester,
      ) async {
    final harness = _TestHarness();
    addTearDown(harness.dispose);
    await pumpScreen(tester, harness.controller);

    expect(find.text(AppStrings.instance.tabBusiness), findsOneWidget);
    expect(find.text(AppStrings.instance.businessNoProjects), findsOneWidget);
    expect(
      find.text(AppStrings.instance.businessNoProjectsBody),
      findsOneWidget,
    );
    expect(find.byType(AddProjectFab), findsNothing);
    expect(find.text(AppStrings.instance.businessAddProject), findsOneWidget);
  });

  testWidgets('renders project summary and project card after data loads', (
      tester,
      ) async {
    final harness = _TestHarness();
    addTearDown(harness.dispose);
    await harness.controller.createProject(
      name: 'QA Studio',
      type: ProjectTypeEnum.commercial,
      initialBudgetCents: 12500,
    );
    await pumpScreen(tester, harness.controller);

    expect(find.text('QA Studio'), findsOneWidget);
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text(AppStrings.instance.businessTotalBalance), findsOneWidget);
    expect(find.byType(AddProjectFab), findsOneWidget);
    expect(find.text(AppStrings.instance.businessNoProjects), findsNothing);
  });

  testWidgets('opens the add-project sheet from the floating action', (
      tester,
      ) async {
    final harness = _TestHarness();
    addTearDown(harness.dispose);
    await harness.controller.createProject(
      name: 'Existing Project',
      type: ProjectTypeEnum.commercial,
      initialBudgetCents: 5000,
    );
    await pumpScreen(tester, harness.controller);

    await tester.tap(find.byType(AddProjectFab));
    await tester.pumpAndSettle();

    expect(find.byType(AddProjectSheet), findsOneWidget);
    expect(find.text(AppStrings.instance.businessAddProject), findsWidgets);
  });

  testWidgets('validates required project name and money before saving', (
      tester,
      ) async {
    final harness = _TestHarness();
    addTearDown(harness.dispose);
    await pumpScreen(tester, harness.controller);

    final addButton = find.text(AppStrings.instance.businessAddProject);
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(BusinessPrimaryButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BusinessPrimaryButton));
    await tester.pumpAndSettle();
    expect(
      find.text(AppStrings.instance.businessProjectNameRequired),
      findsOneWidget,
    );
    expect(harness.controller.projects, isEmpty);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Validated Project');
    await tester.enterText(fields.at(1), '12.345');
    tester.testTextInput.hide();
    await tester.pump();
    await tester.ensureVisible(find.byType(BusinessPrimaryButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BusinessPrimaryButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.instance.businessValidMoney), findsOneWidget);
    expect(find.byType(AddProjectSheet), findsOneWidget);
    expect(harness.controller.projects, isEmpty);
  });

  testWidgets('creates a project through the real add-project form', (
      tester,
      ) async {
    final harness = _TestHarness();
    addTearDown(harness.dispose);
    await pumpScreen(tester, harness.controller);

    final addButton = find.text(AppStrings.instance.businessAddProject);
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expect(find.byType(AddProjectSheet), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'New Test Project');
    await tester.enterText(fields.at(1), '250.75');
    await tester.enterText(fields.at(2), 'Created by widget test');
    await tester.tap(find.text('Personal Skill').last);
    tester.testTextInput.hide();
    await tester.pump();
    await tester.ensureVisible(find.byType(BusinessPrimaryButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BusinessPrimaryButton));
    await tester.pumpAndSettle();

    expect(find.byType(AddProjectSheet), findsNothing);
    expect(harness.controller.projects, hasLength(1));
    expect(harness.controller.projects.single.name, 'New Test Project');
    expect(harness.controller.projects.single.initialBudgetCents, 25075);
    expect(
      harness.controller.projects.single.description,
      'Created by widget test',
    );
    expect(
      harness.controller.projects.single.type,
      ProjectTypeEnum.personalSkill,
    );
    expect(find.text('New Test Project'), findsOneWidget);
  });
}
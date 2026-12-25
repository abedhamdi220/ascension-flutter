import 'dart:io';
import 'dart:math';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:integration_test/integration_test.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/business_hive_adapters.dart';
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

Widget _buildTestApp(BusinessController controller) {
  return ScreenUtilInit(
    designSize: const Size(Constants.designWidth, Constants.designHeight),
    minTextAdapt: true,
    builder: (context, child) => ChangeNotifierProvider<BusinessController>.value(
      value: controller,
      child: MaterialApp(
        theme: AppTheme.dark,
        darkTheme: AppTheme.dark,
        home: const BusinessScreen(),
      ),
    ),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Business flow validates, creates, and reloads a project from real Hive',
    (tester) async {
      final tempDir = await Directory.systemTemp.createTemp(
        'life-game-business-it-',
      );
      Hive.init(tempDir.path);
      if (!Hive.isAdapterRegistered(HiveTypeIds.project)) {
        Hive.registerAdapter(ProjectModelAdapter());
      }
      if (!Hive.isAdapterRegistered(HiveTypeIds.projectTxn)) {
        Hive.registerAdapter(ProjectTxnModelAdapter());
      }

      const projectBoxName = 'it_business_project';
      const txnBoxName = 'it_business_project_txn';
      var projectBox = await Hive.openBox<ProjectModel>(projectBoxName);
      var txnBox = await Hive.openBox<ProjectTxnModel>(txnBoxName);

      final clock = GuardedClock(ManualClock(DateTime(2026, 12, 24, 10)));
      var controller = BusinessController(
        projectRepository: ProjectRepository(projectBox),
        transactionRepository: ProjectTxnRepository(txnBox),
        idGenerator: IdGenerator(clock: clock, random: Random(7)),
        clock: clock,
      );

      addTearDown(() async {
        controller.dispose();
        await Hive.close();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      // 1. Initial empty state
      await tester.pumpWidget(_buildTestApp(controller));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.instance.tabBusiness), findsOneWidget);
      expect(find.text(AppStrings.instance.businessNoProjects), findsOneWidget);
      expect(find.byType(AddProjectFab), findsNothing);

      // 2. Open add-project sheet
      final addButton = find.text(AppStrings.instance.businessAddProject);
      await tester.ensureVisible(addButton);
      await tester.pumpAndSettle();
      await tester.tap(addButton);
      await tester.pumpAndSettle();
      expect(find.byType(AddProjectSheet), findsOneWidget);

      // 3. Validate required name
      await tester.ensureVisible(find.byType(BusinessPrimaryButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BusinessPrimaryButton));
      await tester.pumpAndSettle();
      expect(
        find.text(AppStrings.instance.businessProjectNameRequired),
        findsOneWidget,
      );
      expect(projectBox.values, isEmpty);

      // 4. Validate invalid decimal precision
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'QA Integration Project');
      await tester.enterText(fields.at(1), '12.345');
      tester.testTextInput.hide();
      await tester.pump();
      await tester.ensureVisible(find.byType(BusinessPrimaryButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BusinessPrimaryButton));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.instance.businessValidMoney), findsOneWidget);
      expect(projectBox.values, isEmpty);

      // 5. Enter valid data and save to real Hive
      await tester.enterText(fields.at(1), '250.75');
      await tester.enterText(fields.at(2), 'Persisted in Hive');
      await tester.tap(find.text('Personal Skill').last);
      tester.testTextInput.hide();
      await tester.pump();
      await tester.ensureVisible(find.byType(BusinessPrimaryButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BusinessPrimaryButton));
      await tester.pumpAndSettle();

      expect(find.byType(AddProjectSheet), findsNothing);
      expect(find.text('QA Integration Project'), findsOneWidget);
      expect(find.byType(AddProjectFab), findsOneWidget);

      // 6. Verify real Hive box persisted the project
      expect(projectBox.values, hasLength(1));
      final stored = projectBox.values.single;
      expect(stored.name, 'QA Integration Project');
      expect(stored.initialBudgetCents, 25075);
      expect(stored.description, 'Persisted in Hive');
      expect(stored.type, ProjectTypeEnum.personalSkill);

      // 7. Reopen Hive boxes and rebuild controller to verify persistence across restarts
      controller.dispose();
      await projectBox.close();
      await txnBox.close();

      projectBox = await Hive.openBox<ProjectModel>(projectBoxName);
      txnBox = await Hive.openBox<ProjectTxnModel>(txnBoxName);
      controller = BusinessController(
        projectRepository: ProjectRepository(projectBox),
        transactionRepository: ProjectTxnRepository(txnBox),
        idGenerator: IdGenerator(clock: clock, random: Random(8)),
        clock: clock,
      );

      await tester.pumpWidget(_buildTestApp(controller));
      await tester.pumpAndSettle();

      expect(find.text('QA Integration Project'), findsOneWidget);
      expect(find.text('Level 1'), findsOneWidget);
      expect(find.text(AppStrings.instance.businessTotalBalance), findsOneWidget);
      expect(find.text(AppStrings.instance.businessNoProjects), findsNothing);
    },
  );
}
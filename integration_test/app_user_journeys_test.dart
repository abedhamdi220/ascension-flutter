import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/hive_service.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/core/models/achievement_model.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/inventory_selection_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/profession_model.dart';
import 'package:life_game/core/models/profile_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';
import 'package:life_game/core/models/session_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/models/task_model.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/features/business/presentation/screens/business_screen.dart';
import 'package:life_game/features/focus/presentation/screens/schulte_screen.dart';
import 'package:life_game/features/focus/presentation/widgets/schulte_game_widgets.dart';
import 'package:life_game/features/foundation/presentation/screens/foundation_screen.dart';
import 'package:life_game/features/home/presentation/screens/home_screen.dart';
import 'package:life_game/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:life_game/features/plan/presentation/screens/plan_screen.dart';
import 'package:life_game/features/profession/presentation/screens/profession_picker_screen.dart';
import 'package:life_game/features/profession/presentation/screens/profession_screen.dart';
import 'package:life_game/features/skills/presentation/screens/skill_page.dart';
import 'package:life_game/features/skills/presentation/screens/skill_session_screen.dart';
import 'package:life_game/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Life Game user journeys', () {
    testWidgets(
      'fresh install validates onboarding, saves profile, and opens Home',
      (tester) async {
        await _resetPersistentState();
        await app.main();
        await _pumpUntil(tester, find.text('Your real life is the game'));

        expect(find.text('1 / 3'), findsOneWidget);
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
        expect(find.text('2 / 3'), findsOneWidget);

        // A blank name must block progression and show the field validation.
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Name is required'), findsOneWidget);
        expect(find.text('2 / 3'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField).first, '   ');
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Name is required'), findsOneWidget);
        expect(find.text('2 / 3'), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).first,
          'QA Journey User',
        );
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Choose your date of birth'), findsWidgets);
        await tester.ensureVisible(
          find.text('Choose your date of birth').first,
        );
        await tester.tap(find.text('Choose your date of birth').first);
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);

        // The picker opens with the app's current day preselected. Confirming
        // it keeps this journey independent of the emulator's calendar date.
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('3 / 3'), findsOneWidget);
        expect(find.text('Every session moves you forward'), findsOneWidget);

        await tester.tap(find.text('Start your journey'));
        await _pumpUntil(tester, find.byType(HomeScreen));
        expect(find.text('Ascension'), findsOneWidget);

        final preferences = await SharedPreferences.getInstance();
        expect(preferences.getBool(PrefKeys.onboardingComplete), isTrue);
        final profile = HiveService.box<ProfileModel>(BoxNames.profile)
            .get(Constants.singletonKey);
        expect(profile, isNotNull);
        expect(profile!.name, 'QA Journey User');
        expect(profile.birthDay, isNotEmpty);
      },
    );

    testWidgets(
      'corrupt persisted profile is rejected and repaired through onboarding',
      (tester) async {
        await _resetPersistentState();
        final today = DateTime.now();
        await HiveService.box<ProfileModel>(BoxNames.profile).put(
          Constants.singletonKey,
          ProfileModel(
            name: 'Recoverable QA User',
            birthDay: 'not-a-valid-day-key',
            createdAt: today.millisecondsSinceEpoch,
          ),
        );
        final preferences = await SharedPreferences.getInstance();
        await preferences.setBool(PrefKeys.onboardingComplete, true);

        await app.main();
        await _pumpUntil(tester, find.byType(OnboardingScreen));

        expect(find.byType(HomeScreen), findsNothing);
        expect(find.text('1 / 3'), findsOneWidget);
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
        expect(find.text('2 / 3'), findsOneWidget);
        expect(find.byType(TextFormField).first, findsOneWidget);

        // The malformed saved date must not silently grant entry to Home.
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Choose your date of birth'), findsWidgets);
        await tester.tap(find.text('Choose your date of birth').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start your journey'));
        await _pumpUntil(tester, find.byType(HomeScreen));

        final repaired = HiveService.box<ProfileModel>(BoxNames.profile)
            .get(Constants.singletonKey);
        expect(repaired, isNotNull);
        expect(repaired!.name, 'Recoverable QA User');
        expect(repaired.birthDay, isNot('not-a-valid-day-key'));
        expect(preferences.getBool(PrefKeys.onboardingComplete), isTrue);
      },
    );

    testWidgets(
      'Foundation journey creates a child skill under an existing root',
      (tester) async {
        await _prepareReturningUser();
        await app.main();
        await _pumpUntil(tester, find.byType(HomeScreen));

        await tester.tap(find.text('Foundation').last);
        await tester.pumpAndSettle();
        expect(find.byType(FoundationScreen), findsOneWidget);

        final skills = HiveService.box<SkillModel>(BoxNames.skill);
        final initialCount = skills.length;
        expect(initialCount, greaterThan(0));

        await tester.tap(find.byTooltip('Add skill'));
        await tester.pumpAndSettle();
        expect(find.text('Sub-skill name'), findsOneWidget);

        // Empty input must not create an empty skill or close the sheet.
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(skills.length, initialCount);
        expect(find.text('Sub-skill name'), findsOneWidget);

        await tester.enterText(find.byType(TextField).first, 'QA Mobility');
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(find.text('QA Mobility'), findsOneWidget);
        expect(skills.length, initialCount + 1);
        final created = skills.values.singleWhere(
          (skill) => skill.name == 'QA Mobility',
        );
        expect(created.parentSkillId, isNotNull);
      },
    );

    testWidgets(
      'Plan task journey validates, saves, completes, and awards goal completion',
      (tester) async {
        await _prepareReturningUser();
        await app.main();
        await _pumpUntil(tester, find.byType(HomeScreen));

        await tester.tap(find.text('Plan').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Add New Goal'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField).first,
          'Complete QA Task Goal',
        );
        await tester.tap(find.text('Add Goal').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Complete QA Task Goal').first);
        await tester.pumpAndSettle();
        expect(find.text("Today's Tasks"), findsOneWidget);
        await tester.ensureVisible(find.byTooltip('Add Task'));
        await tester.tap(find.byTooltip('Add Task'));
        await tester.pumpAndSettle();
        expect(find.text('Task Name'), findsOneWidget);

        await tester.tap(find.text('Add').last);
        await tester.pumpAndSettle();
        expect(find.text('Enter a task name.'), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).first,
          'Finish the first QA task',
        );
        await tester.ensureVisible(find.text('Add').last);
        tester.testTextInput.hide();
        await tester.pump();
        await tester.tap(find.text('Add').last);
        await tester.pumpAndSettle();

        expect(find.text('Finish the first QA task'), findsOneWidget);
        final tasks = HiveService.box<TaskModel>(BoxNames.task);
        expect(tasks.length, 1);
        expect(tasks.values.single.done, isFalse);

        await tester.ensureVisible(find.byTooltip('Mark complete'));
        await tester.tap(find.byTooltip('Mark complete'));
        await tester.pumpAndSettle();
        expect(find.text('You reached the summit'), findsOneWidget);
        expect(tasks.values.single.done, isTrue);
        final goals = HiveService.box<GoalModel>(BoxNames.goal);
        expect(goals.values.single.isCompleted, isTrue);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Complete QA Task Goal'), findsWidgets);
      },
    );

    testWidgets(
      'Recover opens Schulte, suspends input in background, and resumes safely',
      (tester) async {
        await _prepareReturningUser();
        await app.main();
        await _pumpUntil(tester, find.byType(HomeScreen));

        await tester.tap(find.text('Recover Focus'));
        await tester.pumpAndSettle();
        expect(find.text('Schulte table'), findsOneWidget);
        await tester.tap(find.text('Schulte table').first);
        // Schulte owns a 100ms display ticker; use bounded pumps instead of
        // pumpAndSettle while the game route is mounted.
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        expect(find.byType(SchulteScreen), findsOneWidget);

        var board = tester.widget<SchulteBoard>(find.byType(SchulteBoard));
        expect(board.enabled, isTrue);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        board = tester.widget<SchulteBoard>(find.byType(SchulteBoard));
        expect(board.enabled, isFalse);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        board = tester.widget<SchulteBoard>(find.byType(SchulteBoard));
        expect(board.enabled, isTrue);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'returning user reaches the main shell and can visit every primary tab',
      (tester) async {
        await _prepareReturningUser();
        await app.main();
        await _pumpUntil(tester, find.byType(HomeScreen));

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text('Ascension'), findsOneWidget);

        final destinations = <({String label, Type screenType})>[
          (label: 'Foundation', screenType: FoundationScreen),
          (label: 'Profession', screenType: ProfessionTab),
          (label: 'Business', screenType: BusinessScreen),
          (label: 'Plan', screenType: PlanScreen),
          (label: 'Home', screenType: HomeScreen),
        ];

        for (final destination in destinations) {
          await tester.tap(find.text(destination.label).last);
          await tester.pumpAndSettle();
          expect(
            find.byType(destination.screenType),
            findsAtLeastNWidgets(1),
            reason: 'The ${destination.label} destination should be built.',
          );
        }
      },
    );

    testWidgets(
      'Business journey creates a project and rejects an overdraft transaction',
      (tester) async {
        await _prepareReturningUser();
        await app.main();
        await _pumpUntil(tester, find.byType(HomeScreen));

        await tester.tap(find.text('Business').last);
        await tester.pumpAndSettle();
        expect(find.text('No projects yet'), findsOneWidget);

        await tester.tap(find.text('Add Project').first);
        await tester.pumpAndSettle();
        expect(find.text('Project Name'), findsOneWidget);

        final projectFields = find.byType(TextFormField);
        await tester.enterText(projectFields.at(0), 'QA Commerce Project');
        await tester.enterText(projectFields.at(1), '1000');
        await tester.ensureVisible(find.text('Add Project').last);
        await tester.tap(find.text('Add Project').last);
        await tester.pumpAndSettle();

        expect(find.text('QA Commerce Project'), findsWidgets);
        final projectBox = HiveService.box<ProjectModel>(BoxNames.project);
        expect(projectBox.length, 1);

        await tester.tap(find.text('QA Commerce Project').first);
        await tester.pumpAndSettle();
        expect(find.text('Recent Transactions'), findsOneWidget);

        await tester.tap(find.text('Purchase'));
        await tester.pumpAndSettle();
        expect(find.text('Budget after transaction'), findsOneWidget);

        final amountField = find.byType(TextFormField).first;
        // Empty and zero values must be rejected without writing ledger rows.
        await tester.ensureVisible(find.text('Record Transaction'));
        await tester.tap(find.text('Record Transaction'));
        await tester.pumpAndSettle();
        expect(
          find.text('Enter a valid amount using up to two decimal places.'),
          findsOneWidget,
        );
        expect(HiveService.box<ProjectTxnModel>(BoxNames.projectTxn).length, 0);

        await tester.enterText(amountField, '0');
        await tester.ensureVisible(find.text('Record Transaction'));
        tester.testTextInput.hide();
        await tester.pump();
        await tester.tap(find.text('Record Transaction'));
        await tester.pumpAndSettle();
        expect(
          find.text('Enter a valid amount using up to two decimal places.'),
          findsOneWidget,
        );

        await tester.enterText(amountField, '2000');
        // TransactionSheet validates on submit (its Form does not use
        // autovalidate-on-change). Trigger the same action a user must take
        // before asserting that the overdraft is rejected.
        await tester.ensureVisible(find.text('Record Transaction'));
        tester.testTextInput.hide();
        await tester.pump();
        await tester.tap(find.text('Record Transaction'));
        await tester.pumpAndSettle();
        expect(
          find.text('This transaction exceeds the available project budget.'),
          findsOneWidget,
        );
        expect(find.text('Record Transaction'), findsOneWidget);
        expect(HiveService.box<ProjectTxnModel>(BoxNames.projectTxn).length, 0);

        await tester.enterText(amountField, '250');
        await tester.ensureVisible(find.text('Record Transaction'));
        tester.testTextInput.hide();
        await tester.pump();
        await tester.tap(find.text('Record Transaction'));
        await tester.pumpAndSettle();

        expect(find.text('Purchase'), findsWidgets);
        final transactions = HiveService.box<ProjectTxnModel>(
          BoxNames.projectTxn,
        );
        expect(transactions.length, 1);
        expect(transactions.values.single.type, ProjectTxnTypeEnum.purchase);
        // The expense is stored in the ledger and reflected in the project UI.
        expect(find.text(r'$750'), findsWidgets);

        // A sale increases available budget.
        await tester.tap(find.text('Sell').first);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, '100');
        await tester.ensureVisible(find.text('Record Transaction'));
        tester.testTextInput.hide();
        await tester.pump();
        await tester.tap(find.text('Record Transaction'));
        await tester.pumpAndSettle();
        expect(transactions.length, 2);
        expect(
          transactions.values.any((txn) => txn.type == ProjectTxnTypeEnum.sell),
          isTrue,
        );
        expect(find.text(r'$850'), findsWidgets);

        // A new customer increments customer metrics but has no money amount.
        await tester.tap(find.text('New Customer').first);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Record one new customer. The project budget will not change.',
          ),
          findsOneWidget,
        );
        await tester.enterText(
          find.byType(TextFormField).first,
          'First QA customer',
        );
        await tester.ensureVisible(find.text('Record Transaction'));
        tester.testTextInput.hide();
        await tester.pump();
        await tester.tap(find.text('Record Transaction'));
        await tester.pumpAndSettle();
        expect(transactions.length, 3);
        final customerTxn = transactions.values.singleWhere(
          (txn) => txn.type == ProjectTxnTypeEnum.newCustomer,
        );
        expect(customerTxn.amountCents, 0);
        expect(customerTxn.note, 'First QA customer');
        expect(find.text(r'$850'), findsWidgets);

        // Promotion is another expense and uses the same balance guard.
        await tester.tap(find.text('Promote').first);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, '50');
        await tester.ensureVisible(find.text('Record Transaction'));
        tester.testTextInput.hide();
        await tester.pump();
        await tester.tap(find.text('Record Transaction'));
        await tester.pumpAndSettle();
        expect(transactions.length, 4);
        expect(
          transactions.values.any(
            (txn) => txn.type == ProjectTxnTypeEnum.promote,
          ),
          isTrue,
        );
        expect(find.text(r'$800'), findsWidgets);

        // The detail route owns the nested navigator; close it before using
        // the shell navigation bar again.
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        // Leaving and returning to the tab must not lose the persisted project.
        await tester.tap(find.text('Home').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Business').last);
        await tester.pumpAndSettle();
        expect(find.text('QA Commerce Project'), findsWidgets);
      },
    );

    testWidgets('Plan journey blocks an empty goal and persists a valid goal', (
      tester,
    ) async {
      await _prepareReturningUser();
      await app.main();
      await _pumpUntil(tester, find.byType(HomeScreen));

      await tester.tap(find.text('Plan').last);
      await tester.pumpAndSettle();
      expect(find.text('No goals yet'), findsOneWidget);

      await tester.tap(find.byTooltip('Add New Goal'));
      await tester.pumpAndSettle();
      expect(find.text('Goal Name'), findsOneWidget);

      await tester.tap(find.text('Add Goal').last);
      await tester.pumpAndSettle();
      expect(find.text('Enter a goal name.'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'Complete QA Journey',
      );
      await tester.ensureVisible(find.text('Add Goal').last);
      await tester.tap(find.text('Add Goal').last);
      await tester.pumpAndSettle();

      expect(find.text('Complete QA Journey'), findsWidgets);
      expect(HiveService.box<GoalModel>(BoxNames.goal).length, 1);
    });

    testWidgets(
      'Spend journey starts exactly one session and clears it after confirmation',
      (tester) async {
        await _prepareReturningUser();
        await app.main();
        await _pumpUntil(tester, find.byType(HomeScreen));

        await tester.tap(find.text('Spend Focus'));
        await tester.pumpAndSettle();
        expect(find.text('Choose an activity'), findsOneWidget);
        expect(find.text('Start session'), findsOneWidget);

        await tester.tap(find.text('Start session'));
        // The active route owns a one-second periodic timer, so avoid
        // pumpAndSettle while that timer is running.
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        expect(find.text('End session'), findsOneWidget);
        expect(
          (await SharedPreferences.getInstance()).getString(
            PrefKeys.activeSpendSession,
          ),
          isNotNull,
        );

        await tester.tap(find.text('End session'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(find.text('End Spend session?'), findsOneWidget);
        await tester.tap(find.text('End session').last);
        await _pumpUntil(tester, find.byType(HomeScreen));

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(
          (await SharedPreferences.getInstance()).getString(
            PrefKeys.activeSpendSession,
          ),
          isNull,
        );
      },
    );

    testWidgets(
      'Profession journey creates a preset, practices a skill, and durably completes the session',
      (tester) async {
        await _prepareReturningUser();
        await app.main();
        await _pumpUntil(tester, find.byType(HomeScreen));

        await tester.tap(find.text('Profession').last);
        await tester.pumpAndSettle();
        await _pumpUntil(tester, find.text('Choose your profession'));
        expect(find.byType(ProfessionPickerScreen), findsOneWidget);

        await tester.ensureVisible(find.text('Tour Guide').first);
        await tester.tap(find.text('Tour Guide').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start your journey'));
        await _pumpUntil(tester, find.byType(ProfessionScreen));
        expect(find.text('Tour Guide'), findsWidgets);
        expect(HiveService.box<ProfessionModel>(BoxNames.profession).length, 1);
        expect(
          HiveService.box<CharacteristicModel>(BoxNames.characteristic).length,
          greaterThan(0),
        );

        await tester.ensureVisible(find.text('Storytelling').first);
        await tester.tap(find.text('Storytelling').first);
        await _pumpUntil(tester, find.byType(SkillPage));
        expect(find.text('Activities linked to Storytelling'), findsOneWidget);
        await tester.ensureVisible(find.text('Start timer'));
        await tester.tap(find.text('Start timer'));
        await _pumpUntil(
          tester,
          find.byType(SkillSessionScreen),
          settle: false,
        );

        final preferences = await SharedPreferences.getInstance();
        String activeSessionJson() {
          final raw = preferences.getString(PrefKeys.activeSession);
          expect(raw, isNotNull, reason: 'A skill session must be persisted.');
          return raw!;
        }

        var active = jsonDecode(activeSessionJson()) as Map<String, dynamic>;
        expect(active['id'], isA<String>());
        expect(active['skillId'], isA<String>());
        expect(active['pausedAt'], isNull);

        // Manual pause/resume must update the durable session state.
        await tester.tap(find.text('Pause'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump();
        active = jsonDecode(activeSessionJson()) as Map<String, dynamic>;
        expect(active['pausedAt'], isA<int>());
        expect(active['pauseReason'], 'manual');
        expect(find.text('Resume'), findsOneWidget);

        await tester.tap(find.text('Resume'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump();
        active = jsonDecode(activeSessionJson()) as Map<String, dynamic>;
        expect(active['pausedAt'], isNull);

        // Backgrounding pauses UI refresh but must not orphan the active session.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(find.byType(SkillSessionScreen), findsOneWidget);
        active = jsonDecode(activeSessionJson()) as Map<String, dynamic>;
        expect(active['id'], isA<String>());
        expect(active['pausedAt'], isNull);

        await tester.tap(find.text('Finish session'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump();
        expect(find.text('What did you accomplish?'), findsOneWidget);
        await tester.tap(find.textContaining('×2').first);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Save').first);
        await tester.tap(find.text('Save').first);
        await _pumpUntil(tester, find.text('Session completed'));

        // The result is durable until the user acknowledges it.
        active = jsonDecode(activeSessionJson()) as Map<String, dynamic>;
        expect(active['completionPlan'], isNotNull);
        final sessionBox = HiveService.box<SessionModel>(BoxNames.session);
        expect(sessionBox.length, 1);
        expect(sessionBox.values.single.skillId, active['skillId']);

        await tester.ensureVisible(find.text('Save').last);
        await tester.tap(find.text('Save').last);
        await _pumpUntil(tester, find.byType(SkillPage));
        expect(preferences.getString(PrefKeys.activeSession), isNull);
        expect(sessionBox.length, 1);
        expect(sessionBox.values.single.weight, inInclusiveRange(0, 3));
      },
    );

    testWidgets(
      'Profile journey opens inventory categories, achievements, statistics, and empty reports',
      (tester) async {
        await _prepareReturningUser();
        await app.main();
        await _pumpUntil(tester, find.byType(HomeScreen));

        await tester.tap(find.byTooltip('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Character Inventory'), findsOneWidget);

        await tester.tap(find.text('Character Inventory').last);
        await tester.pumpAndSettle();
        expect(find.text('Pieces'), findsOneWidget);
        await tester.tap(find.text('Titles'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Badges'));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Achievements').last);
        await tester.pumpAndSettle();
        expect(find.text('Achievements'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Statistics').last);
        await tester.pumpAndSettle();
        expect(find.text('Statistics'), findsOneWidget);
        expect(find.text('Week'), findsOneWidget);
        expect(find.text('Month'), findsOneWidget);
        expect(find.text('Year'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Daily Reports').last);
        await tester.pumpAndSettle();
        expect(find.text('Daily Reports'), findsOneWidget);
        expect(find.text('No daily reports yet'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Settings').last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Personal Information'));
        await tester.ensureVisible(find.text('Returning QA User'));
        await tester.tap(find.text('Returning QA User').last);
        await tester.pumpAndSettle();
        expect(find.text('Edit personal information'), findsOneWidget);

        // Invalid edits must not overwrite the saved profile.
        final nameField = find.byType(TextFormField).first;
        await tester.enterText(nameField, '   ');
        await tester.ensureVisible(find.text('Save').last);
        tester.testTextInput.hide();
        await tester.pump();
        await tester.tap(find.text('Save').last);
        await tester.pumpAndSettle();
        expect(find.text('Name is required'), findsOneWidget);
        expect(
          HiveService.box<ProfileModel>(BoxNames.profile)
              .get(Constants.singletonKey)!
              .name,
          'Returning QA User',
        );

        await tester.enterText(nameField, 'Edited QA User');
        await tester.ensureVisible(find.text('Save').last);
        tester.testTextInput.hide();
        await tester.pump();
        await tester.tap(find.text('Save').last);
        await tester.pumpAndSettle();
        expect(
          HiveService.box<ProfileModel>(BoxNames.profile)
              .get(Constants.singletonKey)!
              .name,
          'Edited QA User',
        );
      },
    );

    testWidgets(
      'Profile settings switch changes and persists the application theme',
      (tester) async {
        await _prepareReturningUser();
        await app.main();
        await _pumpUntil(tester, find.byType(HomeScreen));

        await tester.tap(find.byTooltip('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Character Inventory'), findsOneWidget);
        await tester.tap(find.text('Settings').last);
        await tester.pumpAndSettle();
        expect(find.text('Appearance'), findsOneWidget);

        final themeSwitch = find.byType(Switch).first;
        expect(tester.widget<Switch>(themeSwitch).value, isTrue);
        await tester.tap(themeSwitch);
        await tester.pumpAndSettle();

        final preferences = await SharedPreferences.getInstance();
        expect(preferences.getBool(PrefKeys.isDarkMode), isFalse);
        expect(tester.widget<Switch>(themeSwitch).value, isFalse);

        // Recreate the app bootstrap against the same device storage. This is
        // not a substitute for force-stop testing, but proves the preference
        // is read again when dependencies and the root widget are rebuilt.
        await tester.pumpWidget(const SizedBox.shrink());
        await app.main();
        await _pumpUntil(tester, find.byType(HomeScreen));
        expect(
          Theme.of(tester.element(find.byType(HomeScreen))).brightness,
          Brightness.light,
        );
      },
    );
  });
}

Future<void> _resetPersistentState() async {
  // Clear the native stores before Flutter storage. The native alarms, Eye
  // Break due markers, notification-tap queue, and launcher-widget queue live
  // outside Hive/SharedPreferences and would otherwise leak between journeys.
  final sessionNotifications = SessionNotificationService();
  expect(await sessionNotifications.cancelAll(), isTrue);
  for (final feature in SessionNotificationFeature.values) {
    expect(
      await sessionNotifications.setFeatureEnabled(
        feature: feature,
        enabled: false,
        restore: false,
      ),
      isTrue,
    );
  }

  const eyeBreakNotifications = EyeBreakNotificationService();
  expect(await eyeBreakNotifications.cancel(), isTrue);
  expect(await eyeBreakNotifications.setEnabled(false), isTrue);
  expect(await eyeBreakNotifications.hasBreakDue(), isFalse);
  expect(await eyeBreakNotifications.hasAutomaticBreakDue(), isFalse);
  expect(await eyeBreakNotifications.hasRecoveryBreakDue(), isFalse);

  final pendingNotificationTaps = await eyeBreakNotifications
      .peekPendingNotificationTaps();
  for (final event in pendingNotificationTaps) {
    expect(
      await eyeBreakNotifications.acknowledgeNotificationTap(event.id),
      isTrue,
    );
  }
  expect(await eyeBreakNotifications.peekPendingNotificationTaps(), isEmpty);

  const widgetChannel = MethodChannel('com.example.game/home_widget');
  final pendingWidgetActions =
      await widgetChannel.invokeMethod<List<dynamic>>('peekPendingActions') ??
      const <dynamic>[];
  for (final entry in pendingWidgetActions) {
    expect(entry, isA<Map>());
    final actionId = (entry as Map)['id'];
    expect(actionId, isA<String>());
    expect((actionId as String).trim(), isNotEmpty);
    expect(
      await widgetChannel.invokeMethod<bool>(
        'ackWidgetAction',
        <String, Object>{'id': actionId},
      ),
      isTrue,
    );
  }
  expect(
    await widgetChannel.invokeMethod<List<dynamic>>('peekPendingActions'),
    isEmpty,
  );
  await widgetChannel.invokeMethod<void>('updateSnapshot', <String, Object>{
    'attentionPercent': 100,
    'attentionZone': 'Deep Focus',
    'dailyRank': 'Black Iron',
  });

  final preferences = await SharedPreferences.getInstance();
  await preferences.clear();

  if (!HiveService.isReady) {
    await HiveService.init();
  }
  // HiveService opens each persisted box with a concrete model type. Keep the
  // integration-test reset equally explicit: Hive rejects reopening an already
  // open typed box through Box<dynamic> (the generic default).
  // The key-set assertion forces this reset map to be updated whenever a new
  // persistent box is added to BoxNames.all.
  final clearBoxByName = <String, Future<void> Function()>{
    BoxNames.profile: () async {
      await HiveService.box<ProfileModel>(BoxNames.profile).clear();
    },
    BoxNames.progress: () async {
      await HiveService.box<ProgressModel>(BoxNames.progress).clear();
    },
    BoxNames.ledger: () async {
      await HiveService.box<PointsEntryModel>(BoxNames.ledger).clear();
    },
    BoxNames.session: () async {
      await HiveService.box<SessionModel>(BoxNames.session).clear();
    },
    BoxNames.profession: () async {
      await HiveService.box<ProfessionModel>(BoxNames.profession).clear();
    },
    BoxNames.characteristic: () async {
      await HiveService.box<CharacteristicModel>(BoxNames.characteristic)
          .clear();
    },
    BoxNames.skill: () async {
      await HiveService.box<SkillModel>(BoxNames.skill).clear();
    },
    BoxNames.spendItem: () async {
      await HiveService.box<SpendItemModel>(BoxNames.spendItem).clear();
    },
    BoxNames.attentionLog: () async {
      await HiveService.box<AttentionRecordModel>(BoxNames.attentionLog)
          .clear();
    },
    BoxNames.project: () async {
      await HiveService.box<ProjectModel>(BoxNames.project).clear();
    },
    BoxNames.projectTxn: () async {
      await HiveService.box<ProjectTxnModel>(BoxNames.projectTxn).clear();
    },
    BoxNames.goal: () async {
      await HiveService.box<GoalModel>(BoxNames.goal).clear();
    },
    BoxNames.task: () async {
      await HiveService.box<TaskModel>(BoxNames.task).clear();
    },
    BoxNames.achievement: () async {
      await HiveService.box<AchievementModel>(BoxNames.achievement).clear();
    },
    BoxNames.inventory: () async {
      await HiveService.box<InventorySelectionModel>(BoxNames.inventory)
          .clear();
    },
    BoxNames.dailyRankSnapshot: () async {
      await HiveService.box<DailyRankSnapshotModel>(BoxNames.dailyRankSnapshot)
          .clear();
    },
  };
  expect(
    clearBoxByName.keys.toSet(),
    BoxNames.all.toSet(),
    reason: 'Every persisted Hive box must be cleared with its registered model type.',
  );
  for (final boxName in BoxNames.all) {
    await clearBoxByName[boxName]!();
  }

  // Do not let the OS permission sheet interrupt automated UI navigation.
  // Permission-granted/denied behavior is covered by the Android device matrix.
  await preferences.setBool(PrefKeys.eyeBreakEnabled, false);
  await preferences.setBool(PrefKeys.spendSessionNotificationsEnabled, false);
  await preferences.setBool(PrefKeys.chessSessionNotificationsEnabled, false);
  await preferences.setBool(PrefKeys.skillSessionNotificationsEnabled, false);
  await preferences.setBool(PrefKeys.isDarkMode, true);
}

Future<void> _prepareReturningUser() async {
  await _resetPersistentState();
  final today = DateTime.now();
  final birthDate = DateTime(today.year - 30, today.month, today.day);
  await HiveService.box<ProfileModel>(BoxNames.profile).put(
    Constants.singletonKey,
    ProfileModel(
      name: 'Returning QA User',
      birthDay: DayKey.of(birthDate),
      createdAt: today.millisecondsSinceEpoch,
    ),
  );
  final preferences = await SharedPreferences.getInstance();
  await preferences.setBool(PrefKeys.onboardingComplete, true);
}

Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  bool settle = true,
}) async {
  const step = Duration(milliseconds: 250);
  const maxSteps = 80;
  for (var i = 0; i < maxSteps && finder.evaluate().isEmpty; i++) {
    await tester.pump(step);
  }
  expect(finder, findsAtLeastNWidgets(1));
  if (settle) {
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 20),
    );
  }
}

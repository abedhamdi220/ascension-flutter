class AppStrings {
  AppStrings._();

  static final AppStrings instance = AppStrings._();

  String get app_name => 'Ascension';

  String get splash_tagline => 'PLAY · PLAN · ACHIEVE';

  String get async_loading => 'Loading';

  String get async_errorTitle => 'Couldn\'t load your data';

  String get async_errorBody => 'Check your storage space and try again.';

  String get async_retry => 'Try again';

  String get async_emptyTitle => 'Nothing here yet';

  String get continueLabel => 'Continue';

  String get next => 'Next';

  String get back => 'Back';

  String get skip => 'Skip';

  String get startJourney => 'Start your journey';

  String onboardingStep(int step) {
    return '$step / 3';
  }

  String get onboardingWelcome => 'Welcome to Ascension';

  String get onboardingIdeaTitle => 'Your real life is the game';

  String get onboardingIdeaBody =>
      'You are the character you build. Choose what to improve, take action, earn experience, and repeat the cycle.';

  String get onboardingCharacterMessage =>
      'Your character reflects what you build in everyday life.';

  String get onboardingAboutYou => 'Your profile';

  String get onboardingProfileTitle => 'Tell us about yourself';

  String get onboardingProfileBody =>
      'Your name and age appear beneath your chess piece on Home.';

  String get fullName => 'Name';

  String get enterYourName => 'Enter your name';

  String get nameRequired => 'Name is required';

  String get birthDate => 'Date of birth';

  String get chooseBirthDate => 'Choose your date of birth';

  String get birthDateRequired => 'Choose your date of birth';

  String ageYears(int age) {
    return '$age years old';
  }

  String get replayKeepsData =>
      'Replaying the introduction does not change your saved information.';

  String get onboardingHowItWorks => 'How progress works';

  String get onboardingProgressTitle => 'Every session moves you forward';

  String get onboardingProgressBody =>
      'XP comes from time spent developing skills, not from Spend, Recover, or tasks.';

  String get minutes => 'minutes';

  String tenMinutesOnePoint(int minutes) {
    return '$minutes minutes of active work earns one point for the skill you are practicing.';
  }

  String oneThousandLevel(int xp) {
    return 'Every $xp XP increases your character level.';
  }

  String get levels => 'levels';

  String sixtyLevelsDescription(int levels) {
    return 'A $levels-level journey, from Pawn to King.';
  }

  String get onboardingEncouragement => 'Start small, then keep repeating.';

  String get saveFailed => 'Couldn\'t save your changes. Try again.';

  String get settings => 'Settings';

  String get appearance => 'Appearance';

  String get darkMode => 'Dark mode';

  String get lightMode => 'Light mode';

  String get appearanceDescription =>
      'Choose the appearance used throughout life game.';

  String get eyeRestTime => 'Eye Rest Time';
  String get eyeRestReminder => 'Eye rest reminder';

  String get eyeRestDescription =>
      'Remind me to take a short break during supported work sessions.';

  String get sessionNotifications => 'Session Notifications';

  String get sessionNotificationsDescription =>
      'Choose which session alerts and live timers can appear. Turning these off does not stop or pause a session.';

  String get spendSessionNotifications => 'Spend sessions';

  String get spendSessionNotificationsDescription =>
      'Target alerts, time-limit alerts, and the live timer.';

  String get chessSessionNotifications => 'Chess sessions';

  String get chessSessionNotificationsDescription =>
      'Check-in alerts, time-limit alerts, and the live timer.';

  String get skillSessionNotifications => 'Skill sessions';

  String get skillSessionNotificationsDescription =>
      'Time-limit alerts and the live practice timer.';

  String everyMinutes(int minutes) {
    return 'Every $minutes minutes';
  }

  String get spendActivities => 'Spend Activities';

  String get spendActivitiesDescription =>
      'Set how much attention each activity consumes per 10 minutes. Archiving hides it from Spend while keeping its history.';

  String get noSpendActivities => 'No active activities. Add a new activity.';

  String get addActivity => 'Add activity';

  String get editActivity => 'Edit activity';

  String get activityName => 'Activity name';

  String lossPerTenMinutes(int loss) {
    return '$loss% loss every 10 minutes';
  }

  String get lossPerTenMinutesLabel => 'Attention loss per 10 minutes (%)';

  String lossRangeHint(int min, int max) {
    return 'From $min to $max';
  }

  String lossRangeError(int min, int max) {
    return 'Enter a percentage from $min to $max';
  }

  String get personalInformation => 'Personal information';

  String get profileNotAvailable => 'Profile unavailable';

  String get replayOnboarding => 'Replay introduction';

  String get editPersonalInformation => 'Edit personal information';

  String get cancel => 'Cancel';

  String get save => 'Save';

  String get edit => 'Edit';

  String get archive => 'Archive';

  String get archiveActivity => 'Archive activity';

  String get archiveActivityConfirmation =>
      'This activity will disappear from Spend, while its previous records remain. Continue?';

  String get spendDeepReading => 'Deep Reading';

  String get spendLearning => 'Learning';

  String get spendSocialMedia => 'Social Media';

  String get spendEntertainment => 'Entertainment';

  String welcomeUser(String name) {
    return 'Welcome, $name';
  }

  String get phaseTwoComing =>
      'The onboarding phase is complete. Home and the level system will be built in Phase 2.';

  String get phaseOneComplete =>
      'Your profile and initial settings are saved on this device.';

  String get openSettings => 'Open settings';

  String get activityPoints => 'Activity Points';

  String get activityPointsDescription =>
      'Set a separate bonus for each skill activity. This bonus is added to Character XP only and does not increase Skill XP.';

  String bonusXpShort(int xp) {
    return '+$xp XP';
  }

  String get foundationMuscles => 'Muscles';

  String get foundationTendons => 'Tendons';

  String get foundationHeart => 'Heart';

  String get foundationCardio => 'Cardio';

  String get foundationFlexibility => 'Flexibility';

  String get activityPushUps => 'Push-ups';

  String get activityWeightlifting => 'Weightlifting';

  String get activityPullUps => 'Pull-ups';

  String get activitySquats => 'Squats';

  String get activityPlank => 'Plank';

  String get activityJointMobility => 'Joint Mobility';

  String get activityEccentricTraining => 'Eccentric Training';

  String get activityResistanceBands => 'Resistance Bands';

  String get activityIsometricHolds => 'Isometric Holds';

  String get activityBriskWalking => 'Brisk Walking';

  String get activityCycling => 'Cycling';

  String get activitySlowJogging => 'Slow Jogging';

  String get activitySwimming => 'Swimming';

  String get activityRunning => 'Running';

  String get activityJumpRope => 'Jump Rope';

  String get activityHiit => 'HIIT';

  String get activityRowing => 'Rowing';

  String get activityStaticStretching => 'Static Stretching';

  String get activityDynamicStretching => 'Dynamic Stretching';

  String get activityYoga => 'Yoga';

  String get activityMobilityFlow => 'Mobility Flow';

  String get homeCharacterStatus => 'Character Status';

  String get homeProfileTooltip => 'Profile';

  String get homeJourneyTagline => 'PLAY · PLAN · ACHIEVE';

  String homeGreeting(String? name) => name == null || name.trim().isEmpty
      ? 'Welcome back'
      : 'Welcome back, $name';

  String get homeJourneyContinues => 'Your journey continues';

  String get homeStreakUnit => 'DAYS';

  String get homeCurrentState => 'CURRENT STATE';

  String get homeFourPillars => 'Your four pillars';

  String get homeMaxLevel => 'MAX LEVEL';

  String homeStreakSemantics(int days) {
    return 'Current streak: $days days';
  }

  String homeAgeLine(int age) {
    return '$age years old';
  }

  String homeCharacterLine(int level, String piece, String title) {
    return 'Level $level · $piece · $title';
  }

  String homeXpProgress(String total, String current, String target) {
    return 'XP $total · $current / $target to next level';
  }

  String homeXpMax(String total) {
    return 'XP $total · Maximum level reached';
  }

  String get homeFocus => 'Focus';

  String homeFocusValue(String zone, int value) {
    return '$zone Focus · $value%';
  }

  String get homeSpendFocus => 'Spend Focus';

  String get homeRecoverFocus => 'Recover Focus';

  String get homeFocusComingSoon =>
      'Spend and Recover activities will be available in phase 4.';

  String get homeLifeDevelopment => 'Life Development';

  String get homeDailyPerformance => 'Daily Performance';

  String homeDailyXp(int xp, String tier) {
    return '$xp XP · $tier';
  }

  String homeRemainingToTier(int count, String tier) {
    return '$count XP remaining to reach $tier';
  }

  String get homeTopRankReached => 'Today\'s highest rank reached';

  String homeLevelShort(int level) {
    return 'Lv $level';
  }

  String get homeFoundation => 'Foundation';

  String get homeProfession => 'Profession';

  String get homeBusiness => 'Business';

  String get homePlan => 'Plan';

  String get homeFoundationDescription => 'Build your physical foundation';

  String get homeProfessionDescription => 'Build your professional identity';

  String get homeBusinessDescription => 'Grow your projects';

  String get homePlanDescription => 'Track your goals';

  String get tabFoundation => 'Foundation';

  String get tabProfession => 'Profession';

  String get tabBusiness => 'Business';

  String get tabPlan => 'Plan';

  // Business feature copy (English-only UI).
  String get businessTagline => 'Build Your Business Empire';
  String get businessTotalBalance => 'Total Balance';
  String get businessTotalProjects => 'Total Projects';
  String get businessLevel => 'Business Level';
  String get businessTotalRevenue => 'Total Revenue';
  String get businessTotalExpenses => 'Total Expenses';
  String get businessProjects => 'Projects';
  String get businessAddProject => 'Add Project';
  String get businessEditProject => 'Edit Project';
  String get businessSaveProject => 'Save Changes';
  String get businessDeleteProject => 'Delete Project';
  String get businessProjectOptions => 'Project options';
  String get businessProjectUpdated => 'Project updated.';
  String get businessProjectDeleted => 'Project deleted.';
  String get businessCancel => 'Cancel';
  String get businessDelete => 'Delete';
  String get businessConfirmDelete => 'Confirm Delete';
  String businessDeleteProjectConfirm(String name, int transactionCount) =>
      transactionCount == 0
      ? 'Delete "$name"? This action cannot be undone.'
      : 'Delete "$name" and its $transactionCount recorded ${transactionCount == 1 ? 'transaction' : 'transactions'}? This action cannot be undone.';
  String get businessNoProjects => 'No projects yet';
  String get businessNoProjectsBody =>
      'Create your first project and start building your business.';
  String get businessProjectUnavailable =>
      'This project is no longer available.';
  String get businessProjectName => 'Project Name';
  String get businessProjectNameHint => 'e.g. Tour Guide Business';
  String get businessProjectNameRequired => 'Enter a project name.';
  String get businessProjectType => 'Project Type';
  String get businessInitialBudget => 'Initial Budget';
  String get businessProjectDescription => 'Project Description';
  String get businessBudget => 'Budget';
  String get businessCustomers => 'customers';
  String get businessCustomerSingular => 'customer';
  String get businessSales => 'Sales';
  String get businessRecentTransactions => 'Recent Transactions';
  String get businessNoTransactions => 'No transactions recorded yet.';
  String get businessReducesBudget => 'Reduces the budget';
  String get businessIncreasesBudget => 'Increases the budget';
  String get businessAddsCustomer => '+1 customer';
  String get businessAmount => 'Amount';
  String get businessNoteOptional => 'Note (optional)';
  String get businessBudgetAfterTransaction => 'Budget after transaction';
  String get businessRecordTransaction => 'Record Transaction';
  String get businessNewCustomerDescription =>
      'Record one new customer. The project budget will not change.';
  String get businessValidMoney =>
      'Enter a valid amount using up to two decimal places.';
  String get businessInsufficientBudget =>
      'This transaction exceeds the available project budget.';

  String businessLevelShort(int level) => 'Level $level';

  String businessNextLevel(int levelNumber, int customers) =>
      'Next Level $levelNumber: $customers customers required.';

  // Plan feature copy (English-only UI).
  String get planTagline => 'Turn Goals Into Achievements';
  String get planAddGoal => 'Add New Goal';
  String get planCreateGoal => 'Add Goal';
  String get planNoGoals => 'No goals yet';
  String get planNoGoalsBody =>
      'Create a goal, add daily tasks, and track your progress.';
  String get planName => 'Goal Name';
  String get planNameRequired => 'Enter a goal name.';
  String get planDescription => 'Goal Description';
  String get planStartDate => 'Start Date';
  String get planEndDate => 'End Date';
  String get planCategory => 'Goal Category';
  String get planPriority => 'Priority';
  String get planCustomCategory => 'Custom Category';
  String get planLearning => 'Learning';
  String get planHealth => 'Health';
  String get planCareer => 'Career';
  String get planPersonal => 'Personal';
  String get planLow => 'Low';
  String get planMedium => 'Medium';
  String get planHigh => 'High';
  String get planSaveGoal => 'Save Goal';
  String get planGoalOptions => 'Goal options';
  String get planEditGoal => 'Edit Goal';
  String get planDeleteGoal => 'Delete Goal';
  String get planDeleteGoalConfirm => 'Delete this goal and all of its tasks?';
  String get planCompleted => 'Completed';
  String get planTasksToday => "Today's Tasks";
  String get planNoTasksToday => 'No tasks scheduled for today.';
  String get planGoalMasterPending =>
      'Goal completed. The Goal Master badge will be synchronized when storage is available.';
  String get planAddTask => 'Add Task';
  String get planTaskName => 'Task Name';
  String get planTaskNameRequired => 'Enter a task name.';
  String get planTaskDate => 'Task Date';
  String get planNoFutureTasks =>
      'This goal has no remaining schedulable days. Extend its end date to add tasks.';
  String get planRepeatDaily => 'Repeat every day until the goal end date';
  String get planCompletedTasks => 'Completed';
  String get planRemainingTasks => 'Remaining';

  String planCancelledTasks(int count) =>
      '$count cancelled · not counted as complete';
  String get planTimeLeft => 'Time Left';
  String get planGoalLevel => 'Goal Level';
  String get planAchievementBadge => 'Achievement Badge';
  String get planGoalMasterUnlocked =>
      'Goal Master badge added to your achievements.';
  String get planGoalAlreadyBadged =>
      'Your goal is complete. The Goal Master badge is already unlocked.';
  String get planTaskDeleteThisDay => 'Delete this day';
  String get planTaskDeleteSeries =>
      'Delete all unfinished tasks in this series';
  String get planTaskDeleteConfirm => 'Delete this task?';
  String get planTaskDeleteSeriesConfirm =>
      'Delete all unfinished tasks in this daily series? Completed days will remain.';
  String get planGoalDateOrder =>
      'The end date must be on or after the start date.';
  String get planTaskOutsideGoal => 'A task must fall within the goal dates.';
  String planDaysRemaining(int days) =>
      days == 1 ? '1 day left' : '$days days left';
  String planTaskCount(int completed, int total) => '$completed / $total tasks';
  String planGoalLevelShort(int level) => 'Lv $level';

  String tabComingSoon(int phase) {
    return 'This section will be enabled in phase $phase.';
  }

  String get profileQuickTitle => 'Profile';

  String get profileQuickSettings => 'Settings';

  String get dailyReportsTitle => 'Daily Reports';
  String get dailyReportsOpen => 'Daily Reports';
  String get reportTitle => 'Daily Report';
  String get reportDailyRank => 'Daily Rank';
  String get reportTotalXp => 'Total XP Earned';
  String get reportFocusPerformance => 'Focus Performance';
  String get reportFoundationProgress => 'Foundation Progress';
  String get reportProfessionProgress => 'Profession Progress';
  String get reportBusinessProgress => 'Business Progress';
  String get reportCompletedGoals => 'Completed Goals';
  String get reportCompletedGoalNames => 'Completed Goals';
  String get reportNoReports => 'No daily reports yet';
  String get reportNoReportsBody =>
      'Daily reports appear after you start earning XP.';
  String get reportMotivation =>
      'You are building a stronger version of yourself. Keep moving forward!';
  String reportBusinessValue(int customers, String sales) =>
      '+$customers ${customers == 1 ? businessCustomerSingular : businessCustomers} · +$sales';
  String reportXpRank(String xp, String range) => '$xp XP · $range';
  String get reportRankBlackIron => 'Black Iron';
  String get reportRankBronze => 'Bronze';
  String get reportRankSilver => 'Silver';
  String get reportRankGold => 'Gold';
  String get reportRankEpic => 'Epic';
  String get reportRankLegendary => 'Legendary';
  String get reportRangeBlackIron => '0–5';
  String get reportRangeBronze => '6–10';
  String get reportRangeSilver => '11–15';
  String get reportRangeGold => '16–20';
  String get reportRangeEpic => '21–25';
  String get reportRangeLegendary => '26+';

  String get profileTitle => 'Profile';
  String get profileCurrentLevel => 'Current Level';
  String get profileCurrentStreak => 'Current Streak';
  String get profileBestStreak => 'Best Streak';

  String profileDaysStreak(int days) => '$days Days Streak';

  String achievementsStreakSummary(int? nextMilestone) => nextMilestone == null
      ? 'Days Streak · All milestones reached'
      : 'Days Streak · Next $nextMilestone days';

  String achievementsBestStreak(int days) => 'Best Streak: $days days';
  String get profileAchievements => 'Achievements';
  String get profileInventory => 'Character Inventory';
  String get profileStatistics => 'Statistics';
  String get profileSettings => 'Settings';
  String get profileItems => 'items';
  String get profileStatisticsSubtitle => 'Long-term progress';
  String profileLatestReportSubtitle(String rank) => 'Latest report: $rank';
  String get profileNoReportsYet => 'No daily report yet';
  String get achievementsTitle => 'Achievements';
  String get achievementsUnlocked => 'Unlocked';
  String get achievementsLocked => 'Locked';
  String get achievementsNextMilestone => 'Next milestone';
  String get achievementsAllMilestonesReached => 'All milestones reached';
  String get inventoryTitle => 'Character Inventory';
  String get inventoryPieces => 'Pieces';
  String get inventoryTitles => 'Titles';
  String get inventoryBadges => 'Badges';
  String get inventoryBackgrounds => 'Backgrounds';
  String get inventoryEffects => 'Effects';
  String get inventoryComingSoon => 'Coming soon';
  String get inventorySelected => 'Selected';
  String inventoryUnlockAt(int level) => 'Unlocks at Level $level';
  String get inventoryLocked => 'Locked';
  String get inventoryArtworkPending => 'Unlocked · artwork pending';
  String get inventoryChoose => 'Select';
  String get statisticsTitle => 'Statistics';
  String get statisticsWeek => 'Week';
  String get statisticsMonth => 'Month';
  String get statisticsYear => 'Year';
  String get statisticsFocusHours => 'Focus Hours';
  String get statisticsLearningHours => 'Learning Hours';
  String get statisticsSkillXp => 'Skill XP';
  String get statisticsFitnessGrowth => 'Fitness Progress';
  String get statisticsBusinessGrowth => 'Business Growth';
  String get statisticsCompletedGoals => 'Completed Goals';
  String get statisticsNoPreviousData => '—';
  String get statisticsNoData => 'No statistics for this period yet.';
  String get statisticsFocusChart => 'Focus Time';
  String get statisticsHours => 'hours';
  String get statisticsMinutes => 'minutes';
  String get statisticsPeriodChange => 'vs previous period';
  String get profileEditInformation => 'Edit personal information';
  String get profileReports => 'Daily Reports';
  String get profileNoName => 'Your profile';
  String get achievementFirstStep => 'First Step';
  String get achievementFirstStepDescription =>
      'Complete your first task or skill session.';
  String get achievementFocusMaster => 'Focus Master';
  String get achievementFocusMasterDescription =>
      'Accumulate 100 minutes of skill sessions.';
  String get achievementSkillBuilder => 'Skill Builder';
  String get achievementSkillBuilderDescription =>
      'Reach Level 10 in any skill.';
  String get achievementEntrepreneur => 'Entrepreneur';
  String get achievementEntrepreneurDescription =>
      'Create your first business project.';
  String get achievementConsistency => 'Consistency';
  String get achievementConsistencyDescription => 'Build a 7-day streak.';
  String get achievementGoalMaster => 'Goal Master';
  String get achievementGoalMasterDescription => 'Complete your first goal.';
  String get skinClassicGold => 'Classic Gold';
  String get skinPlatinum => 'Platinum';
  String get skinEbony => 'Ebony';
  String get skinRoyal => 'Royal';

  String get piecePawn => 'Pawn';

  String get pieceKnight => 'Knight';

  String get pieceBishop => 'Bishop';

  String get pieceRook => 'Rook';

  String get pieceQueen => 'Queen';

  String get pieceKing => 'King';

  String get titleApprentice => 'Apprentice';

  String get titleRisingKnight => 'Rising Knight';

  String get titleStrategist => 'Strategist';

  String get titleFortress => 'Fortress';

  String get titleSovereign => 'Sovereign';

  String get titleGrandmaster => 'Grandmaster';

  String get zoneDeepFocus => 'Deep';

  String get zoneSustained => 'Sustained';

  String get zoneFragmented => 'Fragmented';

  String get zonePopcorn => 'Popcorn';

  String get zoneCritical => 'Critical';

  String get dailyBlackIron => 'Black Iron';

  String get dailyBronze => 'Bronze';

  String get dailySilver => 'Silver';

  String get dailyGold => 'Gold';

  String get dailyEpic => 'Epic';

  String get dailyLegendary => 'Legendary';

  String get dailyRankRequirementsTitle => 'Daily rank requirements';

  String get epicSalesRequirementLabel => 'Epic min sales (\$)';

  String get legendaryHeartRequirementLabel => 'Legendary min Heart skill XP';

  String get dailyRankRequirementsHint =>
      'Applies from today forward. Past days keep the requirements active on that day. Set 0 to disable a requirement.';

  String epicSalesHint(String requiredAmount) =>
      'Epic requires \$$requiredAmount in daily sales';

  String legendaryHeartHint(int requiredXp) =>
      'Legendary requires $requiredXp Heart skill XP';

  String get levelUpTitle => 'LEVEL UP';

  String levelUpAt(int level) {
    return 'Level $level';
  }

  String get levelUpTitleLabel => 'Title';

  String get levelUpNewPiece => 'NEW PIECE';

  String get levelUpUnlocked => 'Unlocked for you';

  String get unlockAppearancePlatinum => 'Platinum appearance';

  String get unlockTitleRisingKnight => 'Rising Knight title';

  String get unlockAppearanceEbony => 'Ebony appearance';

  String get unlockTitleStrategist => 'Strategist title';

  String get unlockAppearanceRoyal => 'Royal appearance';

  String get unlockTitleFortress => 'Fortress title';

  String get unlockTitleSovereign => 'Sovereign title';

  String get unlockTitleGrandmaster => 'Grandmaster title';

  String get homeTab => 'Home';

  String levelUpXpProgress(String total, String current, String target) {
    return 'XP $total · $current / $target to next level';
  }

  String levelUpXpMax(String total) {
    return 'XP $total · Maximum level reached';
  }

  String get appName => 'Ascension';

  String get foundation_title => 'Foundation';

  String get foundation_subtitle =>
      'Build your physical foundation across five fixed skills';

  String get profession_title => 'Profession';

  String get profession_choose => 'Choose your profession';

  String get profession_once =>
      'Your profession can be selected once. You can customize its characteristics and skills later.';

  String get profession_custom => 'Another profession';

  String get profession_custom_hint => 'Enter profession name';

  String get profession_characteristics => 'Characteristics';

  String get profession_add_characteristic => 'Add characteristic';

  String get profession_no_characteristics =>
      'Start by adding a characteristic to your profession.';

  String get profession_skills => 'Skills';

  String get profession_add_skill => 'Add skill';

  String get profession_empty_skills => 'No skills in this characteristic yet.';

  String get skill_page => 'Skill';

  String get skill_xp => 'Skill XP';

  String get skill_next => 'Progress to next level';

  String get skill_activities => 'Linked activities';

  String get skill_add_activity => 'Add activity';

  String get skill_activity_hint => 'Activity name';

  String get skill_start_session => 'Start timer';

  String get skill_history => 'Activity history';

  String get skill_no_history => 'No sessions recorded for this skill yet.';

  String get skill_subskills => 'Sub-skills';

  String get skill_add_subskill => 'Add sub-skill';

  String get skill_tree => 'Skill Tree';

  String skill_tree_locked(Object level) {
    return 'Unlocks when the root skill reaches level $level';
  }

  String skill_tree_root_progress(Object level) {
    return 'Root skill level: $level';
  }

  String get skill_tree_unlock => 'Unlocked';

  String get skill_tree_locked_short => 'Locked';

  String skill_tree_depth(Object depth) {
    return 'Depth $depth';
  }

  String get session_title => 'Skill Session';

  String get session_activity => 'Activity';

  String get session_elapsed => 'Elapsed time';

  String get session_skill_points => 'Skill XP earned';

  String get session_character_points => 'Character XP earned';

  String get session_character_preview => 'Character XP preview (×1)';

  String get session_next_point => 'Next point in';

  String get session_end => 'Finish session';

  String get session_result => 'Session result';

  String get session_what_done => 'What did you accomplish?';

  String get session_weight_note =>
      'Choose the highest achievement that applies to this session.';

  String get weight_time => 'Skill practice only · ×1';

  String get weight_lesson => 'Completed a lesson or task · ×2';

  String get weight_goal => 'Achieved a training goal · ×3';

  String get session_completed => 'Session completed';

  String get session_duration => 'Active duration';

  String get session_points => 'XP earned';

  String get session_remainder => 'Time carried to next point';

  String get session_weight_applied => 'Applied weight';

  String get session_weight_limit =>
      'The three weighted sessions for this skill have been used today; this session was counted as ×1.';

  String get session_recovery_title => 'You have an unfinished session';

  String get session_recovery_body =>
      'Count the elapsed time (up to 4 hours) or discard the session?';

  String get session_count_time => 'Count elapsed time';

  String get session_discard => 'Discard session';

  String get session_no_active => 'There is no active session.';

  String get session_error =>
      'Could not finish the session. Its data is preserved; try again.';

  String get add => 'Add';

  String get rename => 'Rename';

  String get delete => 'Delete';

  String get confirm_delete => 'Confirm deletion';

  String get delete_skill_confirm =>
      'This skill and its descendants will be deleted. Previous XP entries will remain. Continue?';

  String get delete_characteristic_confirm =>
      'This characteristic and all its skills will be deleted. Previous XP entries will remain. Continue?';

  String get enter_name => 'Enter a name';

  String get total_skills => 'Total skills';

  String get start => 'Start';

  String get preset_muscles => 'Muscles';

  String get preset_tendons => 'Tendons';

  String get preset_heart => 'Heart';

  String get preset_cardio => 'Cardio';

  String get preset_flexibility => 'Flexibility';

  String get preset_push_ups => 'Push-ups';

  String get preset_weightlifting => 'Weightlifting';

  String get preset_pull_ups => 'Pull-ups';

  String get preset_squats => 'Squats';

  String get preset_plank => 'Plank';

  String get preset_joint_mobility => 'Joint Mobility';

  String get preset_eccentric_training => 'Eccentric Training';

  String get preset_resistance_bands => 'Resistance Bands';

  String get preset_isometric_holds => 'Isometric Holds';

  String get preset_brisk_walking => 'Brisk Walking';

  String get preset_cycling => 'Cycling';

  String get preset_slow_jogging => 'Slow Jogging';

  String get preset_swimming => 'Swimming';

  String get preset_running => 'Running';

  String get preset_jump_rope => 'Jump Rope';

  String get preset_hiit => 'HIIT';

  String get preset_rowing => 'Rowing';

  String get preset_static_stretching => 'Static Stretching';

  String get preset_dynamic_stretching => 'Dynamic Stretching';

  String get preset_yoga => 'Yoga';

  String get preset_mobility_flow => 'Mobility Flow';

  String get preset_tour_guide => 'Tour Guide';

  String get preset_communication => 'Communication';

  String get preset_damascus_knowledge => 'Damascus Knowledge';

  String get preset_body_language => 'Body Language';

  String get preset_storytelling => 'Storytelling';

  String get preset_advanced_storytelling => 'Advanced Storytelling';

  String get preset_historical_storytelling => 'Historical Storytelling';

  String get preset_professional_tour_narration =>
      'Professional Tour Narration';

  String get preset_public_speaking => 'Public Speaking';

  String get preset_negotiation => 'Negotiation';

  String get preset_communication_skills => 'Communication Skills';

  String get preset_damascus_history => 'Damascus History';

  String get preset_advanced_damascus_history => 'Advanced Damascus History';

  String get preset_ottoman_damascus => 'Ottoman Damascus';

  String get preset_expert_local_historian => 'Expert Local Historian';

  String get preset_umayyad_mosque => 'Umayyad Mosque';

  String get preset_national_museum => 'National Museum';

  String get preset_historical_sites => 'Historical Sites';

  String get preset_traditional_culture => 'Traditional Culture';

  String get preset_programmer => 'Programmer';

  String get preset_core_programming => 'Core Programming';

  String get preset_problem_solving => 'Problem Solving';

  String get preset_advanced_problem_solving => 'Advanced Problem Solving';

  String get preset_algorithm_design => 'Algorithm Design';

  String get preset_competitive_problem_solving =>
      'Competitive Problem Solving';

  String get preset_data_structures => 'Data Structures';

  String get preset_clean_code => 'Clean Code';

  String get preset_debugging => 'Debugging';

  String get preset_version_control => 'Version Control';

  String get preset_software_engineering => 'Software Engineering';

  String get preset_system_design => 'System Design';

  String get preset_scalable_design => 'Scalable Design';

  String get preset_distributed_systems => 'Distributed Systems';

  String get preset_architecture_leadership => 'Architecture Leadership';

  String get preset_databases => 'Databases';

  String get preset_apis => 'APIs';

  String get preset_testing => 'Testing';

  String get preset_security_basics => 'Security Basics';

  String get preset_designer => 'Designer';

  String get preset_visual_design => 'Visual Design';

  String get preset_typography => 'Typography';

  String get preset_advanced_typography => 'Advanced Typography';

  String get preset_type_systems => 'Type Systems';

  String get preset_editorial_typography => 'Editorial Typography';

  String get preset_color_theory => 'Color Theory';

  String get preset_layout => 'Layout';

  String get preset_branding => 'Branding';

  String get preset_illustration => 'Illustration';

  String get preset_ux_design => 'UX Design';

  String get preset_user_research => 'User Research';

  String get preset_advanced_research => 'Advanced Research';

  String get preset_behavioral_analysis => 'Behavioral Analysis';

  String get preset_research_strategy => 'Research Strategy';

  String get preset_wireframing => 'Wireframing';

  String get preset_prototyping => 'Prototyping';

  String get preset_interaction_design => 'Interaction Design';

  String get preset_usability_testing => 'Usability Testing';

  String get preset_entrepreneur => 'Entrepreneur';

  String get preset_business_skills => 'Business Skills';

  String get preset_sales => 'Sales';

  String get preset_consultative_selling => 'Consultative Selling';

  String get preset_key_accounts => 'Key Accounts';

  String get preset_enterprise_deal_closing => 'Enterprise Deal Closing';

  String get preset_market_research => 'Market Research';

  String get preset_marketing => 'Marketing';

  String get preset_business_negotiation => 'Negotiation';

  String get preset_finance_basics => 'Finance Basics';

  String get preset_leadership => 'Leadership';

  String get preset_leadership_skill => 'Leadership';

  String get preset_team_leadership => 'Team Leadership';

  String get preset_strategic_leadership => 'Strategic Leadership';

  String get preset_organizational_leadership => 'Organizational Leadership';

  String get preset_team_building => 'Team Building';

  String get preset_decision_making => 'Decision Making';

  String get preset_time_management => 'Time Management';

  String get preset_networking => 'Networking';

  String get preset_doctor => 'Doctor';

  String get preset_clinical_skills => 'Clinical Skills';

  String get preset_diagnosis => 'Diagnosis';

  String get preset_differential_diagnosis => 'Differential Diagnosis';

  String get preset_complex_case_reasoning => 'Complex Case Reasoning';

  String get preset_clinical_decision_mastery => 'Clinical Decision Mastery';

  String get preset_history_taking => 'History Taking';

  String get preset_physical_examination => 'Physical Examination';

  String get preset_clinical_procedures => 'Clinical Procedures';

  String get preset_emergency_care => 'Emergency Care';

  String get preset_medical_knowledge => 'Medical Knowledge';

  String get preset_pharmacology => 'Pharmacology';

  String get preset_advanced_pharmacology => 'Advanced Pharmacology';

  String get preset_clinical_pharmacology => 'Clinical Pharmacology';

  String get preset_therapeutic_strategy => 'Therapeutic Strategy';

  String get preset_anatomy => 'Anatomy';

  String get preset_pathology => 'Pathology';

  String get preset_evidence_based_medicine => 'Evidence-Based Medicine';

  String get preset_medical_ethics => 'Medical Ethics';

  String get preset_engineer => 'Engineer';

  String get preset_technical_skills => 'Technical Skills';

  String get preset_design_and_modeling => 'Design and Modeling';

  String get preset_advanced_modeling => 'Advanced Modeling';

  String get preset_simulation => 'Simulation';

  String get preset_design_optimization => 'Design Optimization';

  String get preset_mathematics => 'Mathematics';

  String get preset_technical_drawing => 'Technical Drawing';

  String get preset_materials_mechanics => 'Materials and Mechanics';

  String get preset_measurement_analysis => 'Measurement and Analysis';

  String get preset_professional_practice => 'Professional Practice';

  String get preset_project_management => 'Project Management';

  String get preset_planning_scheduling => 'Planning and Scheduling';

  String get preset_risk_management => 'Risk Management';

  String get preset_program_management => 'Program Management';

  String get preset_standards_safety => 'Standards and Safety';

  String get preset_technical_writing => 'Technical Writing';

  String get preset_engineering_problem_solving => 'Problem Solving';

  String get preset_teamwork => 'Teamwork';

  String get session_pause => 'Pause';

  String get session_resume => 'Resume';

  String get session_back_confirmation =>
      'Do you want to finish this session before leaving?';

  // Focus sheets
  String get spendDeleteActivityTitle => 'Delete activity?';
  String spendDeleteActivityMessage(String name) =>
      'Remove "$name" from your Spend Focus list?';
  String get spendAddInvalidInput =>
      'Enter a name and a loss rate from 1% to 50%.';
  String get spendAddNewActivity => 'New activity';
  String get spendAddExampleLabel => 'Example';
  String get spendAddPerTenMin => 'per 10 min';
  String recoverCouldNotOpenUrl(String url) => 'Could not open $url';
  String recoverCouldNotOpenLink(Object error) => 'Could not open link: $error';
  String recoverTodayRewards(int count) =>
      'Today: $count ${count == 1 ? 'reward' : 'rewards'}';
  String get recoverDailyResetNotice =>
      'Daily reset: focus decreases by 20% every day at 6:00 AM.';
  String get focusCriticalTitle => 'Critical Focus';
  String focusCriticalRangeLabel(int upperBound) =>
      'Critical Focus · $upperBound–0';
  String get focusCriticalGuidance =>
      'Guidance only — this notice does not block activities or '
      'deduct points. Recover Focus can help restore your attention.';

  String get commonCancel => stageThreeText('cancel');
  String get commonSave => stageThreeText('save');
  String get commonDelete => stageThreeText('delete');
  String get commonConfirmDelete => stageThreeText('confirm_delete');
  String get skillDeleteConfirm => stageThreeText('delete_skill_confirm');
  String get commonRename => stageThreeText('rename');
  String get commonEnterName => stageThreeText('enter_name');
  String get professionAddSkill => stageThreeText('profession_add_skill');
  String get professionDeleteCharacteristicConfirm =>
      stageThreeText('delete_characteristic_confirm');
  String get professionAddCharacteristic =>
      stageThreeText('profession_add_characteristic');
  String get professionCharacteristics =>
      stageThreeText('profession_characteristics');
  String get professionChoose => stageThreeText('profession_choose');
  String get professionCustom => stageThreeText('profession_custom');
  String get professionCustomHint => stageThreeText('profession_custom_hint');
  String get professionEmptySkills => stageThreeText('profession_empty_skills');
  String get professionNoCharacteristics =>
      stageThreeText('profession_no_characteristics');
  String get professionTitle => stageThreeText('profession_title');
  String get sessionError => stageThreeText('session_error');
  String get sessionNoActive => stageThreeText('session_no_active');
  String get skillActivityHint => stageThreeText('skill_activity_hint');
  String get skillAddActivity => stageThreeText('skill_add_activity');
  String get skillAddSubskill => stageThreeText('skill_add_subskill');
  String get skillHistory => stageThreeText('skill_history');
  String get skillNoHistory => stageThreeText('skill_no_history');
  String get skillPageTitle => stageThreeText('skill_page');
  String get skillStartSession => stageThreeText('skill_start_session');
  String get skillSubskills => stageThreeText('skill_subskills');
  String get skillTreeTitle => stageThreeText('skill_tree');
  String get skillTreeDepth => stageThreeText('skill_tree_depth');
  String get skillTreeLocked => stageThreeText('skill_tree_locked');
  String get skillTreeUnlock => stageThreeText('skill_tree_unlock');
  String get commonAdd => stageThreeText('add');
  String get foundationTitle => stageThreeText('foundation_title');
  String get foundationSubskillName =>
      stageThreeText('foundation_subskill_name');
  String get sessionRecoveryTitle => stageThreeText('session_recovery_title');
  String get sessionRecoveryBody => stageThreeText('session_recovery_body');
  String get sessionDiscard => stageThreeText('session_discard');
  String get sessionCountTime => stageThreeText('session_count_time');
  String get sessionNextPoint => stageThreeText('session_next_point');
  String get sessionWhatDone => stageThreeText('session_what_done');
  String get sessionWeightNote => stageThreeText('session_weight_note');
  String get sessionWeightLimit => stageThreeText('session_weight_limit');
  String get skillXp => stageThreeText('skill_xp');
  String get sessionCharacterPoints =>
      stageThreeText('session_character_points');
  String get sessionCompleted => stageThreeText('session_completed');
  String get sessionDuration => stageThreeText('session_duration');
  String get sessionRemainder => stageThreeText('session_remainder');
  String get sessionWeightApplied => stageThreeText('session_weight_applied');
  String get sessionTitle => stageThreeText('session_title');
  String get sessionBackConfirmation =>
      stageThreeText('session_back_confirmation');
  String get sessionEnd => stageThreeText('session_end');
  String get sessionResume => stageThreeText('session_resume');
  String get sessionPause => stageThreeText('session_pause');

  String stageThreeText(String key) => _stageThreeCopy[key] ?? key;

  String skillOperationError(Object error) {
    if (error is ArgumentError) {
      return 'Enter a valid name and try again.';
    }
    if (error is StateError) {
      final message = error.message.toString().toLowerCase();
      if (message.contains('active skill session')) {
        return 'Finish or discard the active skill session before deleting this skill.';
      }
      if (message.contains('fixed foundation')) {
        return 'The five Foundation skills cannot be renamed or deleted.';
      }
      if (message.contains('locked')) {
        return 'Reach the required root skill level before adding this tree depth.';
      }
      if (message.contains('profession can only be selected once') ||
          message.contains('already selected')) {
        return 'A profession has already been selected. You can customize it instead.';
      }
    }
    return 'Could not complete this change. Please try again.';
  }

  String presetName(String? key, String fallback) =>
      key == null ? fallback : _presetNames[key] ?? fallback;

  String skillLevel(int level) => 'Level $level';
  String xpValue(int xp) => '$xp XP';
  String percentValue(double value) => '${(value * 100).round()}%';

  String minutesValue(int seconds) {
    final minutes = seconds ~/ 60;
    final remainder = seconds % 60;
    return remainder == 0 ? '${minutes}m' : '${minutes}m ${remainder}s';
  }

  String weightDescription(int weight) => switch (weight) {
    1 => stageThreeText('weight_time'),
    2 => stageThreeText('weight_lesson'),
    _ => stageThreeText('weight_goal'),
  };
}

const Map<String, String> _stageThreeCopy = {
  'foundation_title': 'Foundation',
  'foundation_subtitle':
      'Build your physical foundation across five fixed skills',
  'foundation_overall_level': 'Overall level',
  'foundation_parent_skill': 'Parent skill',
  'foundation_subskill_name': 'Sub-skill name',
  'profession_title': 'Profession',
  'profession_choose': 'Choose your profession',
  'profession_once': 'Your profession can be selected once. You can customize its characteristics and skills later.',
  'profession_custom': 'Another profession',
  'profession_custom_hint': 'Enter profession name',
  'profession_characteristics': 'Characteristics',
  'profession_add_characteristic': 'Add characteristic',
  'profession_no_characteristics':
      'Start by adding a characteristic to your profession.',
  'profession_skills': 'Skills',
  'profession_add_skill': 'Add skill',
  'profession_empty_skills': 'No skills in this characteristic yet.',
  'skill_page': 'Skill',
  'skill_xp': 'Skill XP',
  'skill_next': 'Progress to next level',
  'skill_activities': 'Linked activities',
  'skill_add_activity': 'Add activity',
  'skill_activity_hint': 'Activity name',
  'skill_start_session': 'Start timer',
  'skill_history': 'Activity history',
  'skill_no_history': 'No sessions recorded for this skill yet.',
  'skill_subskills': 'Sub-skills',
  'skill_add_subskill': 'Add sub-skill',
  'skill_tree': 'Skill Tree',
  'skill_tree_locked': 'Unlocks when the root skill reaches level {level}',
  'skill_tree_root_progress': 'Root skill level: {level}',
  'skill_tree_unlock': 'Unlocked',
  'skill_tree_locked_short': 'Locked',
  'skill_tree_depth': 'Depth {depth}',
  'session_title': 'Skill Session',
  'session_activity': 'Activity',
  'session_elapsed': 'Elapsed time',
  'session_skill_points': 'Skill XP earned',
  'session_character_points': 'Character XP earned',
  'session_character_preview': 'Character XP preview (×1)',
  'session_next_point': 'Next point in',
  'session_end': 'Finish session',
  'session_pause': 'Pause',
  'session_resume': 'Resume',
  'session_result': 'Session result',
  'session_what_done': 'What did you accomplish?',
  'session_weight_note':
      'Choose the highest achievement that applies to this session.',
  'weight_time': 'Skill practice only · ×1',
  'weight_lesson': 'Completed a lesson or task · ×2',
  'weight_goal': 'Achieved a training goal · ×3',
  'session_completed': 'Session completed',
  'session_duration': 'Active duration',
  'session_points': 'XP earned',
  'session_remainder': 'Time carried to next point',
  'session_weight_applied': 'Applied weight',
  'session_weight_limit': 'The three weighted sessions for this skill have been used today; this session was counted as ×1.',
  'session_recovery_title': 'You have an unfinished session',
  'session_recovery_body':
      'Count the elapsed time (up to 4 hours) or discard the session?',
  'session_count_time': 'Count elapsed time',
  'session_discard': 'Discard session',
  'session_no_active': 'There is no active session.',
  'session_back_confirmation':
      'Do you want to finish this session before leaving?',
  'session_error':
      'Could not finish the session. Its data is preserved; try again.',
  'add': 'Add',
  'rename': 'Rename',
  'delete': 'Delete',
  'confirm_delete': 'Confirm deletion',
  'delete_skill_confirm': 'This skill and its descendants will be deleted. Previous XP entries will remain. Continue?',
  'delete_characteristic_confirm': 'This characteristic and all its skills will be deleted. Previous XP entries will remain. Continue?',
  'enter_name': 'Enter a name',
  'cancel': 'Cancel',
  'save': 'Save',
  'total_skills': 'Total skills',
  'start': 'Start',
};

const Map<String, String> _presetNames = {
  'muscles': 'Muscles',
  'tendons': 'Tendons',
  'heart': 'Heart',
  'cardio': 'Cardio',
  'flexibility': 'Flexibility',
  'push_ups': 'Push-ups',
  'weightlifting': 'Weightlifting',
  'pull_ups': 'Pull-ups',
  'squats': 'Squats',
  'plank': 'Plank',
  'joint_mobility': 'Joint Mobility',
  'eccentric_training': 'Eccentric Training',
  'resistance_bands': 'Resistance Bands',
  'isometric_holds': 'Isometric Holds',
  'brisk_walking': 'Brisk Walking',
  'cycling': 'Cycling',
  'slow_jogging': 'Slow Jogging',
  'swimming': 'Swimming',
  'running': 'Running',
  'jump_rope': 'Jump Rope',
  'hiit': 'HIIT',
  'rowing': 'Rowing',
  'static_stretching': 'Static Stretching',
  'dynamic_stretching': 'Dynamic Stretching',
  'yoga': 'Yoga',
  'mobility_flow': 'Mobility Flow',
  'tour_guide': 'Tour Guide',
  'communication': 'Communication',
  'damascus_knowledge': 'Damascus Knowledge',
  'body_language': 'Body Language',
  'storytelling': 'Storytelling',
  'advanced_storytelling': 'Advanced Storytelling',
  'historical_storytelling': 'Historical Storytelling',
  'professional_tour_narration': 'Professional Tour Narration',
  'public_speaking': 'Public Speaking',
  'negotiation': 'Negotiation',
  'communication_skills': 'Communication Skills',
  'damascus_history': 'Damascus History',
  'advanced_damascus_history': 'Advanced Damascus History',
  'ottoman_damascus': 'Ottoman Damascus',
  'expert_local_historian': 'Expert Local Historian',
  'umayyad_mosque': 'Umayyad Mosque',
  'national_museum': 'National Museum',
  'historical_sites': 'Historical Sites',
  'traditional_culture': 'Traditional Culture',
  'programmer': 'Programmer',
  'core_programming': 'Core Programming',
  'problem_solving': 'Problem Solving',
  'advanced_problem_solving': 'Advanced Problem Solving',
  'algorithm_design': 'Algorithm Design',
  'competitive_problem_solving': 'Competitive Problem Solving',
  'data_structures': 'Data Structures',
  'clean_code': 'Clean Code',
  'debugging': 'Debugging',
  'version_control': 'Version Control',
  'software_engineering': 'Software Engineering',
  'system_design': 'System Design',
  'scalable_design': 'Scalable Design',
  'distributed_systems': 'Distributed Systems',
  'architecture_leadership': 'Architecture Leadership',
  'databases': 'Databases',
  'apis': 'APIs',
  'testing': 'Testing',
  'security_basics': 'Security Basics',
  'designer': 'Designer',
  'visual_design': 'Visual Design',
  'typography': 'Typography',
  'advanced_typography': 'Advanced Typography',
  'type_systems': 'Type Systems',
  'editorial_typography': 'Editorial Typography',
  'color_theory': 'Color Theory',
  'layout': 'Layout',
  'branding': 'Branding',
  'illustration': 'Illustration',
  'ux_design': 'UX Design',
  'user_research': 'User Research',
  'advanced_research': 'Advanced Research',
  'behavioral_analysis': 'Behavioral Analysis',
  'research_strategy': 'Research Strategy',
  'wireframing': 'Wireframing',
  'prototyping': 'Prototyping',
  'interaction_design': 'Interaction Design',
  'usability_testing': 'Usability Testing',
  'entrepreneur': 'Entrepreneur',
  'business_skills': 'Business Skills',
  'sales': 'Sales',
  'consultative_selling': 'Consultative Selling',
  'key_accounts': 'Key Accounts',
  'enterprise_deal_closing': 'Enterprise Deal Closing',
  'market_research': 'Market Research',
  'marketing': 'Marketing',
  'business_negotiation': 'Negotiation',
  'finance_basics': 'Finance Basics',
  'leadership': 'Leadership',
  'leadership_skill': 'Leadership',
  'team_leadership': 'Team Leadership',
  'strategic_leadership': 'Strategic Leadership',
  'organizational_leadership': 'Organizational Leadership',
  'team_building': 'Team Building',
  'decision_making': 'Decision Making',
  'time_management': 'Time Management',
  'networking': 'Networking',
  'doctor': 'Doctor',
  'clinical_skills': 'Clinical Skills',
  'diagnosis': 'Diagnosis',
  'differential_diagnosis': 'Differential Diagnosis',
  'complex_case_reasoning': 'Complex Case Reasoning',
  'clinical_decision_mastery': 'Clinical Decision Mastery',
  'history_taking': 'History Taking',
  'physical_examination': 'Physical Examination',
  'clinical_procedures': 'Clinical Procedures',
  'emergency_care': 'Emergency Care',
  'medical_knowledge': 'Medical Knowledge',
  'pharmacology': 'Pharmacology',
  'advanced_pharmacology': 'Advanced Pharmacology',
  'clinical_pharmacology': 'Clinical Pharmacology',
  'therapeutic_strategy': 'Therapeutic Strategy',
  'anatomy': 'Anatomy',
  'pathology': 'Pathology',
  'evidence_based_medicine': 'Evidence-Based Medicine',
  'medical_ethics': 'Medical Ethics',
  'engineer': 'Engineer',
  'technical_skills': 'Technical Skills',
  'design_and_modeling': 'Design and Modeling',
  'advanced_modeling': 'Advanced Modeling',
  'simulation': 'Simulation',
  'design_optimization': 'Design Optimization',
  'mathematics': 'Mathematics',
  'technical_drawing': 'Technical Drawing',
  'materials_mechanics': 'Materials and Mechanics',
  'measurement_analysis': 'Measurement and Analysis',
  'professional_practice': 'Professional Practice',
  'project_management': 'Project Management',
  'planning_scheduling': 'Planning and Scheduling',
  'risk_management': 'Risk Management',
  'program_management': 'Program Management',
  'standards_safety': 'Standards and Safety',
  'technical_writing': 'Technical Writing',
  'engineering_problem_solving': 'Problem Solving',
  'teamwork': 'Teamwork',
};

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get app_name => 'Ascension';

  @override
  String get splash_tagline => 'PLAY · PLAN · ACHIEVE';

  @override
  String get async_loading => 'Loading';

  @override
  String get async_errorTitle => 'Couldn\'t load your data';

  @override
  String get async_errorBody => 'Check your storage space and try again.';

  @override
  String get async_retry => 'Try again';

  @override
  String get async_emptyTitle => 'Nothing here yet';

  @override
  String get continueLabel => 'Continue';

  @override
  String get back => 'Back';

  @override
  String get skip => 'Skip';

  @override
  String get startJourney => 'Start your journey';

  @override
  String onboardingStep(int step) {
    return 'Step $step of 3';
  }

  @override
  String get onboardingWelcome => 'Welcome to Ascension';

  @override
  String get onboardingIdeaTitle => 'Your real life is the game';

  @override
  String get onboardingIdeaBody =>
      'You are the character you build. Choose what to improve, take action, earn experience, and repeat the cycle.';

  @override
  String get onboardingCharacterMessage =>
      'Your character reflects what you build in everyday life.';

  @override
  String get onboardingAboutYou => 'Your profile';

  @override
  String get onboardingProfileTitle => 'Tell us about yourself';

  @override
  String get onboardingProfileBody =>
      'Your name and age appear beneath your chess piece on Home.';

  @override
  String get fullName => 'Name';

  @override
  String get enterYourName => 'Enter your name';

  @override
  String get nameRequired => 'Name is required';

  @override
  String get birthDate => 'Date of birth';

  @override
  String get chooseBirthDate => 'Choose your date of birth';

  @override
  String get birthDateRequired => 'Choose your date of birth';

  @override
  String ageYears(int age) {
    return '$age years old';
  }

  @override
  String get replayKeepsData =>
      'Replaying the introduction does not change your saved information.';

  @override
  String get onboardingHowItWorks => 'How progress works';

  @override
  String get onboardingProgressTitle => 'Every session moves you forward';

  @override
  String get onboardingProgressBody =>
      'XP comes from time spent developing skills, not from Spend, Recover, or tasks.';

  @override
  String get minutes => 'minutes';

  @override
  String tenMinutesOnePoint(int minutes) {
    return '$minutes minutes of active work earns one point for the skill you are practicing.';
  }

  @override
  String oneThousandLevel(int xp) {
    return 'Every $xp XP increases your character level.';
  }

  @override
  String get levels => 'levels';

  @override
  String sixtyLevelsDescription(int levels) {
    return 'A $levels-level journey, from Pawn to King.';
  }

  @override
  String get onboardingEncouragement => 'Start small, then keep repeating.';

  @override
  String get saveFailed => 'Couldn\'t save your changes. Try again.';

  @override
  String get settings => 'Settings';

  @override
  String get eyeRestTime => 'Eye Rest Time';

  @override
  String get eyeRestDescription =>
      'Remind me to take a short break during supported work sessions.';

  @override
  String everyMinutes(int minutes) {
    return 'Every $minutes minutes';
  }

  @override
  String get spendActivities => 'Spend Activities';

  @override
  String get spendActivitiesDescription =>
      'Set how much attention each activity consumes per 10 minutes. Archiving hides it from Spend while keeping its history.';

  @override
  String get noSpendActivities => 'No active activities. Add a new activity.';

  @override
  String get addActivity => 'Add activity';

  @override
  String get editActivity => 'Edit activity';

  @override
  String get activityName => 'Activity name';

  @override
  String lossPerTenMinutes(int loss) {
    return '$loss% loss every 10 minutes';
  }

  @override
  String get lossPerTenMinutesLabel => 'Attention loss per 10 minutes (%)';

  @override
  String lossRangeHint(int min, int max) {
    return 'From $min to $max';
  }

  @override
  String lossRangeError(int min, int max) {
    return 'Enter a percentage from $min to $max';
  }

  @override
  String get personalInformation => 'Personal information';

  @override
  String get profileNotAvailable => 'Profile unavailable';

  @override
  String get replayOnboarding => 'Replay introduction';

  @override
  String get editPersonalInformation => 'Edit personal information';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get edit => 'Edit';

  @override
  String get archive => 'Archive';

  @override
  String get archiveActivity => 'Archive activity';

  @override
  String get archiveActivityConfirmation =>
      'This activity will disappear from Spend, while its previous records remain. Continue?';

  @override
  String get spendDeepReading => 'Deep Reading';

  @override
  String get spendLearning => 'Learning';

  @override
  String get spendSocialMedia => 'Social Media';

  @override
  String get spendEntertainment => 'Entertainment';

  @override
  String welcomeUser(String name) {
    return 'Welcome, $name';
  }

  @override
  String get phaseTwoComing =>
      'The onboarding phase is complete. Home and the level system will be built in Phase 2.';

  @override
  String get phaseOneComplete =>
      'Your profile and initial settings are saved on this device.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get activityPoints => 'Activity Points';

  @override
  String get activityPointsDescription =>
      'Set a separate bonus for each skill activity. This bonus is added to Character XP only and does not increase Skill XP.';

  @override
  String bonusXpShort(int xp) {
    return '+$xp XP';
  }

  @override
  String get foundationMuscles => 'Muscles';

  @override
  String get foundationTendons => 'Tendons';

  @override
  String get foundationHeart => 'Heart';

  @override
  String get foundationCardio => 'Cardio';

  @override
  String get foundationFlexibility => 'Flexibility';

  @override
  String get activityPushUps => 'Push-ups';

  @override
  String get activityWeightlifting => 'Weightlifting';

  @override
  String get activityPullUps => 'Pull-ups';

  @override
  String get activitySquats => 'Squats';

  @override
  String get activityPlank => 'Plank';

  @override
  String get activityJointMobility => 'Joint Mobility';

  @override
  String get activityEccentricTraining => 'Eccentric Training';

  @override
  String get activityResistanceBands => 'Resistance Bands';

  @override
  String get activityIsometricHolds => 'Isometric Holds';

  @override
  String get activityBriskWalking => 'Brisk Walking';

  @override
  String get activityCycling => 'Cycling';

  @override
  String get activitySlowJogging => 'Slow Jogging';

  @override
  String get activitySwimming => 'Swimming';

  @override
  String get activityRunning => 'Running';

  @override
  String get activityJumpRope => 'Jump Rope';

  @override
  String get activityHiit => 'HIIT';

  @override
  String get activityRowing => 'Rowing';

  @override
  String get activityStaticStretching => 'Static Stretching';

  @override
  String get activityDynamicStretching => 'Dynamic Stretching';

  @override
  String get activityYoga => 'Yoga';

  @override
  String get activityMobilityFlow => 'Mobility Flow';

  @override
  String get homeCharacterStatus => 'Character Status';

  @override
  String get homeProfileTooltip => 'Profile';

  @override
  String homeStreakSemantics(int days) {
    return 'Current streak: $days days';
  }

  @override
  String homeAgeLine(int age) {
    return '$age years old';
  }

  @override
  String homeCharacterLine(int level, String piece, String title) {
    return 'Level $level · $piece · $title';
  }

  @override
  String homeXpProgress(String total, String current, String target) {
    return 'XP $total · $current / $target to next level';
  }

  @override
  String homeXpMax(String total) {
    return 'XP $total · Maximum level reached';
  }

  @override
  String get homeFocus => 'Focus';

  @override
  String homeFocusValue(String zone, int value) {
    return '$zone Focus · $value%';
  }

  @override
  String get homeSpendFocus => 'Spend Focus';

  @override
  String get homeRecoverFocus => 'Recover Focus';

  @override
  String get homeFocusComingSoon =>
      'Spend and Recover activities will be available in phase 4.';

  @override
  String get homeLifeDevelopment => 'Life Development';

  @override
  String get homeDailyPerformance => 'Daily Performance';

  @override
  String homeDailyXp(int xp, String tier) {
    return '$xp XP · $tier';
  }

  @override
  String homeRemainingToTier(int count, String tier) {
    return '$count XP remaining to reach $tier';
  }

  @override
  String get homeTopRankReached => 'Today\'s highest rank reached';

  @override
  String homeLevelShort(int level) {
    return 'Lv $level';
  }

  @override
  String get homeFoundation => 'Foundation';

  @override
  String get homeProfession => 'Profession';

  @override
  String get homeBusiness => 'Business';

  @override
  String get homePlan => 'Plan';

  @override
  String get homeFoundationDescription => 'Build your physical foundation';

  @override
  String get homeProfessionDescription => 'Build your professional identity';

  @override
  String get homeBusinessDescription => 'Grow your projects';

  @override
  String get homePlanDescription => 'Track your goals';

  @override
  String get tabFoundation => 'Foundation';

  @override
  String get tabProfession => 'Profession';

  @override
  String get tabBusiness => 'Business';

  @override
  String get tabPlan => 'Plan';

  @override
  String tabComingSoon(int phase) {
    return 'This section will be enabled in phase $phase.';
  }

  @override
  String get profileQuickTitle => 'Profile';

  @override
  String get profileQuickSettings => 'Settings';

  @override
  String get piecePawn => 'Pawn';

  @override
  String get pieceKnight => 'Knight';

  @override
  String get pieceBishop => 'Bishop';

  @override
  String get pieceRook => 'Rook';

  @override
  String get pieceQueen => 'Queen';

  @override
  String get pieceKing => 'King';

  @override
  String get titleApprentice => 'Apprentice';

  @override
  String get titleRisingKnight => 'Rising Knight';

  @override
  String get titleStrategist => 'Strategist';

  @override
  String get titleFortress => 'Fortress';

  @override
  String get titleSovereign => 'Sovereign';

  @override
  String get titleGrandmaster => 'Grandmaster';

  @override
  String get zoneDeepFocus => 'Deep';

  @override
  String get zoneSustained => 'Sustained';

  @override
  String get zoneFragmented => 'Fragmented';

  @override
  String get zonePopcorn => 'Popcorn';

  @override
  String get zoneCritical => 'Critical';

  @override
  String get dailyLow => 'Low';

  @override
  String get dailyMiddle => 'Middle';

  @override
  String get dailyHigh => 'High';

  @override
  String get dailyExtraordinary => 'Extraordinary';

  @override
  String get levelUpTitle => 'LEVEL UP';

  @override
  String levelUpAt(int level) {
    return 'Level $level';
  }

  @override
  String get levelUpTitleLabel => 'Title';

  @override
  String get levelUpNewPiece => 'NEW PIECE';

  @override
  String get levelUpUnlocked => 'Unlocked for you';

  @override
  String get unlockAppearancePlatinum => 'Platinum appearance';

  @override
  String get unlockTitleRisingKnight => 'Rising Knight title';

  @override
  String get unlockAppearanceEbony => 'Ebony appearance';

  @override
  String get unlockTitleStrategist => 'Strategist title';

  @override
  String get unlockAppearanceRoyal => 'Royal appearance';

  @override
  String get unlockTitleFortress => 'Fortress title';

  @override
  String get unlockTitleSovereign => 'Sovereign title';

  @override
  String get unlockTitleGrandmaster => 'Grandmaster title';

  @override
  String get homeTab => 'Home';

  @override
  String levelUpXpProgress(String total, String current, String target) {
    return 'XP $total · $current / $target to next level';
  }

  @override
  String levelUpXpMax(String total) {
    return 'XP $total · Maximum level reached';
  }

  @override
  String get appName => 'Ascension';

  @override
  String get foundation_title => 'Foundation';

  @override
  String get foundation_subtitle =>
      'Build your physical foundation across five fixed skills';

  @override
  String get profession_title => 'Profession';

  @override
  String get profession_choose => 'Choose your profession';

  @override
  String get profession_once =>
      'Your profession can be selected once. You can customize its characteristics and skills later.';

  @override
  String get profession_custom => 'Another profession';

  @override
  String get profession_custom_hint => 'Enter profession name';

  @override
  String get profession_characteristics => 'Characteristics';

  @override
  String get profession_add_characteristic => 'Add characteristic';

  @override
  String get profession_no_characteristics =>
      'Start by adding a characteristic to your profession.';

  @override
  String get profession_skills => 'Skills';

  @override
  String get profession_add_skill => 'Add skill';

  @override
  String get profession_empty_skills => 'No skills in this characteristic yet.';

  @override
  String get skill_page => 'Skill';

  @override
  String get skill_xp => 'Skill XP';

  @override
  String get skill_next => 'Progress to next level';

  @override
  String get skill_activities => 'Linked activities';

  @override
  String get skill_add_activity => 'Add activity';

  @override
  String get skill_activity_hint => 'Activity name';

  @override
  String get skill_start_session => 'Start timer';

  @override
  String get skill_history => 'Activity history';

  @override
  String get skill_no_history => 'No sessions recorded for this skill yet.';

  @override
  String get skill_subskills => 'Sub-skills';

  @override
  String get skill_add_subskill => 'Add sub-skill';

  @override
  String get skill_tree => 'Skill Tree';

  @override
  String skill_tree_locked(Object level) {
    return 'Unlocks when the root skill reaches level $level';
  }

  @override
  String skill_tree_root_progress(Object level) {
    return 'Root skill level: $level';
  }

  @override
  String get skill_tree_unlock => 'Unlocked';

  @override
  String get skill_tree_locked_short => 'Locked';

  @override
  String skill_tree_depth(Object depth) {
    return 'Depth $depth';
  }

  @override
  String get session_title => 'Skill Session';

  @override
  String get session_activity => 'Activity';

  @override
  String get session_elapsed => 'Elapsed time';

  @override
  String get session_skill_points => 'Skill XP earned';

  @override
  String get session_character_points => 'Character XP earned';

  @override
  String get session_character_preview => 'Character XP preview (×1)';

  @override
  String get session_next_point => 'Next point in';

  @override
  String get session_end => 'Finish session';

  @override
  String get session_result => 'Session result';

  @override
  String get session_what_done => 'What did you accomplish?';

  @override
  String get session_weight_note =>
      'Choose the highest achievement that applies to this session.';

  @override
  String get weight_time => 'Skill practice only · ×1';

  @override
  String get weight_lesson => 'Completed a lesson or task · ×2';

  @override
  String get weight_goal => 'Achieved a training goal · ×3';

  @override
  String get session_completed => 'Session completed';

  @override
  String get session_duration => 'Active duration';

  @override
  String get session_points => 'XP earned';

  @override
  String get session_remainder => 'Time carried to next point';

  @override
  String get session_weight_applied => 'Applied weight';

  @override
  String get session_weight_limit =>
      'The three weighted sessions for this skill have been used today; this session was counted as ×1.';

  @override
  String get session_recovery_title => 'You have an unfinished session';

  @override
  String get session_recovery_body =>
      'Count the elapsed time (up to 4 hours) or discard the session?';

  @override
  String get session_count_time => 'Count elapsed time';

  @override
  String get session_discard => 'Discard session';

  @override
  String get session_no_active => 'There is no active session.';

  @override
  String get session_error =>
      'Could not finish the session. Its data is preserved; try again.';

  @override
  String get add => 'Add';

  @override
  String get rename => 'Rename';

  @override
  String get delete => 'Delete';

  @override
  String get confirm_delete => 'Confirm deletion';

  @override
  String get delete_skill_confirm =>
      'This skill and its descendants will be deleted. Previous XP entries will remain. Continue?';

  @override
  String get delete_characteristic_confirm =>
      'This characteristic and all its skills will be deleted. Previous XP entries will remain. Continue?';

  @override
  String get enter_name => 'Enter a name';

  @override
  String get total_skills => 'Total skills';

  @override
  String get start => 'Start';

  @override
  String get preset_muscles => 'Muscles';

  @override
  String get preset_tendons => 'Tendons';

  @override
  String get preset_heart => 'Heart';

  @override
  String get preset_cardio => 'Cardio';

  @override
  String get preset_flexibility => 'Flexibility';

  @override
  String get preset_push_ups => 'Push-ups';

  @override
  String get preset_weightlifting => 'Weightlifting';

  @override
  String get preset_pull_ups => 'Pull-ups';

  @override
  String get preset_squats => 'Squats';

  @override
  String get preset_plank => 'Plank';

  @override
  String get preset_joint_mobility => 'Joint Mobility';

  @override
  String get preset_eccentric_training => 'Eccentric Training';

  @override
  String get preset_resistance_bands => 'Resistance Bands';

  @override
  String get preset_isometric_holds => 'Isometric Holds';

  @override
  String get preset_brisk_walking => 'Brisk Walking';

  @override
  String get preset_cycling => 'Cycling';

  @override
  String get preset_slow_jogging => 'Slow Jogging';

  @override
  String get preset_swimming => 'Swimming';

  @override
  String get preset_running => 'Running';

  @override
  String get preset_jump_rope => 'Jump Rope';

  @override
  String get preset_hiit => 'HIIT';

  @override
  String get preset_rowing => 'Rowing';

  @override
  String get preset_static_stretching => 'Static Stretching';

  @override
  String get preset_dynamic_stretching => 'Dynamic Stretching';

  @override
  String get preset_yoga => 'Yoga';

  @override
  String get preset_mobility_flow => 'Mobility Flow';

  @override
  String get preset_tour_guide => 'Tour Guide';

  @override
  String get preset_communication => 'Communication';

  @override
  String get preset_damascus_knowledge => 'Damascus Knowledge';

  @override
  String get preset_body_language => 'Body Language';

  @override
  String get preset_storytelling => 'Storytelling';

  @override
  String get preset_advanced_storytelling => 'Advanced Storytelling';

  @override
  String get preset_historical_storytelling => 'Historical Storytelling';

  @override
  String get preset_professional_tour_narration =>
      'Professional Tour Narration';

  @override
  String get preset_public_speaking => 'Public Speaking';

  @override
  String get preset_negotiation => 'Negotiation';

  @override
  String get preset_communication_skills => 'Communication Skills';

  @override
  String get preset_damascus_history => 'Damascus History';

  @override
  String get preset_advanced_damascus_history => 'Advanced Damascus History';

  @override
  String get preset_ottoman_damascus => 'Ottoman Damascus';

  @override
  String get preset_expert_local_historian => 'Expert Local Historian';

  @override
  String get preset_umayyad_mosque => 'Umayyad Mosque';

  @override
  String get preset_national_museum => 'National Museum';

  @override
  String get preset_historical_sites => 'Historical Sites';

  @override
  String get preset_traditional_culture => 'Traditional Culture';

  @override
  String get preset_programmer => 'Programmer';

  @override
  String get preset_core_programming => 'Core Programming';

  @override
  String get preset_problem_solving => 'Problem Solving';

  @override
  String get preset_advanced_problem_solving => 'Advanced Problem Solving';

  @override
  String get preset_algorithm_design => 'Algorithm Design';

  @override
  String get preset_competitive_problem_solving =>
      'Competitive Problem Solving';

  @override
  String get preset_data_structures => 'Data Structures';

  @override
  String get preset_clean_code => 'Clean Code';

  @override
  String get preset_debugging => 'Debugging';

  @override
  String get preset_version_control => 'Version Control';

  @override
  String get preset_software_engineering => 'Software Engineering';

  @override
  String get preset_system_design => 'System Design';

  @override
  String get preset_scalable_design => 'Scalable Design';

  @override
  String get preset_distributed_systems => 'Distributed Systems';

  @override
  String get preset_architecture_leadership => 'Architecture Leadership';

  @override
  String get preset_databases => 'Databases';

  @override
  String get preset_apis => 'APIs';

  @override
  String get preset_testing => 'Testing';

  @override
  String get preset_security_basics => 'Security Basics';

  @override
  String get preset_designer => 'Designer';

  @override
  String get preset_visual_design => 'Visual Design';

  @override
  String get preset_typography => 'Typography';

  @override
  String get preset_advanced_typography => 'Advanced Typography';

  @override
  String get preset_type_systems => 'Type Systems';

  @override
  String get preset_editorial_typography => 'Editorial Typography';

  @override
  String get preset_color_theory => 'Color Theory';

  @override
  String get preset_layout => 'Layout';

  @override
  String get preset_branding => 'Branding';

  @override
  String get preset_illustration => 'Illustration';

  @override
  String get preset_ux_design => 'UX Design';

  @override
  String get preset_user_research => 'User Research';

  @override
  String get preset_advanced_research => 'Advanced Research';

  @override
  String get preset_behavioral_analysis => 'Behavioral Analysis';

  @override
  String get preset_research_strategy => 'Research Strategy';

  @override
  String get preset_wireframing => 'Wireframing';

  @override
  String get preset_prototyping => 'Prototyping';

  @override
  String get preset_interaction_design => 'Interaction Design';

  @override
  String get preset_usability_testing => 'Usability Testing';

  @override
  String get preset_entrepreneur => 'Entrepreneur';

  @override
  String get preset_business_skills => 'Business Skills';

  @override
  String get preset_sales => 'Sales';

  @override
  String get preset_consultative_selling => 'Consultative Selling';

  @override
  String get preset_key_accounts => 'Key Accounts';

  @override
  String get preset_enterprise_deal_closing => 'Enterprise Deal Closing';

  @override
  String get preset_market_research => 'Market Research';

  @override
  String get preset_marketing => 'Marketing';

  @override
  String get preset_business_negotiation => 'Negotiation';

  @override
  String get preset_finance_basics => 'Finance Basics';

  @override
  String get preset_leadership => 'Leadership';

  @override
  String get preset_leadership_skill => 'Leadership';

  @override
  String get preset_team_leadership => 'Team Leadership';

  @override
  String get preset_strategic_leadership => 'Strategic Leadership';

  @override
  String get preset_organizational_leadership => 'Organizational Leadership';

  @override
  String get preset_team_building => 'Team Building';

  @override
  String get preset_decision_making => 'Decision Making';

  @override
  String get preset_time_management => 'Time Management';

  @override
  String get preset_networking => 'Networking';

  @override
  String get preset_doctor => 'Doctor';

  @override
  String get preset_clinical_skills => 'Clinical Skills';

  @override
  String get preset_diagnosis => 'Diagnosis';

  @override
  String get preset_differential_diagnosis => 'Differential Diagnosis';

  @override
  String get preset_complex_case_reasoning => 'Complex Case Reasoning';

  @override
  String get preset_clinical_decision_mastery => 'Clinical Decision Mastery';

  @override
  String get preset_history_taking => 'History Taking';

  @override
  String get preset_physical_examination => 'Physical Examination';

  @override
  String get preset_clinical_procedures => 'Clinical Procedures';

  @override
  String get preset_emergency_care => 'Emergency Care';

  @override
  String get preset_medical_knowledge => 'Medical Knowledge';

  @override
  String get preset_pharmacology => 'Pharmacology';

  @override
  String get preset_advanced_pharmacology => 'Advanced Pharmacology';

  @override
  String get preset_clinical_pharmacology => 'Clinical Pharmacology';

  @override
  String get preset_therapeutic_strategy => 'Therapeutic Strategy';

  @override
  String get preset_anatomy => 'Anatomy';

  @override
  String get preset_pathology => 'Pathology';

  @override
  String get preset_evidence_based_medicine => 'Evidence-Based Medicine';

  @override
  String get preset_medical_ethics => 'Medical Ethics';

  @override
  String get preset_engineer => 'Engineer';

  @override
  String get preset_technical_skills => 'Technical Skills';

  @override
  String get preset_design_and_modeling => 'Design and Modeling';

  @override
  String get preset_advanced_modeling => 'Advanced Modeling';

  @override
  String get preset_simulation => 'Simulation';

  @override
  String get preset_design_optimization => 'Design Optimization';

  @override
  String get preset_mathematics => 'Mathematics';

  @override
  String get preset_technical_drawing => 'Technical Drawing';

  @override
  String get preset_materials_mechanics => 'Materials and Mechanics';

  @override
  String get preset_measurement_analysis => 'Measurement and Analysis';

  @override
  String get preset_professional_practice => 'Professional Practice';

  @override
  String get preset_project_management => 'Project Management';

  @override
  String get preset_planning_scheduling => 'Planning and Scheduling';

  @override
  String get preset_risk_management => 'Risk Management';

  @override
  String get preset_program_management => 'Program Management';

  @override
  String get preset_standards_safety => 'Standards and Safety';

  @override
  String get preset_technical_writing => 'Technical Writing';

  @override
  String get preset_engineering_problem_solving => 'Problem Solving';

  @override
  String get preset_teamwork => 'Teamwork';

  @override
  String get session_pause => 'Pause';

  @override
  String get session_resume => 'Resume';

  @override
  String get session_back_confirmation =>
      'Do you want to finish this session before leaving?';
}

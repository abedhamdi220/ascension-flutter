// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get app_name => 'Ascension';

  @override
  String get splash_tagline => 'PLAY · PLAN · ACHIEVE';

  @override
  String get async_loading => 'جارٍ التحميل';

  @override
  String get async_errorTitle => 'تعذّر تحميل البيانات';

  @override
  String get async_errorBody => 'تحقق من مساحة التخزين ثم أعد المحاولة.';

  @override
  String get async_retry => 'إعادة المحاولة';

  @override
  String get async_emptyTitle => 'لا توجد بيانات بعد';

  @override
  String get continueLabel => 'التالي';

  @override
  String get back => 'رجوع';

  @override
  String get skip => 'تخطّي';

  @override
  String get startJourney => 'ابدأ الرحلة';

  @override
  String onboardingStep(int step) {
    return 'الخطوة $step من 3';
  }

  @override
  String get onboardingWelcome => 'مرحبًا بك في Ascension';

  @override
  String get onboardingIdeaTitle => 'حياتك الحقيقية هي اللعبة';

  @override
  String get onboardingIdeaBody =>
      'شخصيتك هي أنت، وكل فعل مقصود يساعدك على التطور. اختر ما تريد تحسينه، نفّذ، واكسب الخبرة ثم كرر الدورة.';

  @override
  String get onboardingCharacterMessage =>
      'شخصيتك هي انعكاس لما تبنيه في حياتك اليومية.';

  @override
  String get onboardingAboutYou => 'ملفك الشخصي';

  @override
  String get onboardingProfileTitle => 'عرّفنا بنفسك';

  @override
  String get onboardingProfileBody =>
      'يظهر اسمك وعمرك أسفل قطعة الشطرنج في الرئيسية.';

  @override
  String get fullName => 'الاسم';

  @override
  String get enterYourName => 'اكتب اسمك';

  @override
  String get nameRequired => 'الاسم مطلوب';

  @override
  String get birthDate => 'تاريخ الميلاد';

  @override
  String get chooseBirthDate => 'اختر تاريخ الميلاد';

  @override
  String get birthDateRequired => 'يرجى اختيار تاريخ الميلاد';

  @override
  String ageYears(int age) {
    return '$age سنة';
  }

  @override
  String get replayKeepsData =>
      'إعادة الجولة التعريفية لا تغيّر بياناتك المحفوظة.';

  @override
  String get onboardingHowItWorks => 'كيف يعمل التقدم';

  @override
  String get onboardingProgressTitle => 'كل جلسة تضيف خطوة';

  @override
  String get onboardingProgressBody =>
      'النقاط تأتي من الوقت الذي تقضيه في تطوير مهاراتك، وليس من Spend أو Recover أو المهام.';

  @override
  String get minutes => 'دقائق';

  @override
  String tenMinutesOnePoint(int minutes) {
    return 'عمل فعلي لمدة $minutes دقيقة يمنح نقطة للمهارة التي تعمل عليها.';
  }

  @override
  String oneThousandLevel(int xp) {
    return 'كل $xp XP ترفع مستوى شخصيتك مرة واحدة.';
  }

  @override
  String get levels => 'مستوى';

  @override
  String sixtyLevelsDescription(int levels) {
    return 'رحلة من $levels مستوى، من البيدق حتى الملك.';
  }

  @override
  String get onboardingEncouragement => 'ابدأ بخطوة صغيرة، وحافظ على التكرار.';

  @override
  String get saveFailed => 'تعذّر حفظ التغييرات. حاول مرة أخرى.';

  @override
  String get settings => 'الإعدادات';

  @override
  String get eyeRestTime => 'راحة العين';

  @override
  String get eyeRestDescription =>
      'ذكّرني بأخذ استراحة قصيرة أثناء جلسات العمل المدعومة.';

  @override
  String everyMinutes(int minutes) {
    return 'كل $minutes دقيقة';
  }

  @override
  String get spendActivities => 'أنشطة Spend';

  @override
  String get spendActivitiesDescription =>
      'أدر نسبة خسارة الانتباه لكل 10 دقائق. الأرشفة تخفي النشاط من قائمة Spend ولا تحذف سجله.';

  @override
  String get noSpendActivities => 'لا توجد أنشطة نشطة. أضف نشاطًا جديدًا.';

  @override
  String get addActivity => 'إضافة نشاط';

  @override
  String get editActivity => 'تعديل النشاط';

  @override
  String get activityName => 'اسم النشاط';

  @override
  String lossPerTenMinutes(int loss) {
    return 'خسارة $loss% لكل 10 دقائق';
  }

  @override
  String get lossPerTenMinutesLabel => 'نسبة خسارة الانتباه لكل 10 دقائق (%)';

  @override
  String lossRangeHint(int min, int max) {
    return 'من $min إلى $max';
  }

  @override
  String lossRangeError(int min, int max) {
    return 'أدخل نسبة بين $min و$max';
  }

  @override
  String get personalInformation => 'المعلومات الشخصية';

  @override
  String get profileNotAvailable => 'بيانات الملف الشخصي غير متاحة';

  @override
  String get replayOnboarding => 'إعادة الجولة التعريفية';

  @override
  String get editPersonalInformation => 'تعديل المعلومات الشخصية';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get edit => 'تعديل';

  @override
  String get archive => 'أرشفة';

  @override
  String get archiveActivity => 'أرشفة النشاط';

  @override
  String get archiveActivityConfirmation =>
      'سيختفي النشاط من قائمة Spend، وسيبقى محفوظًا في سجلاته السابقة. هل تريد المتابعة؟';

  @override
  String get spendDeepReading => 'القراءة العميقة';

  @override
  String get spendLearning => 'التعلّم';

  @override
  String get spendSocialMedia => 'وسائل التواصل الاجتماعي';

  @override
  String get spendEntertainment => 'الترفيه';

  @override
  String welcomeUser(String name) {
    return 'مرحبًا، $name';
  }

  @override
  String get phaseTwoComing =>
      'اكتملت مرحلة البداية. ستُبنى الرئيسية ونظام المستويات في المرحلة الثانية.';

  @override
  String get phaseOneComplete =>
      'تم حفظ ملفك الشخصي وإعدادات البداية على هذا الجهاز.';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get activityPoints => 'نقاط الأنشطة';

  @override
  String get activityPointsDescription =>
      'حدّد مكافأة مستقلة لكل نشاط مرتبط بمهارة. تُضاف المكافأة إلى Character XP فقط ولا تزيد Skill XP.';

  @override
  String bonusXpShort(int xp) {
    return '+$xp XP';
  }

  @override
  String get foundationMuscles => 'العضلات';

  @override
  String get foundationTendons => 'الأوتار';

  @override
  String get foundationHeart => 'القلب';

  @override
  String get foundationCardio => 'اللياقة القلبية';

  @override
  String get foundationFlexibility => 'المرونة';

  @override
  String get activityPushUps => 'تمارين الضغط';

  @override
  String get activityWeightlifting => 'رفع الأثقال';

  @override
  String get activityPullUps => 'تمارين العقلة';

  @override
  String get activitySquats => 'القرفصاء';

  @override
  String get activityPlank => 'البلانك';

  @override
  String get activityJointMobility => 'حركة المفاصل';

  @override
  String get activityEccentricTraining => 'التدريب اللامركزي';

  @override
  String get activityResistanceBands => 'أربطة المقاومة';

  @override
  String get activityIsometricHolds => 'تمارين الثبات العضلي';

  @override
  String get activityBriskWalking => 'المشي السريع';

  @override
  String get activityCycling => 'ركوب الدراجة';

  @override
  String get activitySlowJogging => 'الهرولة البطيئة';

  @override
  String get activitySwimming => 'السباحة';

  @override
  String get activityRunning => 'الجري';

  @override
  String get activityJumpRope => 'نط الحبل';

  @override
  String get activityHiit => 'التدريب المتقطع عالي الكثافة';

  @override
  String get activityRowing => 'التجديف';

  @override
  String get activityStaticStretching => 'الإطالة الثابتة';

  @override
  String get activityDynamicStretching => 'الإطالة الديناميكية';

  @override
  String get activityYoga => 'اليوغا';

  @override
  String get activityMobilityFlow => 'تدفق تمارين الحركة';

  @override
  String get homeCharacterStatus => 'Character Status';

  @override
  String get homeProfileTooltip => 'الملف الشخصي';

  @override
  String homeStreakSemantics(int days) {
    return 'السلسلة الحالية: $days يومًا';
  }

  @override
  String homeAgeLine(int age) {
    return '$age سنة';
  }

  @override
  String homeCharacterLine(int level, String piece, String title) {
    return 'Level $level · $piece · $title';
  }

  @override
  String homeXpProgress(String total, String current, String target) {
    return 'XP $total · $current / $target للمستوى التالي';
  }

  @override
  String homeXpMax(String total) {
    return 'XP $total · وصلت إلى أعلى مستوى';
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
  String get homeFocusComingSoon => 'ستتوفر أنشطة Spend وRecover في المرحلة 4.';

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
    return 'باقي $count XP لبلوغ $tier';
  }

  @override
  String get homeTopRankReached => 'وصلت إلى أعلى تصنيف اليوم';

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
  String get homeFoundationDescription => 'بناء الأساس البدني';

  @override
  String get homeProfessionDescription => 'بناء الهوية المهنية';

  @override
  String get homeBusinessDescription => 'تطوير المشاريع';

  @override
  String get homePlanDescription => 'متابعة الأهداف';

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
    return 'سيُفعّل هذا القسم في المرحلة $phase.';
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
  String get levelUpUnlocked => 'فُتح لك';

  @override
  String get unlockAppearancePlatinum => 'مظهر Platinum';

  @override
  String get unlockTitleRisingKnight => 'لقب Rising Knight';

  @override
  String get unlockAppearanceEbony => 'مظهر Ebony';

  @override
  String get unlockTitleStrategist => 'لقب Strategist';

  @override
  String get unlockAppearanceRoyal => 'مظهر Royal';

  @override
  String get unlockTitleFortress => 'لقب Fortress';

  @override
  String get unlockTitleSovereign => 'لقب Sovereign';

  @override
  String get unlockTitleGrandmaster => 'لقب Grandmaster';

  @override
  String get homeTab => 'الرئيسية';

  @override
  String levelUpXpProgress(String total, String current, String target) {
    return 'XP $total · $current / $target للمستوى التالي';
  }

  @override
  String levelUpXpMax(String total) {
    return 'XP $total · وصلت إلى أعلى مستوى';
  }

  @override
  String get appName => 'Ascension';

  @override
  String get foundation_title => 'Foundation';

  @override
  String get foundation_subtitle => 'طوّر أساسك البدني عبر خمس مهارات ثابتة';

  @override
  String get profession_title => 'Profession';

  @override
  String get profession_choose => 'اختر مهنتك';

  @override
  String get profession_once =>
      'يمكن اختيار المهنة مرة واحدة، ويمكنك تخصيص سماتها ومهاراتها لاحقًا.';

  @override
  String get profession_custom => 'مهنة أخرى';

  @override
  String get profession_custom_hint => 'اكتب اسم المهنة';

  @override
  String get profession_characteristics => 'السمات';

  @override
  String get profession_add_characteristic => 'إضافة سمة';

  @override
  String get profession_no_characteristics => 'ابدأ بإضافة سمة لمهنتك.';

  @override
  String get profession_skills => 'المهارات';

  @override
  String get profession_add_skill => 'إضافة مهارة';

  @override
  String get profession_empty_skills => 'لا توجد مهارات في هذه السمة بعد.';

  @override
  String get skill_page => 'المهارة';

  @override
  String get skill_xp => 'Skill XP';

  @override
  String get skill_next => 'نحو المستوى التالي';

  @override
  String get skill_activities => 'الأنشطة المرتبطة';

  @override
  String get skill_add_activity => 'إضافة نشاط';

  @override
  String get skill_activity_hint => 'اسم النشاط';

  @override
  String get skill_start_session => 'ابدأ المؤقت';

  @override
  String get skill_history => 'سجل الأنشطة';

  @override
  String get skill_no_history => 'لا توجد جلسات مسجلة لهذه المهارة بعد.';

  @override
  String get skill_subskills => 'المهارات الفرعية';

  @override
  String get skill_add_subskill => 'إضافة مهارة فرعية';

  @override
  String get skill_tree => 'Skill Tree';

  @override
  String skill_tree_locked(Object level) {
    return 'تُفتح عند وصول المهارة الأساسية إلى المستوى $level';
  }

  @override
  String skill_tree_root_progress(Object level) {
    return 'مستوى المهارة الأساسية: $level';
  }

  @override
  String get skill_tree_unlock => 'مفتوحة';

  @override
  String get skill_tree_locked_short => 'مغلقة';

  @override
  String skill_tree_depth(Object depth) {
    return 'العمق $depth';
  }

  @override
  String get session_title => 'Skill Session';

  @override
  String get session_activity => 'النشاط';

  @override
  String get session_elapsed => 'الوقت المنقضي';

  @override
  String get session_skill_points => 'Skill XP المكتسبة';

  @override
  String get session_character_points => 'Character XP المكتسبة';

  @override
  String get session_character_preview => 'Character XP المتوقع (×1)';

  @override
  String get session_next_point => 'النقطة التالية خلال';

  @override
  String get session_end => 'إنهاء الجلسة';

  @override
  String get session_result => 'نتيجة الجلسة';

  @override
  String get session_what_done => 'ماذا أنجزت؟';

  @override
  String get session_weight_note => 'اختر أعلى إنجاز ينطبق على هذه الجلسة.';

  @override
  String get weight_time => 'عمل على المهارة فقط · ×1';

  @override
  String get weight_lesson => 'إكمال درس أو مهمة · ×2';

  @override
  String get weight_goal => 'تحقيق هدف تدريبي · ×3';

  @override
  String get session_completed => 'اكتملت الجلسة';

  @override
  String get session_duration => 'المدة الفعلية';

  @override
  String get session_points => 'النقاط المكتسبة';

  @override
  String get session_remainder => 'المتبقي للكتلة التالية';

  @override
  String get session_weight_applied => 'الوزن المطبّق';

  @override
  String get session_weight_limit =>
      'اكتملت الجلسات الموزونة الثلاث لهذه المهارة اليوم؛ احتُسبت هذه الجلسة ×1.';

  @override
  String get session_recovery_title => 'لديك جلسة سابقة غير منتهية';

  @override
  String get session_recovery_body =>
      'هل تريد احتساب الوقت المنقضي (بحد أقصى 4 ساعات) أم تجاهل الجلسة؟';

  @override
  String get session_count_time => 'احتساب الوقت';

  @override
  String get session_discard => 'تجاهل الجلسة';

  @override
  String get session_no_active => 'لا توجد جلسة نشطة.';

  @override
  String get session_error =>
      'تعذّر إكمال الجلسة. لم تُحذف بياناتها؛ حاول مرة أخرى.';

  @override
  String get add => 'إضافة';

  @override
  String get rename => 'إعادة تسمية';

  @override
  String get delete => 'حذف';

  @override
  String get confirm_delete => 'تأكيد الحذف';

  @override
  String get delete_skill_confirm =>
      'سيتم حذف هذه المهارة ومهاراتها المتفرعة. سجلات XP السابقة لن تُحذف. هل تريد المتابعة؟';

  @override
  String get delete_characteristic_confirm =>
      'سيتم حذف السمة وكل مهاراتها. سجلات XP السابقة لن تُحذف. هل تريد المتابعة؟';

  @override
  String get enter_name => 'أدخل الاسم';

  @override
  String get total_skills => 'إجمالي المهارات';

  @override
  String get start => 'ابدأ';

  @override
  String get preset_muscles => 'العضلات';

  @override
  String get preset_tendons => 'الأوتار';

  @override
  String get preset_heart => 'القلب';

  @override
  String get preset_cardio => 'اللياقة القلبية';

  @override
  String get preset_flexibility => 'المرونة';

  @override
  String get preset_push_ups => 'تمارين الضغط';

  @override
  String get preset_weightlifting => 'رفع الأثقال';

  @override
  String get preset_pull_ups => 'تمارين العقلة';

  @override
  String get preset_squats => 'القرفصاء';

  @override
  String get preset_plank => 'البلانك';

  @override
  String get preset_joint_mobility => 'حركة المفاصل';

  @override
  String get preset_eccentric_training => 'التدريب اللامركزي';

  @override
  String get preset_resistance_bands => 'أربطة المقاومة';

  @override
  String get preset_isometric_holds => 'تمارين الثبات العضلي';

  @override
  String get preset_brisk_walking => 'المشي السريع';

  @override
  String get preset_cycling => 'ركوب الدراجة';

  @override
  String get preset_slow_jogging => 'الهرولة البطيئة';

  @override
  String get preset_swimming => 'السباحة';

  @override
  String get preset_running => 'الجري';

  @override
  String get preset_jump_rope => 'نط الحبل';

  @override
  String get preset_hiit => 'التدريب المتقطع عالي الكثافة';

  @override
  String get preset_rowing => 'التجديف';

  @override
  String get preset_static_stretching => 'الإطالة الثابتة';

  @override
  String get preset_dynamic_stretching => 'الإطالة الديناميكية';

  @override
  String get preset_yoga => 'اليوغا';

  @override
  String get preset_mobility_flow => 'تدفق تمارين الحركة';

  @override
  String get preset_tour_guide => 'دليل سياحي';

  @override
  String get preset_communication => 'التواصل';

  @override
  String get preset_damascus_knowledge => 'معرفة دمشق';

  @override
  String get preset_body_language => 'لغة الجسد';

  @override
  String get preset_storytelling => 'سرد القصص';

  @override
  String get preset_advanced_storytelling => 'سرد القصص المتقدم';

  @override
  String get preset_historical_storytelling => 'سرد القصص التاريخي';

  @override
  String get preset_professional_tour_narration => 'السرد السياحي الاحترافي';

  @override
  String get preset_public_speaking => 'التحدث أمام الجمهور';

  @override
  String get preset_negotiation => 'التفاوض';

  @override
  String get preset_communication_skills => 'مهارات التواصل';

  @override
  String get preset_damascus_history => 'تاريخ دمشق';

  @override
  String get preset_advanced_damascus_history => 'تاريخ دمشق المتقدم';

  @override
  String get preset_ottoman_damascus => 'دمشق العثمانية';

  @override
  String get preset_expert_local_historian => 'خبير التاريخ المحلي';

  @override
  String get preset_umayyad_mosque => 'الجامع الأموي';

  @override
  String get preset_national_museum => 'المتحف الوطني';

  @override
  String get preset_historical_sites => 'المواقع التاريخية';

  @override
  String get preset_traditional_culture => 'الثقافة التقليدية';

  @override
  String get preset_programmer => 'مبرمج';

  @override
  String get preset_core_programming => 'البرمجة الأساسية';

  @override
  String get preset_problem_solving => 'حل المشكلات';

  @override
  String get preset_advanced_problem_solving => 'حل المشكلات المتقدم';

  @override
  String get preset_algorithm_design => 'تصميم الخوارزميات';

  @override
  String get preset_competitive_problem_solving => 'حل المشكلات التنافسي';

  @override
  String get preset_data_structures => 'هياكل البيانات';

  @override
  String get preset_clean_code => 'الكود النظيف';

  @override
  String get preset_debugging => 'تصحيح الأخطاء';

  @override
  String get preset_version_control => 'إدارة الإصدارات';

  @override
  String get preset_software_engineering => 'هندسة البرمجيات';

  @override
  String get preset_system_design => 'تصميم الأنظمة';

  @override
  String get preset_scalable_design => 'التصميم القابل للتوسع';

  @override
  String get preset_distributed_systems => 'الأنظمة الموزعة';

  @override
  String get preset_architecture_leadership => 'قيادة المعمارية';

  @override
  String get preset_databases => 'قواعد البيانات';

  @override
  String get preset_apis => 'واجهات API';

  @override
  String get preset_testing => 'الاختبار';

  @override
  String get preset_security_basics => 'أساسيات الأمن';

  @override
  String get preset_designer => 'مصمم';

  @override
  String get preset_visual_design => 'التصميم البصري';

  @override
  String get preset_typography => 'الطباعة';

  @override
  String get preset_advanced_typography => 'الطباعة المتقدمة';

  @override
  String get preset_type_systems => 'أنظمة الخطوط';

  @override
  String get preset_editorial_typography => 'الطباعة التحريرية';

  @override
  String get preset_color_theory => 'نظرية الألوان';

  @override
  String get preset_layout => 'التخطيط';

  @override
  String get preset_branding => 'بناء العلامة التجارية';

  @override
  String get preset_illustration => 'الرسم التوضيحي';

  @override
  String get preset_ux_design => 'تصميم تجربة المستخدم';

  @override
  String get preset_user_research => 'بحث المستخدم';

  @override
  String get preset_advanced_research => 'البحث المتقدم';

  @override
  String get preset_behavioral_analysis => 'تحليل السلوك';

  @override
  String get preset_research_strategy => 'استراتيجية البحث';

  @override
  String get preset_wireframing => 'المخططات الهيكلية';

  @override
  String get preset_prototyping => 'النماذج الأولية';

  @override
  String get preset_interaction_design => 'تصميم التفاعل';

  @override
  String get preset_usability_testing => 'اختبار قابلية الاستخدام';

  @override
  String get preset_entrepreneur => 'رائد أعمال';

  @override
  String get preset_business_skills => 'مهارات الأعمال';

  @override
  String get preset_sales => 'المبيعات';

  @override
  String get preset_consultative_selling => 'البيع الاستشاري';

  @override
  String get preset_key_accounts => 'الحسابات الرئيسية';

  @override
  String get preset_enterprise_deal_closing => 'إتمام صفقات الشركات';

  @override
  String get preset_market_research => 'أبحاث السوق';

  @override
  String get preset_marketing => 'التسويق';

  @override
  String get preset_business_negotiation => 'التفاوض';

  @override
  String get preset_finance_basics => 'أساسيات المالية';

  @override
  String get preset_leadership => 'القيادة';

  @override
  String get preset_leadership_skill => 'القيادة';

  @override
  String get preset_team_leadership => 'قيادة الفريق';

  @override
  String get preset_strategic_leadership => 'القيادة الاستراتيجية';

  @override
  String get preset_organizational_leadership => 'القيادة التنظيمية';

  @override
  String get preset_team_building => 'بناء الفريق';

  @override
  String get preset_decision_making => 'اتخاذ القرار';

  @override
  String get preset_time_management => 'إدارة الوقت';

  @override
  String get preset_networking => 'بناء العلاقات';

  @override
  String get preset_doctor => 'طبيب';

  @override
  String get preset_clinical_skills => 'المهارات السريرية';

  @override
  String get preset_diagnosis => 'التشخيص';

  @override
  String get preset_differential_diagnosis => 'التشخيص التفريقي';

  @override
  String get preset_complex_case_reasoning => 'تحليل الحالات المعقدة';

  @override
  String get preset_clinical_decision_mastery => 'إتقان القرار السريري';

  @override
  String get preset_history_taking => 'أخذ التاريخ المرضي';

  @override
  String get preset_physical_examination => 'الفحص السريري';

  @override
  String get preset_clinical_procedures => 'الإجراءات السريرية';

  @override
  String get preset_emergency_care => 'رعاية الطوارئ';

  @override
  String get preset_medical_knowledge => 'المعرفة الطبية';

  @override
  String get preset_pharmacology => 'علم الأدوية';

  @override
  String get preset_advanced_pharmacology => 'علم الأدوية المتقدم';

  @override
  String get preset_clinical_pharmacology => 'علم الأدوية السريري';

  @override
  String get preset_therapeutic_strategy => 'الاستراتيجية العلاجية';

  @override
  String get preset_anatomy => 'علم التشريح';

  @override
  String get preset_pathology => 'علم الأمراض';

  @override
  String get preset_evidence_based_medicine => 'الطب المبني على الدليل';

  @override
  String get preset_medical_ethics => 'أخلاقيات الطب';

  @override
  String get preset_engineer => 'مهندس';

  @override
  String get preset_technical_skills => 'المهارات التقنية';

  @override
  String get preset_design_and_modeling => 'التصميم والنمذجة';

  @override
  String get preset_advanced_modeling => 'النمذجة المتقدمة';

  @override
  String get preset_simulation => 'المحاكاة';

  @override
  String get preset_design_optimization => 'تحسين التصميم';

  @override
  String get preset_mathematics => 'الرياضيات';

  @override
  String get preset_technical_drawing => 'الرسم التقني';

  @override
  String get preset_materials_mechanics => 'المواد والميكانيكا';

  @override
  String get preset_measurement_analysis => 'القياس والتحليل';

  @override
  String get preset_professional_practice => 'الممارسة المهنية';

  @override
  String get preset_project_management => 'إدارة المشاريع';

  @override
  String get preset_planning_scheduling => 'التخطيط والجدولة';

  @override
  String get preset_risk_management => 'إدارة المخاطر';

  @override
  String get preset_program_management => 'إدارة البرامج';

  @override
  String get preset_standards_safety => 'المعايير والسلامة';

  @override
  String get preset_technical_writing => 'الكتابة التقنية';

  @override
  String get preset_engineering_problem_solving => 'حل المشكلات';

  @override
  String get preset_teamwork => 'العمل الجماعي';

  @override
  String get session_pause => 'إيقاف مؤقت';

  @override
  String get session_resume => 'استئناف';

  @override
  String get session_back_confirmation => 'هل تريد إنهاء الجلسة قبل المغادرة؟';
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @app_name.
  ///
  /// In ar, this message translates to:
  /// **'Ascension'**
  String get app_name;

  /// No description provided for @splash_tagline.
  ///
  /// In ar, this message translates to:
  /// **'PLAY · PLAN · ACHIEVE'**
  String get splash_tagline;

  /// No description provided for @async_loading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل'**
  String get async_loading;

  /// No description provided for @async_errorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل البيانات'**
  String get async_errorTitle;

  /// No description provided for @async_errorBody.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من مساحة التخزين ثم أعد المحاولة.'**
  String get async_errorBody;

  /// No description provided for @async_retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get async_retry;

  /// No description provided for @async_emptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بيانات بعد'**
  String get async_emptyTitle;

  /// No description provided for @continueLabel.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get continueLabel;

  /// No description provided for @back.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get back;

  /// No description provided for @skip.
  ///
  /// In ar, this message translates to:
  /// **'تخطّي'**
  String get skip;

  /// No description provided for @startJourney.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ الرحلة'**
  String get startJourney;

  /// No description provided for @onboardingStep.
  ///
  /// In ar, this message translates to:
  /// **'الخطوة {step} من 3'**
  String onboardingStep(int step);

  /// No description provided for @onboardingWelcome.
  ///
  /// In ar, this message translates to:
  /// **'مرحبًا بك في Ascension'**
  String get onboardingWelcome;

  /// No description provided for @onboardingIdeaTitle.
  ///
  /// In ar, this message translates to:
  /// **'حياتك الحقيقية هي اللعبة'**
  String get onboardingIdeaTitle;

  /// No description provided for @onboardingIdeaBody.
  ///
  /// In ar, this message translates to:
  /// **'شخصيتك هي أنت، وكل فعل مقصود يساعدك على التطور. اختر ما تريد تحسينه، نفّذ، واكسب الخبرة ثم كرر الدورة.'**
  String get onboardingIdeaBody;

  /// No description provided for @onboardingCharacterMessage.
  ///
  /// In ar, this message translates to:
  /// **'شخصيتك هي انعكاس لما تبنيه في حياتك اليومية.'**
  String get onboardingCharacterMessage;

  /// No description provided for @onboardingAboutYou.
  ///
  /// In ar, this message translates to:
  /// **'ملفك الشخصي'**
  String get onboardingAboutYou;

  /// No description provided for @onboardingProfileTitle.
  ///
  /// In ar, this message translates to:
  /// **'عرّفنا بنفسك'**
  String get onboardingProfileTitle;

  /// No description provided for @onboardingProfileBody.
  ///
  /// In ar, this message translates to:
  /// **'يظهر اسمك وعمرك أسفل قطعة الشطرنج في الرئيسية.'**
  String get onboardingProfileBody;

  /// No description provided for @fullName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get fullName;

  /// No description provided for @enterYourName.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمك'**
  String get enterYourName;

  /// No description provided for @nameRequired.
  ///
  /// In ar, this message translates to:
  /// **'الاسم مطلوب'**
  String get nameRequired;

  /// No description provided for @birthDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الميلاد'**
  String get birthDate;

  /// No description provided for @chooseBirthDate.
  ///
  /// In ar, this message translates to:
  /// **'اختر تاريخ الميلاد'**
  String get chooseBirthDate;

  /// No description provided for @birthDateRequired.
  ///
  /// In ar, this message translates to:
  /// **'يرجى اختيار تاريخ الميلاد'**
  String get birthDateRequired;

  /// No description provided for @ageYears.
  ///
  /// In ar, this message translates to:
  /// **'{age} سنة'**
  String ageYears(int age);

  /// No description provided for @replayKeepsData.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الجولة التعريفية لا تغيّر بياناتك المحفوظة.'**
  String get replayKeepsData;

  /// No description provided for @onboardingHowItWorks.
  ///
  /// In ar, this message translates to:
  /// **'كيف يعمل التقدم'**
  String get onboardingHowItWorks;

  /// No description provided for @onboardingProgressTitle.
  ///
  /// In ar, this message translates to:
  /// **'كل جلسة تضيف خطوة'**
  String get onboardingProgressTitle;

  /// No description provided for @onboardingProgressBody.
  ///
  /// In ar, this message translates to:
  /// **'النقاط تأتي من الوقت الذي تقضيه في تطوير مهاراتك، وليس من Spend أو Recover أو المهام.'**
  String get onboardingProgressBody;

  /// No description provided for @minutes.
  ///
  /// In ar, this message translates to:
  /// **'دقائق'**
  String get minutes;

  /// No description provided for @tenMinutesOnePoint.
  ///
  /// In ar, this message translates to:
  /// **'عمل فعلي لمدة {minutes} دقيقة يمنح نقطة للمهارة التي تعمل عليها.'**
  String tenMinutesOnePoint(int minutes);

  /// No description provided for @oneThousandLevel.
  ///
  /// In ar, this message translates to:
  /// **'كل {xp} XP ترفع مستوى شخصيتك مرة واحدة.'**
  String oneThousandLevel(int xp);

  /// No description provided for @levels.
  ///
  /// In ar, this message translates to:
  /// **'مستوى'**
  String get levels;

  /// No description provided for @sixtyLevelsDescription.
  ///
  /// In ar, this message translates to:
  /// **'رحلة من {levels} مستوى، من البيدق حتى الملك.'**
  String sixtyLevelsDescription(int levels);

  /// No description provided for @onboardingEncouragement.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بخطوة صغيرة، وحافظ على التكرار.'**
  String get onboardingEncouragement;

  /// No description provided for @saveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر حفظ التغييرات. حاول مرة أخرى.'**
  String get saveFailed;

  /// No description provided for @settings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settings;

  /// No description provided for @eyeRestTime.
  ///
  /// In ar, this message translates to:
  /// **'راحة العين'**
  String get eyeRestTime;

  /// No description provided for @eyeRestDescription.
  ///
  /// In ar, this message translates to:
  /// **'ذكّرني بأخذ استراحة قصيرة أثناء جلسات العمل المدعومة.'**
  String get eyeRestDescription;

  /// No description provided for @everyMinutes.
  ///
  /// In ar, this message translates to:
  /// **'كل {minutes} دقيقة'**
  String everyMinutes(int minutes);

  /// No description provided for @spendActivities.
  ///
  /// In ar, this message translates to:
  /// **'أنشطة Spend'**
  String get spendActivities;

  /// No description provided for @spendActivitiesDescription.
  ///
  /// In ar, this message translates to:
  /// **'أدر نسبة خسارة الانتباه لكل 10 دقائق. الأرشفة تخفي النشاط من قائمة Spend ولا تحذف سجله.'**
  String get spendActivitiesDescription;

  /// No description provided for @noSpendActivities.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أنشطة نشطة. أضف نشاطًا جديدًا.'**
  String get noSpendActivities;

  /// No description provided for @addActivity.
  ///
  /// In ar, this message translates to:
  /// **'إضافة نشاط'**
  String get addActivity;

  /// No description provided for @editActivity.
  ///
  /// In ar, this message translates to:
  /// **'تعديل النشاط'**
  String get editActivity;

  /// No description provided for @activityName.
  ///
  /// In ar, this message translates to:
  /// **'اسم النشاط'**
  String get activityName;

  /// No description provided for @lossPerTenMinutes.
  ///
  /// In ar, this message translates to:
  /// **'خسارة {loss}% لكل 10 دقائق'**
  String lossPerTenMinutes(int loss);

  /// No description provided for @lossPerTenMinutesLabel.
  ///
  /// In ar, this message translates to:
  /// **'نسبة خسارة الانتباه لكل 10 دقائق (%)'**
  String get lossPerTenMinutesLabel;

  /// No description provided for @lossRangeHint.
  ///
  /// In ar, this message translates to:
  /// **'من {min} إلى {max}'**
  String lossRangeHint(int min, int max);

  /// No description provided for @lossRangeError.
  ///
  /// In ar, this message translates to:
  /// **'أدخل نسبة بين {min} و{max}'**
  String lossRangeError(int min, int max);

  /// No description provided for @personalInformation.
  ///
  /// In ar, this message translates to:
  /// **'المعلومات الشخصية'**
  String get personalInformation;

  /// No description provided for @profileNotAvailable.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الملف الشخصي غير متاحة'**
  String get profileNotAvailable;

  /// No description provided for @replayOnboarding.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الجولة التعريفية'**
  String get replayOnboarding;

  /// No description provided for @editPersonalInformation.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المعلومات الشخصية'**
  String get editPersonalInformation;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @archive.
  ///
  /// In ar, this message translates to:
  /// **'أرشفة'**
  String get archive;

  /// No description provided for @archiveActivity.
  ///
  /// In ar, this message translates to:
  /// **'أرشفة النشاط'**
  String get archiveActivity;

  /// No description provided for @archiveActivityConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'سيختفي النشاط من قائمة Spend، وسيبقى محفوظًا في سجلاته السابقة. هل تريد المتابعة؟'**
  String get archiveActivityConfirmation;

  /// No description provided for @spendDeepReading.
  ///
  /// In ar, this message translates to:
  /// **'القراءة العميقة'**
  String get spendDeepReading;

  /// No description provided for @spendLearning.
  ///
  /// In ar, this message translates to:
  /// **'التعلّم'**
  String get spendLearning;

  /// No description provided for @spendSocialMedia.
  ///
  /// In ar, this message translates to:
  /// **'وسائل التواصل الاجتماعي'**
  String get spendSocialMedia;

  /// No description provided for @spendEntertainment.
  ///
  /// In ar, this message translates to:
  /// **'الترفيه'**
  String get spendEntertainment;

  /// No description provided for @welcomeUser.
  ///
  /// In ar, this message translates to:
  /// **'مرحبًا، {name}'**
  String welcomeUser(String name);

  /// No description provided for @phaseTwoComing.
  ///
  /// In ar, this message translates to:
  /// **'اكتملت مرحلة البداية. ستُبنى الرئيسية ونظام المستويات في المرحلة الثانية.'**
  String get phaseTwoComing;

  /// No description provided for @phaseOneComplete.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ ملفك الشخصي وإعدادات البداية على هذا الجهاز.'**
  String get phaseOneComplete;

  /// No description provided for @openSettings.
  ///
  /// In ar, this message translates to:
  /// **'فتح الإعدادات'**
  String get openSettings;

  /// No description provided for @activityPoints.
  ///
  /// In ar, this message translates to:
  /// **'نقاط الأنشطة'**
  String get activityPoints;

  /// No description provided for @activityPointsDescription.
  ///
  /// In ar, this message translates to:
  /// **'حدّد مكافأة مستقلة لكل نشاط مرتبط بمهارة. تُضاف المكافأة إلى Character XP فقط ولا تزيد Skill XP.'**
  String get activityPointsDescription;

  /// No description provided for @bonusXpShort.
  ///
  /// In ar, this message translates to:
  /// **'+{xp} XP'**
  String bonusXpShort(int xp);

  /// No description provided for @foundationMuscles.
  ///
  /// In ar, this message translates to:
  /// **'العضلات'**
  String get foundationMuscles;

  /// No description provided for @foundationTendons.
  ///
  /// In ar, this message translates to:
  /// **'الأوتار'**
  String get foundationTendons;

  /// No description provided for @foundationHeart.
  ///
  /// In ar, this message translates to:
  /// **'القلب'**
  String get foundationHeart;

  /// No description provided for @foundationCardio.
  ///
  /// In ar, this message translates to:
  /// **'اللياقة القلبية'**
  String get foundationCardio;

  /// No description provided for @foundationFlexibility.
  ///
  /// In ar, this message translates to:
  /// **'المرونة'**
  String get foundationFlexibility;

  /// No description provided for @activityPushUps.
  ///
  /// In ar, this message translates to:
  /// **'تمارين الضغط'**
  String get activityPushUps;

  /// No description provided for @activityWeightlifting.
  ///
  /// In ar, this message translates to:
  /// **'رفع الأثقال'**
  String get activityWeightlifting;

  /// No description provided for @activityPullUps.
  ///
  /// In ar, this message translates to:
  /// **'تمارين العقلة'**
  String get activityPullUps;

  /// No description provided for @activitySquats.
  ///
  /// In ar, this message translates to:
  /// **'القرفصاء'**
  String get activitySquats;

  /// No description provided for @activityPlank.
  ///
  /// In ar, this message translates to:
  /// **'البلانك'**
  String get activityPlank;

  /// No description provided for @activityJointMobility.
  ///
  /// In ar, this message translates to:
  /// **'حركة المفاصل'**
  String get activityJointMobility;

  /// No description provided for @activityEccentricTraining.
  ///
  /// In ar, this message translates to:
  /// **'التدريب اللامركزي'**
  String get activityEccentricTraining;

  /// No description provided for @activityResistanceBands.
  ///
  /// In ar, this message translates to:
  /// **'أربطة المقاومة'**
  String get activityResistanceBands;

  /// No description provided for @activityIsometricHolds.
  ///
  /// In ar, this message translates to:
  /// **'تمارين الثبات العضلي'**
  String get activityIsometricHolds;

  /// No description provided for @activityBriskWalking.
  ///
  /// In ar, this message translates to:
  /// **'المشي السريع'**
  String get activityBriskWalking;

  /// No description provided for @activityCycling.
  ///
  /// In ar, this message translates to:
  /// **'ركوب الدراجة'**
  String get activityCycling;

  /// No description provided for @activitySlowJogging.
  ///
  /// In ar, this message translates to:
  /// **'الهرولة البطيئة'**
  String get activitySlowJogging;

  /// No description provided for @activitySwimming.
  ///
  /// In ar, this message translates to:
  /// **'السباحة'**
  String get activitySwimming;

  /// No description provided for @activityRunning.
  ///
  /// In ar, this message translates to:
  /// **'الجري'**
  String get activityRunning;

  /// No description provided for @activityJumpRope.
  ///
  /// In ar, this message translates to:
  /// **'نط الحبل'**
  String get activityJumpRope;

  /// No description provided for @activityHiit.
  ///
  /// In ar, this message translates to:
  /// **'التدريب المتقطع عالي الكثافة'**
  String get activityHiit;

  /// No description provided for @activityRowing.
  ///
  /// In ar, this message translates to:
  /// **'التجديف'**
  String get activityRowing;

  /// No description provided for @activityStaticStretching.
  ///
  /// In ar, this message translates to:
  /// **'الإطالة الثابتة'**
  String get activityStaticStretching;

  /// No description provided for @activityDynamicStretching.
  ///
  /// In ar, this message translates to:
  /// **'الإطالة الديناميكية'**
  String get activityDynamicStretching;

  /// No description provided for @activityYoga.
  ///
  /// In ar, this message translates to:
  /// **'اليوغا'**
  String get activityYoga;

  /// No description provided for @activityMobilityFlow.
  ///
  /// In ar, this message translates to:
  /// **'تدفق تمارين الحركة'**
  String get activityMobilityFlow;

  /// No description provided for @homeCharacterStatus.
  ///
  /// In ar, this message translates to:
  /// **'Character Status'**
  String get homeCharacterStatus;

  /// No description provided for @homeProfileTooltip.
  ///
  /// In ar, this message translates to:
  /// **'الملف الشخصي'**
  String get homeProfileTooltip;

  /// No description provided for @homeStreakSemantics.
  ///
  /// In ar, this message translates to:
  /// **'السلسلة الحالية: {days} يومًا'**
  String homeStreakSemantics(int days);

  /// No description provided for @homeAgeLine.
  ///
  /// In ar, this message translates to:
  /// **'{age} سنة'**
  String homeAgeLine(int age);

  /// No description provided for @homeCharacterLine.
  ///
  /// In ar, this message translates to:
  /// **'Level {level} · {piece} · {title}'**
  String homeCharacterLine(int level, String piece, String title);

  /// No description provided for @homeXpProgress.
  ///
  /// In ar, this message translates to:
  /// **'XP {total} · {current} / {target} للمستوى التالي'**
  String homeXpProgress(String total, String current, String target);

  /// No description provided for @homeXpMax.
  ///
  /// In ar, this message translates to:
  /// **'XP {total} · وصلت إلى أعلى مستوى'**
  String homeXpMax(String total);

  /// No description provided for @homeFocus.
  ///
  /// In ar, this message translates to:
  /// **'Focus'**
  String get homeFocus;

  /// No description provided for @homeFocusValue.
  ///
  /// In ar, this message translates to:
  /// **'{zone} Focus · {value}%'**
  String homeFocusValue(String zone, int value);

  /// No description provided for @homeSpendFocus.
  ///
  /// In ar, this message translates to:
  /// **'Spend Focus'**
  String get homeSpendFocus;

  /// No description provided for @homeRecoverFocus.
  ///
  /// In ar, this message translates to:
  /// **'Recover Focus'**
  String get homeRecoverFocus;

  /// No description provided for @homeFocusComingSoon.
  ///
  /// In ar, this message translates to:
  /// **'ستتوفر أنشطة Spend وRecover في المرحلة 4.'**
  String get homeFocusComingSoon;

  /// No description provided for @homeLifeDevelopment.
  ///
  /// In ar, this message translates to:
  /// **'Life Development'**
  String get homeLifeDevelopment;

  /// No description provided for @homeDailyPerformance.
  ///
  /// In ar, this message translates to:
  /// **'Daily Performance'**
  String get homeDailyPerformance;

  /// No description provided for @homeDailyXp.
  ///
  /// In ar, this message translates to:
  /// **'{xp} XP · {tier}'**
  String homeDailyXp(int xp, String tier);

  /// No description provided for @homeRemainingToTier.
  ///
  /// In ar, this message translates to:
  /// **'باقي {count} XP لبلوغ {tier}'**
  String homeRemainingToTier(int count, String tier);

  /// No description provided for @homeTopRankReached.
  ///
  /// In ar, this message translates to:
  /// **'وصلت إلى أعلى تصنيف اليوم'**
  String get homeTopRankReached;

  /// No description provided for @homeLevelShort.
  ///
  /// In ar, this message translates to:
  /// **'Lv {level}'**
  String homeLevelShort(int level);

  /// No description provided for @homeFoundation.
  ///
  /// In ar, this message translates to:
  /// **'Foundation'**
  String get homeFoundation;

  /// No description provided for @homeProfession.
  ///
  /// In ar, this message translates to:
  /// **'Profession'**
  String get homeProfession;

  /// No description provided for @homeBusiness.
  ///
  /// In ar, this message translates to:
  /// **'Business'**
  String get homeBusiness;

  /// No description provided for @homePlan.
  ///
  /// In ar, this message translates to:
  /// **'Plan'**
  String get homePlan;

  /// No description provided for @homeFoundationDescription.
  ///
  /// In ar, this message translates to:
  /// **'بناء الأساس البدني'**
  String get homeFoundationDescription;

  /// No description provided for @homeProfessionDescription.
  ///
  /// In ar, this message translates to:
  /// **'بناء الهوية المهنية'**
  String get homeProfessionDescription;

  /// No description provided for @homeBusinessDescription.
  ///
  /// In ar, this message translates to:
  /// **'تطوير المشاريع'**
  String get homeBusinessDescription;

  /// No description provided for @homePlanDescription.
  ///
  /// In ar, this message translates to:
  /// **'متابعة الأهداف'**
  String get homePlanDescription;

  /// No description provided for @tabFoundation.
  ///
  /// In ar, this message translates to:
  /// **'Foundation'**
  String get tabFoundation;

  /// No description provided for @tabProfession.
  ///
  /// In ar, this message translates to:
  /// **'Profession'**
  String get tabProfession;

  /// No description provided for @tabBusiness.
  ///
  /// In ar, this message translates to:
  /// **'Business'**
  String get tabBusiness;

  /// No description provided for @tabPlan.
  ///
  /// In ar, this message translates to:
  /// **'Plan'**
  String get tabPlan;

  /// No description provided for @tabComingSoon.
  ///
  /// In ar, this message translates to:
  /// **'سيُفعّل هذا القسم في المرحلة {phase}.'**
  String tabComingSoon(int phase);

  /// No description provided for @profileQuickTitle.
  ///
  /// In ar, this message translates to:
  /// **'Profile'**
  String get profileQuickTitle;

  /// No description provided for @profileQuickSettings.
  ///
  /// In ar, this message translates to:
  /// **'Settings'**
  String get profileQuickSettings;

  /// No description provided for @piecePawn.
  ///
  /// In ar, this message translates to:
  /// **'Pawn'**
  String get piecePawn;

  /// No description provided for @pieceKnight.
  ///
  /// In ar, this message translates to:
  /// **'Knight'**
  String get pieceKnight;

  /// No description provided for @pieceBishop.
  ///
  /// In ar, this message translates to:
  /// **'Bishop'**
  String get pieceBishop;

  /// No description provided for @pieceRook.
  ///
  /// In ar, this message translates to:
  /// **'Rook'**
  String get pieceRook;

  /// No description provided for @pieceQueen.
  ///
  /// In ar, this message translates to:
  /// **'Queen'**
  String get pieceQueen;

  /// No description provided for @pieceKing.
  ///
  /// In ar, this message translates to:
  /// **'King'**
  String get pieceKing;

  /// No description provided for @titleApprentice.
  ///
  /// In ar, this message translates to:
  /// **'Apprentice'**
  String get titleApprentice;

  /// No description provided for @titleRisingKnight.
  ///
  /// In ar, this message translates to:
  /// **'Rising Knight'**
  String get titleRisingKnight;

  /// No description provided for @titleStrategist.
  ///
  /// In ar, this message translates to:
  /// **'Strategist'**
  String get titleStrategist;

  /// No description provided for @titleFortress.
  ///
  /// In ar, this message translates to:
  /// **'Fortress'**
  String get titleFortress;

  /// No description provided for @titleSovereign.
  ///
  /// In ar, this message translates to:
  /// **'Sovereign'**
  String get titleSovereign;

  /// No description provided for @titleGrandmaster.
  ///
  /// In ar, this message translates to:
  /// **'Grandmaster'**
  String get titleGrandmaster;

  /// No description provided for @zoneDeepFocus.
  ///
  /// In ar, this message translates to:
  /// **'Deep'**
  String get zoneDeepFocus;

  /// No description provided for @zoneSustained.
  ///
  /// In ar, this message translates to:
  /// **'Sustained'**
  String get zoneSustained;

  /// No description provided for @zoneFragmented.
  ///
  /// In ar, this message translates to:
  /// **'Fragmented'**
  String get zoneFragmented;

  /// No description provided for @zonePopcorn.
  ///
  /// In ar, this message translates to:
  /// **'Popcorn'**
  String get zonePopcorn;

  /// No description provided for @zoneCritical.
  ///
  /// In ar, this message translates to:
  /// **'Critical'**
  String get zoneCritical;

  /// No description provided for @dailyLow.
  ///
  /// In ar, this message translates to:
  /// **'Low'**
  String get dailyLow;

  /// No description provided for @dailyMiddle.
  ///
  /// In ar, this message translates to:
  /// **'Middle'**
  String get dailyMiddle;

  /// No description provided for @dailyHigh.
  ///
  /// In ar, this message translates to:
  /// **'High'**
  String get dailyHigh;

  /// No description provided for @dailyExtraordinary.
  ///
  /// In ar, this message translates to:
  /// **'Extraordinary'**
  String get dailyExtraordinary;

  /// No description provided for @levelUpTitle.
  ///
  /// In ar, this message translates to:
  /// **'LEVEL UP'**
  String get levelUpTitle;

  /// No description provided for @levelUpAt.
  ///
  /// In ar, this message translates to:
  /// **'Level {level}'**
  String levelUpAt(int level);

  /// No description provided for @levelUpTitleLabel.
  ///
  /// In ar, this message translates to:
  /// **'Title'**
  String get levelUpTitleLabel;

  /// No description provided for @levelUpNewPiece.
  ///
  /// In ar, this message translates to:
  /// **'NEW PIECE'**
  String get levelUpNewPiece;

  /// No description provided for @levelUpUnlocked.
  ///
  /// In ar, this message translates to:
  /// **'فُتح لك'**
  String get levelUpUnlocked;

  /// No description provided for @unlockAppearancePlatinum.
  ///
  /// In ar, this message translates to:
  /// **'مظهر Platinum'**
  String get unlockAppearancePlatinum;

  /// No description provided for @unlockTitleRisingKnight.
  ///
  /// In ar, this message translates to:
  /// **'لقب Rising Knight'**
  String get unlockTitleRisingKnight;

  /// No description provided for @unlockAppearanceEbony.
  ///
  /// In ar, this message translates to:
  /// **'مظهر Ebony'**
  String get unlockAppearanceEbony;

  /// No description provided for @unlockTitleStrategist.
  ///
  /// In ar, this message translates to:
  /// **'لقب Strategist'**
  String get unlockTitleStrategist;

  /// No description provided for @unlockAppearanceRoyal.
  ///
  /// In ar, this message translates to:
  /// **'مظهر Royal'**
  String get unlockAppearanceRoyal;

  /// No description provided for @unlockTitleFortress.
  ///
  /// In ar, this message translates to:
  /// **'لقب Fortress'**
  String get unlockTitleFortress;

  /// No description provided for @unlockTitleSovereign.
  ///
  /// In ar, this message translates to:
  /// **'لقب Sovereign'**
  String get unlockTitleSovereign;

  /// No description provided for @unlockTitleGrandmaster.
  ///
  /// In ar, this message translates to:
  /// **'لقب Grandmaster'**
  String get unlockTitleGrandmaster;

  /// No description provided for @homeTab.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get homeTab;

  /// No description provided for @levelUpXpProgress.
  ///
  /// In ar, this message translates to:
  /// **'XP {total} · {current} / {target} للمستوى التالي'**
  String levelUpXpProgress(String total, String current, String target);

  /// No description provided for @levelUpXpMax.
  ///
  /// In ar, this message translates to:
  /// **'XP {total} · وصلت إلى أعلى مستوى'**
  String levelUpXpMax(String total);

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'Ascension'**
  String get appName;

  /// No description provided for @foundation_title.
  ///
  /// In ar, this message translates to:
  /// **'Foundation'**
  String get foundation_title;

  /// No description provided for @foundation_subtitle.
  ///
  /// In ar, this message translates to:
  /// **'طوّر أساسك البدني عبر خمس مهارات ثابتة'**
  String get foundation_subtitle;

  /// No description provided for @profession_title.
  ///
  /// In ar, this message translates to:
  /// **'Profession'**
  String get profession_title;

  /// No description provided for @profession_choose.
  ///
  /// In ar, this message translates to:
  /// **'اختر مهنتك'**
  String get profession_choose;

  /// No description provided for @profession_once.
  ///
  /// In ar, this message translates to:
  /// **'يمكن اختيار المهنة مرة واحدة، ويمكنك تخصيص سماتها ومهاراتها لاحقًا.'**
  String get profession_once;

  /// No description provided for @profession_custom.
  ///
  /// In ar, this message translates to:
  /// **'مهنة أخرى'**
  String get profession_custom;

  /// No description provided for @profession_custom_hint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم المهنة'**
  String get profession_custom_hint;

  /// No description provided for @profession_characteristics.
  ///
  /// In ar, this message translates to:
  /// **'السمات'**
  String get profession_characteristics;

  /// No description provided for @profession_add_characteristic.
  ///
  /// In ar, this message translates to:
  /// **'إضافة سمة'**
  String get profession_add_characteristic;

  /// No description provided for @profession_no_characteristics.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بإضافة سمة لمهنتك.'**
  String get profession_no_characteristics;

  /// No description provided for @profession_skills.
  ///
  /// In ar, this message translates to:
  /// **'المهارات'**
  String get profession_skills;

  /// No description provided for @profession_add_skill.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مهارة'**
  String get profession_add_skill;

  /// No description provided for @profession_empty_skills.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهارات في هذه السمة بعد.'**
  String get profession_empty_skills;

  /// No description provided for @skill_page.
  ///
  /// In ar, this message translates to:
  /// **'المهارة'**
  String get skill_page;

  /// No description provided for @skill_xp.
  ///
  /// In ar, this message translates to:
  /// **'Skill XP'**
  String get skill_xp;

  /// No description provided for @skill_next.
  ///
  /// In ar, this message translates to:
  /// **'نحو المستوى التالي'**
  String get skill_next;

  /// No description provided for @skill_activities.
  ///
  /// In ar, this message translates to:
  /// **'الأنشطة المرتبطة'**
  String get skill_activities;

  /// No description provided for @skill_add_activity.
  ///
  /// In ar, this message translates to:
  /// **'إضافة نشاط'**
  String get skill_add_activity;

  /// No description provided for @skill_activity_hint.
  ///
  /// In ar, this message translates to:
  /// **'اسم النشاط'**
  String get skill_activity_hint;

  /// No description provided for @skill_start_session.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ المؤقت'**
  String get skill_start_session;

  /// No description provided for @skill_history.
  ///
  /// In ar, this message translates to:
  /// **'سجل الأنشطة'**
  String get skill_history;

  /// No description provided for @skill_no_history.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد جلسات مسجلة لهذه المهارة بعد.'**
  String get skill_no_history;

  /// No description provided for @skill_subskills.
  ///
  /// In ar, this message translates to:
  /// **'المهارات الفرعية'**
  String get skill_subskills;

  /// No description provided for @skill_add_subskill.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مهارة فرعية'**
  String get skill_add_subskill;

  /// No description provided for @skill_tree.
  ///
  /// In ar, this message translates to:
  /// **'Skill Tree'**
  String get skill_tree;

  /// No description provided for @skill_tree_locked.
  ///
  /// In ar, this message translates to:
  /// **'تُفتح عند وصول المهارة الأساسية إلى المستوى {level}'**
  String skill_tree_locked(Object level);

  /// No description provided for @skill_tree_root_progress.
  ///
  /// In ar, this message translates to:
  /// **'مستوى المهارة الأساسية: {level}'**
  String skill_tree_root_progress(Object level);

  /// No description provided for @skill_tree_unlock.
  ///
  /// In ar, this message translates to:
  /// **'مفتوحة'**
  String get skill_tree_unlock;

  /// No description provided for @skill_tree_locked_short.
  ///
  /// In ar, this message translates to:
  /// **'مغلقة'**
  String get skill_tree_locked_short;

  /// No description provided for @skill_tree_depth.
  ///
  /// In ar, this message translates to:
  /// **'العمق {depth}'**
  String skill_tree_depth(Object depth);

  /// No description provided for @session_title.
  ///
  /// In ar, this message translates to:
  /// **'Skill Session'**
  String get session_title;

  /// No description provided for @session_activity.
  ///
  /// In ar, this message translates to:
  /// **'النشاط'**
  String get session_activity;

  /// No description provided for @session_elapsed.
  ///
  /// In ar, this message translates to:
  /// **'الوقت المنقضي'**
  String get session_elapsed;

  /// No description provided for @session_skill_points.
  ///
  /// In ar, this message translates to:
  /// **'Skill XP المكتسبة'**
  String get session_skill_points;

  /// No description provided for @session_character_points.
  ///
  /// In ar, this message translates to:
  /// **'Character XP المكتسبة'**
  String get session_character_points;

  /// No description provided for @session_character_preview.
  ///
  /// In ar, this message translates to:
  /// **'Character XP المتوقع (×1)'**
  String get session_character_preview;

  /// No description provided for @session_next_point.
  ///
  /// In ar, this message translates to:
  /// **'النقطة التالية خلال'**
  String get session_next_point;

  /// No description provided for @session_end.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء الجلسة'**
  String get session_end;

  /// No description provided for @session_result.
  ///
  /// In ar, this message translates to:
  /// **'نتيجة الجلسة'**
  String get session_result;

  /// No description provided for @session_what_done.
  ///
  /// In ar, this message translates to:
  /// **'ماذا أنجزت؟'**
  String get session_what_done;

  /// No description provided for @session_weight_note.
  ///
  /// In ar, this message translates to:
  /// **'اختر أعلى إنجاز ينطبق على هذه الجلسة.'**
  String get session_weight_note;

  /// No description provided for @weight_time.
  ///
  /// In ar, this message translates to:
  /// **'عمل على المهارة فقط · ×1'**
  String get weight_time;

  /// No description provided for @weight_lesson.
  ///
  /// In ar, this message translates to:
  /// **'إكمال درس أو مهمة · ×2'**
  String get weight_lesson;

  /// No description provided for @weight_goal.
  ///
  /// In ar, this message translates to:
  /// **'تحقيق هدف تدريبي · ×3'**
  String get weight_goal;

  /// No description provided for @session_completed.
  ///
  /// In ar, this message translates to:
  /// **'اكتملت الجلسة'**
  String get session_completed;

  /// No description provided for @session_duration.
  ///
  /// In ar, this message translates to:
  /// **'المدة الفعلية'**
  String get session_duration;

  /// No description provided for @session_points.
  ///
  /// In ar, this message translates to:
  /// **'النقاط المكتسبة'**
  String get session_points;

  /// No description provided for @session_remainder.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي للكتلة التالية'**
  String get session_remainder;

  /// No description provided for @session_weight_applied.
  ///
  /// In ar, this message translates to:
  /// **'الوزن المطبّق'**
  String get session_weight_applied;

  /// No description provided for @session_weight_limit.
  ///
  /// In ar, this message translates to:
  /// **'اكتملت الجلسات الموزونة الثلاث لهذه المهارة اليوم؛ احتُسبت هذه الجلسة ×1.'**
  String get session_weight_limit;

  /// No description provided for @session_recovery_title.
  ///
  /// In ar, this message translates to:
  /// **'لديك جلسة سابقة غير منتهية'**
  String get session_recovery_title;

  /// No description provided for @session_recovery_body.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد احتساب الوقت المنقضي (بحد أقصى 4 ساعات) أم تجاهل الجلسة؟'**
  String get session_recovery_body;

  /// No description provided for @session_count_time.
  ///
  /// In ar, this message translates to:
  /// **'احتساب الوقت'**
  String get session_count_time;

  /// No description provided for @session_discard.
  ///
  /// In ar, this message translates to:
  /// **'تجاهل الجلسة'**
  String get session_discard;

  /// No description provided for @session_no_active.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد جلسة نشطة.'**
  String get session_no_active;

  /// No description provided for @session_error.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر إكمال الجلسة. لم تُحذف بياناتها؛ حاول مرة أخرى.'**
  String get session_error;

  /// No description provided for @add.
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get add;

  /// No description provided for @rename.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تسمية'**
  String get rename;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @confirm_delete.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الحذف'**
  String get confirm_delete;

  /// No description provided for @delete_skill_confirm.
  ///
  /// In ar, this message translates to:
  /// **'سيتم حذف هذه المهارة ومهاراتها المتفرعة. سجلات XP السابقة لن تُحذف. هل تريد المتابعة؟'**
  String get delete_skill_confirm;

  /// No description provided for @delete_characteristic_confirm.
  ///
  /// In ar, this message translates to:
  /// **'سيتم حذف السمة وكل مهاراتها. سجلات XP السابقة لن تُحذف. هل تريد المتابعة؟'**
  String get delete_characteristic_confirm;

  /// No description provided for @enter_name.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الاسم'**
  String get enter_name;

  /// No description provided for @total_skills.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المهارات'**
  String get total_skills;

  /// No description provided for @start.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ'**
  String get start;

  /// No description provided for @preset_muscles.
  ///
  /// In ar, this message translates to:
  /// **'العضلات'**
  String get preset_muscles;

  /// No description provided for @preset_tendons.
  ///
  /// In ar, this message translates to:
  /// **'الأوتار'**
  String get preset_tendons;

  /// No description provided for @preset_heart.
  ///
  /// In ar, this message translates to:
  /// **'القلب'**
  String get preset_heart;

  /// No description provided for @preset_cardio.
  ///
  /// In ar, this message translates to:
  /// **'اللياقة القلبية'**
  String get preset_cardio;

  /// No description provided for @preset_flexibility.
  ///
  /// In ar, this message translates to:
  /// **'المرونة'**
  String get preset_flexibility;

  /// No description provided for @preset_push_ups.
  ///
  /// In ar, this message translates to:
  /// **'تمارين الضغط'**
  String get preset_push_ups;

  /// No description provided for @preset_weightlifting.
  ///
  /// In ar, this message translates to:
  /// **'رفع الأثقال'**
  String get preset_weightlifting;

  /// No description provided for @preset_pull_ups.
  ///
  /// In ar, this message translates to:
  /// **'تمارين العقلة'**
  String get preset_pull_ups;

  /// No description provided for @preset_squats.
  ///
  /// In ar, this message translates to:
  /// **'القرفصاء'**
  String get preset_squats;

  /// No description provided for @preset_plank.
  ///
  /// In ar, this message translates to:
  /// **'البلانك'**
  String get preset_plank;

  /// No description provided for @preset_joint_mobility.
  ///
  /// In ar, this message translates to:
  /// **'حركة المفاصل'**
  String get preset_joint_mobility;

  /// No description provided for @preset_eccentric_training.
  ///
  /// In ar, this message translates to:
  /// **'التدريب اللامركزي'**
  String get preset_eccentric_training;

  /// No description provided for @preset_resistance_bands.
  ///
  /// In ar, this message translates to:
  /// **'أربطة المقاومة'**
  String get preset_resistance_bands;

  /// No description provided for @preset_isometric_holds.
  ///
  /// In ar, this message translates to:
  /// **'تمارين الثبات العضلي'**
  String get preset_isometric_holds;

  /// No description provided for @preset_brisk_walking.
  ///
  /// In ar, this message translates to:
  /// **'المشي السريع'**
  String get preset_brisk_walking;

  /// No description provided for @preset_cycling.
  ///
  /// In ar, this message translates to:
  /// **'ركوب الدراجة'**
  String get preset_cycling;

  /// No description provided for @preset_slow_jogging.
  ///
  /// In ar, this message translates to:
  /// **'الهرولة البطيئة'**
  String get preset_slow_jogging;

  /// No description provided for @preset_swimming.
  ///
  /// In ar, this message translates to:
  /// **'السباحة'**
  String get preset_swimming;

  /// No description provided for @preset_running.
  ///
  /// In ar, this message translates to:
  /// **'الجري'**
  String get preset_running;

  /// No description provided for @preset_jump_rope.
  ///
  /// In ar, this message translates to:
  /// **'نط الحبل'**
  String get preset_jump_rope;

  /// No description provided for @preset_hiit.
  ///
  /// In ar, this message translates to:
  /// **'التدريب المتقطع عالي الكثافة'**
  String get preset_hiit;

  /// No description provided for @preset_rowing.
  ///
  /// In ar, this message translates to:
  /// **'التجديف'**
  String get preset_rowing;

  /// No description provided for @preset_static_stretching.
  ///
  /// In ar, this message translates to:
  /// **'الإطالة الثابتة'**
  String get preset_static_stretching;

  /// No description provided for @preset_dynamic_stretching.
  ///
  /// In ar, this message translates to:
  /// **'الإطالة الديناميكية'**
  String get preset_dynamic_stretching;

  /// No description provided for @preset_yoga.
  ///
  /// In ar, this message translates to:
  /// **'اليوغا'**
  String get preset_yoga;

  /// No description provided for @preset_mobility_flow.
  ///
  /// In ar, this message translates to:
  /// **'تدفق تمارين الحركة'**
  String get preset_mobility_flow;

  /// No description provided for @preset_tour_guide.
  ///
  /// In ar, this message translates to:
  /// **'دليل سياحي'**
  String get preset_tour_guide;

  /// No description provided for @preset_communication.
  ///
  /// In ar, this message translates to:
  /// **'التواصل'**
  String get preset_communication;

  /// No description provided for @preset_damascus_knowledge.
  ///
  /// In ar, this message translates to:
  /// **'معرفة دمشق'**
  String get preset_damascus_knowledge;

  /// No description provided for @preset_body_language.
  ///
  /// In ar, this message translates to:
  /// **'لغة الجسد'**
  String get preset_body_language;

  /// No description provided for @preset_storytelling.
  ///
  /// In ar, this message translates to:
  /// **'سرد القصص'**
  String get preset_storytelling;

  /// No description provided for @preset_advanced_storytelling.
  ///
  /// In ar, this message translates to:
  /// **'سرد القصص المتقدم'**
  String get preset_advanced_storytelling;

  /// No description provided for @preset_historical_storytelling.
  ///
  /// In ar, this message translates to:
  /// **'سرد القصص التاريخي'**
  String get preset_historical_storytelling;

  /// No description provided for @preset_professional_tour_narration.
  ///
  /// In ar, this message translates to:
  /// **'السرد السياحي الاحترافي'**
  String get preset_professional_tour_narration;

  /// No description provided for @preset_public_speaking.
  ///
  /// In ar, this message translates to:
  /// **'التحدث أمام الجمهور'**
  String get preset_public_speaking;

  /// No description provided for @preset_negotiation.
  ///
  /// In ar, this message translates to:
  /// **'التفاوض'**
  String get preset_negotiation;

  /// No description provided for @preset_communication_skills.
  ///
  /// In ar, this message translates to:
  /// **'مهارات التواصل'**
  String get preset_communication_skills;

  /// No description provided for @preset_damascus_history.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ دمشق'**
  String get preset_damascus_history;

  /// No description provided for @preset_advanced_damascus_history.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ دمشق المتقدم'**
  String get preset_advanced_damascus_history;

  /// No description provided for @preset_ottoman_damascus.
  ///
  /// In ar, this message translates to:
  /// **'دمشق العثمانية'**
  String get preset_ottoman_damascus;

  /// No description provided for @preset_expert_local_historian.
  ///
  /// In ar, this message translates to:
  /// **'خبير التاريخ المحلي'**
  String get preset_expert_local_historian;

  /// No description provided for @preset_umayyad_mosque.
  ///
  /// In ar, this message translates to:
  /// **'الجامع الأموي'**
  String get preset_umayyad_mosque;

  /// No description provided for @preset_national_museum.
  ///
  /// In ar, this message translates to:
  /// **'المتحف الوطني'**
  String get preset_national_museum;

  /// No description provided for @preset_historical_sites.
  ///
  /// In ar, this message translates to:
  /// **'المواقع التاريخية'**
  String get preset_historical_sites;

  /// No description provided for @preset_traditional_culture.
  ///
  /// In ar, this message translates to:
  /// **'الثقافة التقليدية'**
  String get preset_traditional_culture;

  /// No description provided for @preset_programmer.
  ///
  /// In ar, this message translates to:
  /// **'مبرمج'**
  String get preset_programmer;

  /// No description provided for @preset_core_programming.
  ///
  /// In ar, this message translates to:
  /// **'البرمجة الأساسية'**
  String get preset_core_programming;

  /// No description provided for @preset_problem_solving.
  ///
  /// In ar, this message translates to:
  /// **'حل المشكلات'**
  String get preset_problem_solving;

  /// No description provided for @preset_advanced_problem_solving.
  ///
  /// In ar, this message translates to:
  /// **'حل المشكلات المتقدم'**
  String get preset_advanced_problem_solving;

  /// No description provided for @preset_algorithm_design.
  ///
  /// In ar, this message translates to:
  /// **'تصميم الخوارزميات'**
  String get preset_algorithm_design;

  /// No description provided for @preset_competitive_problem_solving.
  ///
  /// In ar, this message translates to:
  /// **'حل المشكلات التنافسي'**
  String get preset_competitive_problem_solving;

  /// No description provided for @preset_data_structures.
  ///
  /// In ar, this message translates to:
  /// **'هياكل البيانات'**
  String get preset_data_structures;

  /// No description provided for @preset_clean_code.
  ///
  /// In ar, this message translates to:
  /// **'الكود النظيف'**
  String get preset_clean_code;

  /// No description provided for @preset_debugging.
  ///
  /// In ar, this message translates to:
  /// **'تصحيح الأخطاء'**
  String get preset_debugging;

  /// No description provided for @preset_version_control.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الإصدارات'**
  String get preset_version_control;

  /// No description provided for @preset_software_engineering.
  ///
  /// In ar, this message translates to:
  /// **'هندسة البرمجيات'**
  String get preset_software_engineering;

  /// No description provided for @preset_system_design.
  ///
  /// In ar, this message translates to:
  /// **'تصميم الأنظمة'**
  String get preset_system_design;

  /// No description provided for @preset_scalable_design.
  ///
  /// In ar, this message translates to:
  /// **'التصميم القابل للتوسع'**
  String get preset_scalable_design;

  /// No description provided for @preset_distributed_systems.
  ///
  /// In ar, this message translates to:
  /// **'الأنظمة الموزعة'**
  String get preset_distributed_systems;

  /// No description provided for @preset_architecture_leadership.
  ///
  /// In ar, this message translates to:
  /// **'قيادة المعمارية'**
  String get preset_architecture_leadership;

  /// No description provided for @preset_databases.
  ///
  /// In ar, this message translates to:
  /// **'قواعد البيانات'**
  String get preset_databases;

  /// No description provided for @preset_apis.
  ///
  /// In ar, this message translates to:
  /// **'واجهات API'**
  String get preset_apis;

  /// No description provided for @preset_testing.
  ///
  /// In ar, this message translates to:
  /// **'الاختبار'**
  String get preset_testing;

  /// No description provided for @preset_security_basics.
  ///
  /// In ar, this message translates to:
  /// **'أساسيات الأمن'**
  String get preset_security_basics;

  /// No description provided for @preset_designer.
  ///
  /// In ar, this message translates to:
  /// **'مصمم'**
  String get preset_designer;

  /// No description provided for @preset_visual_design.
  ///
  /// In ar, this message translates to:
  /// **'التصميم البصري'**
  String get preset_visual_design;

  /// No description provided for @preset_typography.
  ///
  /// In ar, this message translates to:
  /// **'الطباعة'**
  String get preset_typography;

  /// No description provided for @preset_advanced_typography.
  ///
  /// In ar, this message translates to:
  /// **'الطباعة المتقدمة'**
  String get preset_advanced_typography;

  /// No description provided for @preset_type_systems.
  ///
  /// In ar, this message translates to:
  /// **'أنظمة الخطوط'**
  String get preset_type_systems;

  /// No description provided for @preset_editorial_typography.
  ///
  /// In ar, this message translates to:
  /// **'الطباعة التحريرية'**
  String get preset_editorial_typography;

  /// No description provided for @preset_color_theory.
  ///
  /// In ar, this message translates to:
  /// **'نظرية الألوان'**
  String get preset_color_theory;

  /// No description provided for @preset_layout.
  ///
  /// In ar, this message translates to:
  /// **'التخطيط'**
  String get preset_layout;

  /// No description provided for @preset_branding.
  ///
  /// In ar, this message translates to:
  /// **'بناء العلامة التجارية'**
  String get preset_branding;

  /// No description provided for @preset_illustration.
  ///
  /// In ar, this message translates to:
  /// **'الرسم التوضيحي'**
  String get preset_illustration;

  /// No description provided for @preset_ux_design.
  ///
  /// In ar, this message translates to:
  /// **'تصميم تجربة المستخدم'**
  String get preset_ux_design;

  /// No description provided for @preset_user_research.
  ///
  /// In ar, this message translates to:
  /// **'بحث المستخدم'**
  String get preset_user_research;

  /// No description provided for @preset_advanced_research.
  ///
  /// In ar, this message translates to:
  /// **'البحث المتقدم'**
  String get preset_advanced_research;

  /// No description provided for @preset_behavioral_analysis.
  ///
  /// In ar, this message translates to:
  /// **'تحليل السلوك'**
  String get preset_behavioral_analysis;

  /// No description provided for @preset_research_strategy.
  ///
  /// In ar, this message translates to:
  /// **'استراتيجية البحث'**
  String get preset_research_strategy;

  /// No description provided for @preset_wireframing.
  ///
  /// In ar, this message translates to:
  /// **'المخططات الهيكلية'**
  String get preset_wireframing;

  /// No description provided for @preset_prototyping.
  ///
  /// In ar, this message translates to:
  /// **'النماذج الأولية'**
  String get preset_prototyping;

  /// No description provided for @preset_interaction_design.
  ///
  /// In ar, this message translates to:
  /// **'تصميم التفاعل'**
  String get preset_interaction_design;

  /// No description provided for @preset_usability_testing.
  ///
  /// In ar, this message translates to:
  /// **'اختبار قابلية الاستخدام'**
  String get preset_usability_testing;

  /// No description provided for @preset_entrepreneur.
  ///
  /// In ar, this message translates to:
  /// **'رائد أعمال'**
  String get preset_entrepreneur;

  /// No description provided for @preset_business_skills.
  ///
  /// In ar, this message translates to:
  /// **'مهارات الأعمال'**
  String get preset_business_skills;

  /// No description provided for @preset_sales.
  ///
  /// In ar, this message translates to:
  /// **'المبيعات'**
  String get preset_sales;

  /// No description provided for @preset_consultative_selling.
  ///
  /// In ar, this message translates to:
  /// **'البيع الاستشاري'**
  String get preset_consultative_selling;

  /// No description provided for @preset_key_accounts.
  ///
  /// In ar, this message translates to:
  /// **'الحسابات الرئيسية'**
  String get preset_key_accounts;

  /// No description provided for @preset_enterprise_deal_closing.
  ///
  /// In ar, this message translates to:
  /// **'إتمام صفقات الشركات'**
  String get preset_enterprise_deal_closing;

  /// No description provided for @preset_market_research.
  ///
  /// In ar, this message translates to:
  /// **'أبحاث السوق'**
  String get preset_market_research;

  /// No description provided for @preset_marketing.
  ///
  /// In ar, this message translates to:
  /// **'التسويق'**
  String get preset_marketing;

  /// No description provided for @preset_business_negotiation.
  ///
  /// In ar, this message translates to:
  /// **'التفاوض'**
  String get preset_business_negotiation;

  /// No description provided for @preset_finance_basics.
  ///
  /// In ar, this message translates to:
  /// **'أساسيات المالية'**
  String get preset_finance_basics;

  /// No description provided for @preset_leadership.
  ///
  /// In ar, this message translates to:
  /// **'القيادة'**
  String get preset_leadership;

  /// No description provided for @preset_leadership_skill.
  ///
  /// In ar, this message translates to:
  /// **'القيادة'**
  String get preset_leadership_skill;

  /// No description provided for @preset_team_leadership.
  ///
  /// In ar, this message translates to:
  /// **'قيادة الفريق'**
  String get preset_team_leadership;

  /// No description provided for @preset_strategic_leadership.
  ///
  /// In ar, this message translates to:
  /// **'القيادة الاستراتيجية'**
  String get preset_strategic_leadership;

  /// No description provided for @preset_organizational_leadership.
  ///
  /// In ar, this message translates to:
  /// **'القيادة التنظيمية'**
  String get preset_organizational_leadership;

  /// No description provided for @preset_team_building.
  ///
  /// In ar, this message translates to:
  /// **'بناء الفريق'**
  String get preset_team_building;

  /// No description provided for @preset_decision_making.
  ///
  /// In ar, this message translates to:
  /// **'اتخاذ القرار'**
  String get preset_decision_making;

  /// No description provided for @preset_time_management.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الوقت'**
  String get preset_time_management;

  /// No description provided for @preset_networking.
  ///
  /// In ar, this message translates to:
  /// **'بناء العلاقات'**
  String get preset_networking;

  /// No description provided for @preset_doctor.
  ///
  /// In ar, this message translates to:
  /// **'طبيب'**
  String get preset_doctor;

  /// No description provided for @preset_clinical_skills.
  ///
  /// In ar, this message translates to:
  /// **'المهارات السريرية'**
  String get preset_clinical_skills;

  /// No description provided for @preset_diagnosis.
  ///
  /// In ar, this message translates to:
  /// **'التشخيص'**
  String get preset_diagnosis;

  /// No description provided for @preset_differential_diagnosis.
  ///
  /// In ar, this message translates to:
  /// **'التشخيص التفريقي'**
  String get preset_differential_diagnosis;

  /// No description provided for @preset_complex_case_reasoning.
  ///
  /// In ar, this message translates to:
  /// **'تحليل الحالات المعقدة'**
  String get preset_complex_case_reasoning;

  /// No description provided for @preset_clinical_decision_mastery.
  ///
  /// In ar, this message translates to:
  /// **'إتقان القرار السريري'**
  String get preset_clinical_decision_mastery;

  /// No description provided for @preset_history_taking.
  ///
  /// In ar, this message translates to:
  /// **'أخذ التاريخ المرضي'**
  String get preset_history_taking;

  /// No description provided for @preset_physical_examination.
  ///
  /// In ar, this message translates to:
  /// **'الفحص السريري'**
  String get preset_physical_examination;

  /// No description provided for @preset_clinical_procedures.
  ///
  /// In ar, this message translates to:
  /// **'الإجراءات السريرية'**
  String get preset_clinical_procedures;

  /// No description provided for @preset_emergency_care.
  ///
  /// In ar, this message translates to:
  /// **'رعاية الطوارئ'**
  String get preset_emergency_care;

  /// No description provided for @preset_medical_knowledge.
  ///
  /// In ar, this message translates to:
  /// **'المعرفة الطبية'**
  String get preset_medical_knowledge;

  /// No description provided for @preset_pharmacology.
  ///
  /// In ar, this message translates to:
  /// **'علم الأدوية'**
  String get preset_pharmacology;

  /// No description provided for @preset_advanced_pharmacology.
  ///
  /// In ar, this message translates to:
  /// **'علم الأدوية المتقدم'**
  String get preset_advanced_pharmacology;

  /// No description provided for @preset_clinical_pharmacology.
  ///
  /// In ar, this message translates to:
  /// **'علم الأدوية السريري'**
  String get preset_clinical_pharmacology;

  /// No description provided for @preset_therapeutic_strategy.
  ///
  /// In ar, this message translates to:
  /// **'الاستراتيجية العلاجية'**
  String get preset_therapeutic_strategy;

  /// No description provided for @preset_anatomy.
  ///
  /// In ar, this message translates to:
  /// **'علم التشريح'**
  String get preset_anatomy;

  /// No description provided for @preset_pathology.
  ///
  /// In ar, this message translates to:
  /// **'علم الأمراض'**
  String get preset_pathology;

  /// No description provided for @preset_evidence_based_medicine.
  ///
  /// In ar, this message translates to:
  /// **'الطب المبني على الدليل'**
  String get preset_evidence_based_medicine;

  /// No description provided for @preset_medical_ethics.
  ///
  /// In ar, this message translates to:
  /// **'أخلاقيات الطب'**
  String get preset_medical_ethics;

  /// No description provided for @preset_engineer.
  ///
  /// In ar, this message translates to:
  /// **'مهندس'**
  String get preset_engineer;

  /// No description provided for @preset_technical_skills.
  ///
  /// In ar, this message translates to:
  /// **'المهارات التقنية'**
  String get preset_technical_skills;

  /// No description provided for @preset_design_and_modeling.
  ///
  /// In ar, this message translates to:
  /// **'التصميم والنمذجة'**
  String get preset_design_and_modeling;

  /// No description provided for @preset_advanced_modeling.
  ///
  /// In ar, this message translates to:
  /// **'النمذجة المتقدمة'**
  String get preset_advanced_modeling;

  /// No description provided for @preset_simulation.
  ///
  /// In ar, this message translates to:
  /// **'المحاكاة'**
  String get preset_simulation;

  /// No description provided for @preset_design_optimization.
  ///
  /// In ar, this message translates to:
  /// **'تحسين التصميم'**
  String get preset_design_optimization;

  /// No description provided for @preset_mathematics.
  ///
  /// In ar, this message translates to:
  /// **'الرياضيات'**
  String get preset_mathematics;

  /// No description provided for @preset_technical_drawing.
  ///
  /// In ar, this message translates to:
  /// **'الرسم التقني'**
  String get preset_technical_drawing;

  /// No description provided for @preset_materials_mechanics.
  ///
  /// In ar, this message translates to:
  /// **'المواد والميكانيكا'**
  String get preset_materials_mechanics;

  /// No description provided for @preset_measurement_analysis.
  ///
  /// In ar, this message translates to:
  /// **'القياس والتحليل'**
  String get preset_measurement_analysis;

  /// No description provided for @preset_professional_practice.
  ///
  /// In ar, this message translates to:
  /// **'الممارسة المهنية'**
  String get preset_professional_practice;

  /// No description provided for @preset_project_management.
  ///
  /// In ar, this message translates to:
  /// **'إدارة المشاريع'**
  String get preset_project_management;

  /// No description provided for @preset_planning_scheduling.
  ///
  /// In ar, this message translates to:
  /// **'التخطيط والجدولة'**
  String get preset_planning_scheduling;

  /// No description provided for @preset_risk_management.
  ///
  /// In ar, this message translates to:
  /// **'إدارة المخاطر'**
  String get preset_risk_management;

  /// No description provided for @preset_program_management.
  ///
  /// In ar, this message translates to:
  /// **'إدارة البرامج'**
  String get preset_program_management;

  /// No description provided for @preset_standards_safety.
  ///
  /// In ar, this message translates to:
  /// **'المعايير والسلامة'**
  String get preset_standards_safety;

  /// No description provided for @preset_technical_writing.
  ///
  /// In ar, this message translates to:
  /// **'الكتابة التقنية'**
  String get preset_technical_writing;

  /// No description provided for @preset_engineering_problem_solving.
  ///
  /// In ar, this message translates to:
  /// **'حل المشكلات'**
  String get preset_engineering_problem_solving;

  /// No description provided for @preset_teamwork.
  ///
  /// In ar, this message translates to:
  /// **'العمل الجماعي'**
  String get preset_teamwork;

  /// No description provided for @session_pause.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف مؤقت'**
  String get session_pause;

  /// No description provided for @session_resume.
  ///
  /// In ar, this message translates to:
  /// **'استئناف'**
  String get session_resume;

  /// No description provided for @session_back_confirmation.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد إنهاء الجلسة قبل المغادرة؟'**
  String get session_back_confirmation;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

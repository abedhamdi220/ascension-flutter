
abstract final class EconomyConfig {
  // ── النقاط والمستويات ────────────────────────────────────────────
  
  static const int secondsPerPoint = 600;

  static const int xpPerCharacterLevel = 1000;

  
  static const int maxCharacterLevel = 60;

  static const int levelsPerCharacterPiece = 10;

  static const int maxCharacterXp = xpPerCharacterLevel * maxCharacterLevel;

  static const int skillLevelCostFactor = 100;

  static const double characterXpFactor = 1.0;

  // ── أوزان الإنجاز (القرار 5) ─────────────────────────────────────
  static const int weightTimeOnly = 1;
  static const int weightLesson = 2;
  static const int weightGoal = 3;

  static const int maxWeightedSessionsPerDay = 3;

  static const int activityBonusMin = 0;
  static const int activityBonusMax = 2;
  static const int activityBonusDefault = 0;

  // ── الانتباه (القرارات 11 إلى 15 و30) ───────────────────────────
  static const double initialAttention = 100;
  static const double maxAttention = 100;
  static const double minAttention = 0;
  static const int maxRecoveryGamesPerDay = 5;

  static const double dailyAttentionRegen = 0;

  static const double attentionPerSkillXp = 0.05;
  static const double attentionPerRecoverScore = attentionPerSkillXp * 2;

  // ── قوانين استعادة التركيز الجديدة والتراجع اليومي ─────────────────
  /// 5 دقائق من لعب Stroop effect أو Schulte table = +10% زيادة تركيز.
  static const int brainGameThresholdSeconds = 5 * 60;
  static const double brainGameAttentionGain = 10;

  /// 10 دقائق من لعب أو تدريب الشطرنج = +10% زيادة تركيز.
  static const int chessThresholdSeconds = 10 * 60;
  static const double chessAttentionGain = 10;

  /// عند الساعة 6 صباحاً بالتوقيت المحلي يتراجع التركيز 20% كل يوم.
  static const int dailyAttentionDecayHour = 6;
  static const double dailyAttentionDecayAmount = 20;

  /// روابط الشطرنج الخارجية.
  static const String chessPlayUrl = 'https://www.chess.com/play';
  static const String lichessStudyUrl = 'https://lichess.org/ar/study';

  static const int spendLossMin = 1;
  static const int spendLossMax = 50;

  // ── راحة العين (القرار 15) ──────────────────────────────────────
  static const List<int> eyeBreakEveryMinutesOptions = [15, 20, 30];
  static const int eyeBreakEveryMinutesDefault = 20;
  static const int eyeBreakAfterSeconds =
      eyeBreakEveryMinutesDefault * 60; // 1200
  static const int eyeBreakDurationSeconds = 30;
  static const int eyeBreakSkipAfterSeconds = 10;

  // ── الجلسات ─────────────────────────────────────────────────────
  static const int maxUnfinishedSessionHours = 4;

  // ── التقييم اليومي (القرار 20) ──────────────────────────────────
  static const int dayTierMaxBlackIron = 5;
  static const int dayTierMaxBronze = 10;
  static const int dayTierMaxSilver = 15;
  static const int dayTierMaxGold = 20;
  static const int dayTierMaxEpic = 25;
  static const int dayTierEpicMinSalesAmountDefault = 5;
  static const int dayTierEpicMinSalesCentsDefault =
      dayTierEpicMinSalesAmountDefault * 100;
  static const int dayTierLegendaryMinHeartSkillXpDefault = 4;

  // ── Plan ────────────────────────────────────────────────────────
  static const int pointsPerTask = 0;
  static const int minDaysAhead = 0;

  static const int goalLevelStep = 25;

 
  static const int maxTaskSeriesDays = 366;

  // ── Skill Tree (القرارين 10 و37) ────────────────────────────────
  static const List<int> treeUnlockLevels = [5, 10, 20];

  // ── Business (القرارين 16 و17 و39) ──────────────────────────────

  // Stage 1 requires 100 customers; each subsequent stage doubles
  // (100, 200, 400, 800, 1600, ...) with no maximum level cap and no sales requirement.
  static const int businessBaseCustomersPerLevel = 100;
  static const int businessCustomerMultiplierPerLevel = 2;


  static const int maxMoneyCents = 999999999;

  // ── السلسلة (القرار 21) ─────────────────────────────────────────

  static const int streakGraceDays = 1;
  static const int streakGraceWindowDays = 7;
  static const List<int> streakMilestones = [7, 30, 100, 365];

  // ── Statistics (القرار 41) ──────────────────────────────────────
  static const int statsWeekDays = 7;
  static const int statsMonthDays = 30;
  static const int statsYearMonths = 12;
}

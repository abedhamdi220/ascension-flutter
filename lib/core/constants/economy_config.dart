abstract final class EconomyConfig {
  // ── Points and levels ───────────────────────────────────────────

  static const int secondsPerPoint = 600;

  static const int xpPerCharacterLevel = 1000;

  static const int maxCharacterLevel = 60;

  static const int levelsPerCharacterPiece = 10;

  static const int maxCharacterXp = xpPerCharacterLevel * maxCharacterLevel;

  static const int skillLevelCostFactor = 100;

  static const double characterXpFactor = 1.0;

  // ── Achievement weights (Decision 5) ───────────────────────────
  static const int weightTimeOnly = 1;
  static const int weightLesson = 2;
  static const int weightGoal = 3;

  static const int maxWeightedSessionsPerDay = 3;
  static const int achievementFocusMasterSeconds = 6000;
  static const int achievementConsistencyDays = 7;

  static const int activityBonusMin = 0;
  static const int activityBonusMax = 2;
  static const int activityBonusDefault = 0;

  // ── Attention (Decisions 11–15 and 30) ─────────────────────────
  static const double initialAttention = 100;
  static const double maxAttention = 100;
  static const double minAttention = 0;
  static const int maxRecoveryGamesPerDay = 5;

  static const double dailyAttentionRegen = 0;

  static const double attentionPerSkillXp = 0.05;
  static const double attentionPerRecoverScore = attentionPerSkillXp * 2;

  // ── Focus recovery rules and daily decay ────────────────────────
  /// Five minutes of the Stroop effect or Schulte table grants +10% attention.
  static const int brainGameThresholdSeconds = 5 * 60;
  static const double brainGameAttentionGain = 10;

  /// Ten minutes of chess play or training grants +10% attention.
  static const int chessThresholdSeconds = 10 * 60;
  static const double chessAttentionGain = 10;

  /// Attention decays by 20% daily at 6:00 a.m. local time.
  static const int dailyAttentionDecayHour = 6;
  static const double dailyAttentionDecayAmount = 20;

  /// External chess links.
  static const String chessPlayUrl = 'https://www.chess.com/play';
  static const String lichessStudyUrl = 'https://lichess.org/study';

  static const int spendLossMin = 1;
  static const int spendLossMax = 50;

  // ── Eye breaks (Decision 15) ────────────────────────────────────
  static const List<int> eyeBreakEveryMinutesOptions = [15, 20, 30];
  static const int eyeBreakEveryMinutesDefault = 20;
  static const int eyeBreakAfterSeconds =
      eyeBreakEveryMinutesDefault * 60; // 1200
  static const int eyeBreakDurationSeconds = 30;
  static const int eyeBreakSkipAfterSeconds = 10;

  // ── Sessions ───────────────────────────────────────────────────
  static const int maxUnfinishedSessionHours = 4;
  static const int maxSpendSessionSeconds = 4 * 60 * 60;
  static const int maxChessSessionSeconds = 2 * 60 * 60;
  static const int chessCheckInSeconds = 30 * 60;

  // One-shot heads-up reminders. They are skipped when the remaining
  // duration is shorter than the lead time to avoid immediate alerts.
  static const int spendTargetHeadsUpSeconds = 5 * 60;
  static const int sessionCapHeadsUpSeconds = 15 * 60;

  // ── Daily ranking (Decision 20) ────────────────────────────────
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

  // ── Skill Tree (Decisions 10 and 37) ───────────────────────────
  static const List<int> treeUnlockLevels = [5, 10, 20];

  // ── Business (Decisions 16, 17, and 39) ───────────────────────

  // Stage 1 requires 100 customers; each subsequent stage doubles
  // (100, 200, 400, 800, 1600, ...) with no maximum level cap and no sales requirement.
  static const int businessBaseCustomersPerLevel = 100;
  static const int businessCustomerMultiplierPerLevel = 2;

  static const int maxMoneyCents = 999999999;

  // ── Streak (Decision 21) ───────────────────────────────────────

  static const int streakGraceDays = 1;
  static const int streakGraceWindowDays = 7;
  static const List<int> streakMilestones = [7, 30, 100, 365];

  // ── Statistics (Decision 41) ───────────────────────────────────
  static const int statsWeekDays = 7;
  static const int statsMonthDays = 30;
  static const int statsYearMonths = 12;
}

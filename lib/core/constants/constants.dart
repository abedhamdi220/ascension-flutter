abstract final class Constants {
  static const String appName = 'Ascension';
  static const String applicationId = 'com.ascension.app';

  static const double designWidth = 375;
  static const double designHeight = 832;

  static const String singletonKey = 'me';

  static const int schemaVersion = 6;
}

abstract final class BoxNames {
  static const String profile = 'profileBox';
  static const String progress = 'progressBox';
  static const String ledger = 'ledgerBox';
  static const String session = 'sessionBox';
  static const String profession = 'professionBox';
  static const String characteristic = 'characteristicBox';
  static const String skill = 'skillBox';
  static const String spendItem = 'spendItemBox';
  static const String attentionLog = 'attentionLogBox';
  static const String project = 'projectBox';
  static const String projectTxn = 'projectTxnBox';
  static const String goal = 'goalBox';
  static const String task = 'taskBox';
  static const String achievement = 'achievementBox';
  static const String inventory = 'inventoryBox';
  static const String dailyRankSnapshot = 'dailyRankSnapshotBox';

  static const List<String> all = [
    profile,
    progress,
    ledger,
    session,
    profession,
    characteristic,
    skill,
    spendItem,
    attentionLog,
    project,
    projectTxn,
    goal,
    task,
    achievement,
    inventory,
    dailyRankSnapshot,
  ];
}

abstract final class HiveTypeIds {
  static const int profile = 0;
  static const int progress = 1;
  static const int pointsEntry = 2;
  static const int profession = 3;
  static const int characteristic = 4;
  static const int skill = 5;
  static const int spendItem = 6;
  static const int attentionRecord = 7;
  static const int project = 8;
  static const int projectTxn = 9;
  static const int goal = 10;
  static const int task = 11;
  static const int achievement = 12;
  static const int inventorySelection = 13;
  static const int session = 14;
  static const int dailyRankSnapshot = 15;
}

abstract final class PrefKeys {
  static const String onboardingComplete = 'onboarding_complete';
  static const String lastReportDay = 'last_report_day';
  static const String activeSession = 'active_session';
  static const String activeSpendSession = 'active_spend_session';
  static const String activeChessSession = 'active_chess_session';
  static const String chessCompletionReceipt = 'chess_completion_receipt';
  static const String brainGameCompletionReceipt =
      'brain_game_completion_receipt';
  static const String brainGameAccumulatedSeconds =
      'brain_game_accumulated_seconds';
  static const String chessAccumulatedSeconds = 'chess_accumulated_seconds';
  static const String lastDailyDecayDay = 'last_daily_decay_day';
  static const String schulteBestMs = 'schulte_best_ms';
  static const String eyeBreakEveryMinutes = 'eye_break_every_minutes';
  static const String eyeBreakEnabled = 'eye_break_enabled';
  static const String spendSessionNotificationsEnabled =
      'session_notifications_spend_enabled';
  static const String chessSessionNotificationsEnabled =
      'session_notifications_chess_enabled';
  static const String skillSessionNotificationsEnabled =
      'session_notifications_skill_enabled';
  static const String activityBonusXp = 'activity_bonus_xp';
  static const String schemaVersion = 'schema_version';
  static const String isDarkMode = 'is_dark_mode';
  static const String epicMinSalesCents = 'epic_min_sales_cents';
  static const String legendaryMinHeartSkillXp = 'legendary_min_heart_skill_xp';
}

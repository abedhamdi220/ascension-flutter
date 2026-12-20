import 'package:life_game/core/enums/chess_piece_enum.dart';

abstract final class AppAssets {
  AppAssets._();

  static const String coverHome = 'assets/covers/cover_home.webp';
  static const String artworkChess = 'assets/artwork/chess.webp';
  static const String artworkHomeChessboardBackground =
      'assets/artwork/home_chessboard_background.webp';
  static const String artworkFoundationStrength =
      'assets/artwork/strength.webp';
  static const String artworkBrain = 'assets/artwork/brain.webp';
  static const String artworkBusiness = 'assets/artwork/business.webp';
  static const String artworkSummit = 'assets/artwork/summit.webp';
  static const String startupSplashBackground =
      'assets/artwork/ascension_splash_background.webp';
  static const String coverSplash = 'assets/covers/cover_splash.webp';
  static const String coverFoundation = 'assets/covers/cover_foundation.webp';
  static const String coverDamascus = 'assets/covers/cover_damascus.webp';
  static const String coverEye = 'assets/covers/cover_eye.webp';
  static const String coverBusiness = 'assets/covers/cover_business.webp';
  static const String coverPlan = 'assets/covers/cover_plan.webp';

  static const Map<String, int> coverSourceWidths = {
    coverHome: 480,
    coverSplash: 1200,
    coverFoundation: 1000,
    coverDamascus: 1000,
    coverEye: 1000,
    coverBusiness: 1000,
    coverPlan: 1000,
    artworkChess: 640,
    artworkHomeChessboardBackground: 1600,
    artworkFoundationStrength: 640,
    artworkBrain: 640,
    artworkBusiness: 640,
    artworkSummit: 640,
    startupSplashBackground: 941,
  };
  static const Map<String, int> coverSourceHeights = {
    coverHome: 800,
    coverSplash: 800,
    coverFoundation: 558,
    coverDamascus: 558,
    coverEye: 558,
    coverBusiness: 558,
    coverPlan: 558,
    artworkChess: 640,
    artworkHomeChessboardBackground: 724,
    artworkFoundationStrength: 640,
    artworkBrain: 640,
    artworkBusiness: 640,
    artworkSummit: 640,
    startupSplashBackground: 1672,
  };

  static const String logo = 'assets/svg/logo_life_game.svg';

  static const String navHome = 'assets/svg/nav_home.svg';
  static const String navFoundation = 'assets/svg/nav_foundation.svg';
  static const String navProfession = 'assets/svg/nav_profession.svg';
  static const String navBusiness = 'assets/svg/nav_business.svg';
  static const String navPlan = 'assets/svg/nav_plan.svg';

  static const List<String> navigationIcons = [
    navHome,
    navFoundation,
    navProfession,
    navBusiness,
    navPlan,
  ];

  static const String iconHome = 'assets/svg/icon_home.svg';
  static const String iconHeart = 'assets/svg/icon_heart.svg';
  static const String iconFoundation = 'assets/svg/icon_foundation.svg';
  static const String iconDiamond = 'assets/svg/icon_diamond.svg';
  static const String iconTrophy = 'assets/svg/icon_trophy.svg';
  static const String iconFlag = 'assets/svg/icon_flag.svg';
  static const String iconSettings = 'assets/svg/icon_settings.svg';
  static const String iconHelp = 'assets/svg/icon_help.svg';
  static const String iconLock = 'assets/svg/icon_lock.svg';
  static const String iconPause = 'assets/svg/icon_pause.svg';
  static const String iconPin = 'assets/svg/icon_pin.svg';
  static const String iconPlay = 'assets/svg/icon_play.svg';
  static const String iconRefresh = 'assets/svg/icon_refresh.svg';
  static const String iconShare = 'assets/svg/icon_share.svg';
  static const String iconEye = 'assets/svg/icon_eye.svg';
  static const String iconStats = 'assets/svg/icon_stats.svg';
  static const String iconStar = 'assets/svg/icon_star.svg';
  static const String iconBusiness = 'assets/svg/icon_business.svg';
  static const String iconTarget = 'assets/svg/icon_target.svg';
  static const String iconUser = 'assets/svg/icon_user.svg';
  static const String iconPlus = 'assets/svg/icon_plus.svg';
  static const String iconPlusCircle = 'assets/svg/icon_plus_circle.svg';
  static const String iconProfessionCompass =
      'assets/svg/icon_profession_compass.svg';
  static const String iconProfessionCode =
      'assets/svg/icon_profession_code.svg';
  static const String iconProfessionPen = 'assets/svg/icon_profession_pen.svg';
  static const String iconProfessionBriefcase =
      'assets/svg/icon_profession_briefcase.svg';
  static const String iconProfessionMedical =
      'assets/svg/icon_profession_medical.svg';
  static const String iconProfessionRuler =
      'assets/svg/icon_profession_ruler.svg';
  static const String iconTree = 'assets/svg/icon_tree.svg';
  static const String iconBookOpen = 'assets/svg/icon_book_open.svg';
  static const String iconWind = 'assets/svg/icon_wind.svg';
  static const String iconChart = 'assets/svg/icon_chart.svg';
  static const String iconSparkle = 'assets/svg/icon_sparkle.svg';
  static const String iconFlame = 'assets/svg/icon_flame.svg';
  static const String iconHistory = 'assets/svg/icon_history.svg';
  static const String iconCalendar = 'assets/svg/icon_calendar.svg';
  static const String iconBolt = 'assets/svg/icon_bolt.svg';
  static const String iconChevronLeft = 'assets/svg/icon_chevron_left.svg';
  static const String iconReplay = 'assets/svg/icon_replay.svg';
  static const String iconArrowRight = 'assets/svg/icon_arrow_right.svg';
  static const String iconCrown = 'assets/svg/icon_crown.svg';
  static const String iconShield = 'assets/svg/icon_shield.svg';

  static const String foundationDumbbell =
      'assets/svg/foundation_dumbbell.svg';
  static const String foundationTendons =
      'assets/svg/foundation_tendons.svg';
  static const String foundationHeart =
      'assets/svg/foundation_heart.svg';
  static const String foundationCardio =
      'assets/svg/foundation_cardio.svg';
  static const String foundationFlexibility =
      'assets/svg/foundation_flexibility.svg';

  static const String medalGold = 'assets/svg/medal_gold.svg';
  static const String medalSilver = 'assets/svg/medal_silver.svg';
  static const String medalBronze = 'assets/svg/medal_bronze.svg';
  static const String medalEmerald = 'assets/svg/medal_emerald.svg';
  static const String medalEbony = 'assets/svg/medal_ebony.svg';
  static const String medalAmethyst = 'assets/svg/medal_amethyst.svg';

  static const String inventorySkinClassicGold =
      'assets/inventory/skin_classic_gold.svg';
  static const String inventorySkinPlatinum =
      'assets/inventory/skin_platinum.svg';
  static const String inventorySkinEbony =
      'assets/inventory/skin_ebony.svg';
  static const String inventorySkinRoyal =
      'assets/inventory/skin_royal.svg';

  static const String defaultChessPieceSkin = 'classic_gold';


  static const Map<String, String> _chessPieceAssetPrefixes = {
    defaultChessPieceSkin: 'assets/pieces/',
  };

  static bool hasChessPieceSkin(String skinKey) =>
      _chessPieceAssetPrefixes.containsKey(skinKey);

  static String chessPiece(
    ChessPieceEnum piece, {
    String skinKey = defaultChessPieceSkin,
  }) {
    final prefix = _chessPieceAssetPrefixes[skinKey];
    if (prefix == null) {
      throw ArgumentError.value(
        skinKey,
        'skinKey',
        'No complete chess-piece artwork is bundled for this skin.',
      );
    }
    return '$prefix${piece.name}.png';
  }

  static const List<String> allBundledSvg = [
    'assets/svg/divider_crown.svg',
    'assets/svg/pattern_checker_gold.svg',
    inventorySkinClassicGold,
    inventorySkinPlatinum,
    inventorySkinEbony,
    inventorySkinRoyal,
    logo,
    ...navigationIcons,
    iconHome,
    iconHeart,
    iconFoundation,
    iconDiamond,
    iconTrophy,
    iconFlag,
    iconSettings,
    iconHelp,
    iconLock,
    iconPause,
    iconPin,
    iconPlay,
    iconRefresh,
    iconShare,
    iconEye,
    iconStats,
    iconStar,
    iconBusiness,
    iconTarget,
    iconUser,
    iconPlus,
    iconPlusCircle,
    iconProfessionCompass,
    iconProfessionCode,
    iconProfessionPen,
    iconProfessionBriefcase,
    iconProfessionMedical,
    iconProfessionRuler,
    iconTree,
    iconBookOpen,
    iconWind,
    iconChart,
    iconSparkle,
    iconFlame,
    iconHistory,
    iconCalendar,
    iconBolt,
    iconChevronLeft,
    iconReplay,
    iconArrowRight,
    iconCrown,
    iconShield,
    foundationDumbbell,
    foundationTendons,
    foundationHeart,
    foundationCardio,
    foundationFlexibility,
    medalGold,
    medalSilver,
    medalBronze,
    medalEmerald,
    medalEbony,
    medalAmethyst,
  ];

  static const List<String> allBundledPng = [
    'assets/png/icon_crown.png',
    'assets/png/icon_diamond.png',
    'assets/png/icon_eye.png',
    'assets/png/icon_flag.png',
    'assets/png/icon_heart.png',
    'assets/png/icon_help.png',
    'assets/png/icon_home.png',
    'assets/png/icon_lock.png',
    'assets/png/icon_pause.png',
    'assets/png/icon_pin.png',
    'assets/png/icon_play.png',
    'assets/png/icon_refresh.png',
    'assets/png/icon_settings.png',
    'assets/png/icon_share.png',
    'assets/png/icon_shield.png',
    'assets/png/icon_star.png',
    'assets/png/icon_stats.png',
    'assets/png/icon_trophy.png',
    'assets/png/logo_life_game.png',
    'assets/png/medal_amethyst.png',
    'assets/png/medal_bronze.png',
    'assets/png/medal_ebony.png',
    'assets/png/medal_emerald.png',
    'assets/png/medal_gold.png',
    'assets/png/medal_silver.png',
  ];

  static const List<String> allBundledPieces = [
    'assets/pieces/bishop.png',
    'assets/pieces/king.png',
    'assets/pieces/knight.png',
    'assets/pieces/pawn.png',
    'assets/pieces/queen.png',
    'assets/pieces/rook.png',
    'assets/pieces/piece_bishop.png',
    'assets/pieces/piece_king.png',
    'assets/pieces/piece_knight.png',
    'assets/pieces/piece_pawn.png',
    'assets/pieces/piece_queen.png',
    'assets/pieces/piece_rook.png',
  ];

  static const List<String> allBundledFonts = [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    'assets/fonts/PlayfairDisplay-Variable.ttf',
  ];

  static const List<String> allBundledCovers = [
    coverHome,
    coverSplash,
    coverFoundation,
    coverDamascus,
    coverEye,
    coverBusiness,
    coverPlan,
  ];

  static const List<String> allBundledArtwork = [
    artworkChess,
    artworkHomeChessboardBackground,
    artworkFoundationStrength,
    artworkBrain,
    artworkBusiness,
    artworkSummit,
    startupSplashBackground,
  ];
}

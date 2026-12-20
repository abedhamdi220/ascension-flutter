import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/constants/foundation_skills.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/home/presentation/widgets/level_up_overlay.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/skill_operation_feedback.dart';
import 'package:life_game/core/widgets/app_text_entry_dialog.dart';

class FoundationScreen extends StatelessWidget {
  const FoundationScreen({super.key});

  Future<void> _addSubskill(
      BuildContext context,
      List<SkillModel> roots, {
        String? initialRootId,
      }) async {
    if (roots.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AppBottomSheetSafeArea(
        child: _AddSubskillSheet(
          roots: roots,
          initialRootId: initialRootId,
        ),
      ),
    );
  }

  Future<void> _renameSubskill(BuildContext context, SkillModel skill) async {
    final strings = AppStrings.instance;
    final name = await AppTextEntryDialog.show(
      context,
      title: strings.stageThreeText('rename'),
      initialValue: skill.name,
      decoration: InputDecoration(
        labelText: strings.stageThreeText('enter_name'),
      ),
      cancelLabel: strings.stageThreeText('cancel'),
      saveLabel: strings.stageThreeText('save'),
      textCapitalization: TextCapitalization.sentences,
    );
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    try {
      await context.read<FoundationController>().renameSkill(
        skillId: skill.id,
        name: name,
      );
    } catch (error) {
      if (context.mounted) SkillOperationFeedback.show(context, error);
    }
  }

  Future<void> _deleteSubskill(BuildContext context, SkillModel skill) async {
    final strings = AppStrings.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.stageThreeText('confirm_delete')),
        content: Text(strings.stageThreeText('delete_skill_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.stageThreeText('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.stageThreeText('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<FoundationController>().deleteSubskill(skill.id);
    } catch (error) {
      if (context.mounted) SkillOperationFeedback.show(context, error);
    }
  }

  String _skillName(AppStrings strings, SkillModel skill) {
    for (final preset in FoundationSkills.all) {
      if (preset.systemKey == skill.systemKey) {
        return strings.presetName(preset.nameKey, skill.name);
      }
    }
    // Keep an unknown saved skill readable; never relabel it as the first preset.
    return skill.name;
  }

  Future<void> _addPoint(BuildContext context, SkillModel skill) async {
    await HapticFeedback.lightImpact();
    if (!context.mounted) return;
    try {
      final result =
          await context.read<FoundationController>().addSkillPoint(skill.id);
      if (context.mounted && result.didLevelUp) {
        await LevelUpOverlay.show(context, result);
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.instance.saveFailed)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final stageThreeText = strings.stageThreeText;
    final controller = context.watch<FoundationController>();
    final roots = controller.rootSkills;

    // Preserve the established aggregate calculation: the displayed level is
    // the floor of the root-skill average, and progress is their mean progress.
    final allSkills = <SkillModel>[
      ...roots,
      for (final root in roots) ...controller.childrenOf(root.id),
    ];
    final totalLevel = allSkills.isEmpty
        ? 1
        : (allSkills.fold<int>(
      0,
          (sum, skill) =>
      sum + SkillCurve.levelFor(controller.skillXp(skill.id)),
    ) /
        allSkills.length)
        .floor();
    final totalProgress = allSkills.isEmpty
        ? 0.0
        : allSkills.fold<double>(
      0,
          (sum, skill) =>
      sum + SkillCurve.progressFor(controller.skillXp(skill.id)),
    ) /
        allSkills.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(stageThreeText('foundation_title')),
        actions: [
          IconButton(
            tooltip: stageThreeText('profession_add_skill'),
            onPressed: roots.isEmpty
                ? null
                : () => _addSubskill(context, roots),
            icon: AppSvgIcon(
              AppAssets.iconPlus,
              size: AppSizes.iconM,
              semanticsLabel: stageThreeText('profession_add_skill'),
            ),
          ),
        ],
      ),
      body: ColoredBox(
        color: context.palette.background,
        child: SafeArea(
          child: AppContentWidth(
            maxWidth: 520,
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSizes.scale(12),
                AppSizes.scale(2),
                AppSizes.scale(12),
                AppSizes.scale(15),
              ),
              children: [
                _FoundationIntro(coreSkillCount: allSkills.length),
                SizedBox(height: AppSizes.scale(9)),
                const _FoundationHeroBanner(),
                SizedBox(height: AppSizes.scale(12)),
                _FoundationSummary(
                  level: totalLevel,
                  progress: totalProgress,
                ),
                SizedBox(height: AppSizes.scale(9)),
                const _FoundationSectionHeading(),
                SizedBox(height: AppSizes.scale(9)),
                for (var index = 0; index < allSkills.length; index++) ...[
                  _FoundationSkillCard(
                    skill: allSkills[index],
                    name: _skillName(strings, allSkills[index]),
                    onAddPoint: () => _addPoint(context, allSkills[index]),
                  ),
                  if (index < allSkills.length - 1)
                    SizedBox(height: AppSizes.scale(7)),
                ],
                if (allSkills.isNotEmpty) SizedBox(height: AppSizes.scale(9)),
                _AddFoundationSkillCard(
                  onTap: () => _addSubskill(context, roots),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FoundationIntro extends StatelessWidget {
  const _FoundationIntro({required this.coreSkillCount});

  final int coreSkillCount;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'BODY · STRENGTH · BALANCE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.end,
                style: textTheme.labelSmall?.copyWith(
                  color: isDark
                      ? AppColors.foundationIntroAccentDark
                      : AppColors.foundationIntroAccentLight,
                  fontSize: AppSizes.font(8, min: 8, max: 8),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.7,
                ),
              ),
              SizedBox(height: AppSizes.scale(2)),
              Text(
                'Build your foundation',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.end,
                style: textTheme.titleLarge?.copyWith(
                  color: isDark
                      ? AppColors.foundationIntroTitleDark
                      : AppColors.foundationIntroTitleLight,
                  fontFamily: 'PlayfairDisplay',
                  fontSize: AppSizes.font(15, min: 14, max: 16),
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        AppSizes.gapW10,
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: AppSizes.scale(110)),
          child: Text(
            '$coreSkillCount core skills',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            textDirection: TextDirection.ltr,
            style: textTheme.labelSmall?.copyWith(
              color: isDark
                  ? AppColors.foundationIntroMetaDark
                  : AppColors.foundationIntroMetaLight,
              fontSize: AppSizes.font(10, min: 10, max: 10),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _FoundationHeroBanner extends StatelessWidget {
  const _FoundationHeroBanner();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppSizes.scale(16));

    return Container(
      width: double.infinity,
      height: AppSizes.scale(116),
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: isDark
              ? AppColors.foundationBannerBorderDark
              : AppColors.foundationBannerBorderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.267),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: 0.86,
                child: ColorFiltered(
                  colorFilter: const ColorFilter.matrix([
                    0.884645, 0.168353, 0.016996, 0, -8.96,
                    0.050047, 1.002058, 0.016996, 0, -8.96,
                    0.050047, 0.168353, 0.851596, 0, -8.96,
                    0, 0, 0, 1, 0,
                  ]),
                  child: Image.asset(
                    AppAssets.artworkFoundationStrength,
                    fit: BoxFit.cover,
                    alignment: const Alignment(-0.32, 0),
                    errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: AppColors.foundationSummaryDarkStart,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    // V11.4 dark art copy is on the right; its overlay fades left.
                    begin: isDark ? Alignment.centerRight : Alignment.centerLeft,
                    end: isDark ? Alignment.centerLeft : Alignment.centerRight,
                    colors: isDark
                        ? [
                      AppColors.foundationBannerOverlayStart,
                      AppColors.foundationBannerOverlayMiddle,
                      AppColors.foundationBannerOverlayEnd,
                    ]
                        : [
                      AppColors.foundationBannerLightOverlayStart,
                      AppColors.foundationBannerLightOverlayMiddle,
                      AppColors.foundationBannerLightOverlayEnd,
                    ],
                    stops: isDark
                        ? const [0, 0.44, 1]
                        : const [0, 0.42, 1],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.scale(15),
                  vertical: AppSizes.scale(13),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // V11.4's reviewed photo-copy allows 88% of the content
                    // width for both title and supporting text.
                    final copyWidth = constraints.maxWidth * 0.88;
                    return Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        width: copyWidth,
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              SizedBox(
                                width: copyWidth,
                                child: Text(
                                  'FOUNDATION TRAINING',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textDirection: TextDirection.ltr,
                                  textAlign: TextAlign.end,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.foundationBannerEyebrow,
                                    fontSize: AppSizes.font(8, min: 8, max: 8),
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.75,
                                  ),
                                ),
                              ),
                              SizedBox(height: AppSizes.scale(5)),
                              SizedBox(
                                width: copyWidth,
                                child: Text(
                                  'Train strength & balance',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textDirection: TextDirection.ltr,
                                  textAlign: TextAlign.end,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: AppColors.foundationBannerTitle,
                                    fontFamily: 'PlayfairDisplay',
                                    fontSize: AppSizes.font(17, min: 15, max: 18),
                                    height: 1.2,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              SizedBox(height: AppSizes.scale(4)),
                              SizedBox(
                                width: copyWidth,
                                child: Text(
                                  'Build a stronger body, one session at a time',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textDirection: TextDirection.ltr,
                                  textAlign: TextAlign.end,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.foundationBannerSubtitle,
                                    fontSize: AppSizes.font(9, min: 8, max: 10),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoundationSummary extends StatelessWidget {
  const _FoundationSummary({required this.level, required this.progress});

  final int level;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final safeProgress = progress.isFinite
        ? progress.clamp(0.0, 1.0).toDouble()
        : 0.0;
    final percentage = (safeProgress * 100).round();
    final radius = BorderRadius.circular(AppSizes.scale(16));
    final backgroundColors = isDark
        ? [
      AppColors.foundationSummaryDarkStart,
      AppColors.foundationSummaryDarkMiddle,
      AppColors.foundationSummaryDarkEnd,
    ]
        : [
      AppColors.foundationSummaryLightStart,
      AppColors.foundationSummaryLightMiddle,
      AppColors.foundationSummaryLightEnd,
    ];
    final borderColor = isDark
        ? AppColors.foundationSummaryDarkBorder
        : AppColors.foundationSummaryLightBorder;
    final eyebrowColor = isDark
        ? AppColors.foundationSummaryDarkEyebrow
        : AppColors.foundationSummaryLightEyebrow;
    final levelColor = isDark
        ? AppColors.foundationSummaryDarkLevel
        : AppColors.foundationSummaryLightLevel;
    final progressTextColor = isDark
        ? AppColors.foundationSummaryDarkProgressText
        : AppColors.foundationSummaryLightProgressText;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: BoxConstraints(minHeight: AppSizes.scale(96)),
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.scale(12),
        vertical: AppSizes.scale(10),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: isDark
              ? const Alignment(-0.93, -0.37)
              : const Alignment(-0.97, -0.26),
          end: isDark
              ? const Alignment(0.93, 0.37)
              : const Alignment(0.97, 0.26),
          colors: backgroundColors,
          stops: isDark ? const [0, 0.66, 1] : const [0, 0.62, 1],
        ),
        borderRadius: radius,
        border: Border.all(color: borderColor),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.52,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.transparent,
                        AppColors.foundationSummaryOverlay,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _FoundationSummaryMark(
                assetPath: AppAssets.foundationDumbbell,
                size: AppSizes.scale(50),
                iconSize: AppSizes.scale(22),
              ),
              SizedBox(width: AppSizes.scale(10)),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'OVERALL FOUNDATION',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: textTheme.labelSmall?.copyWith(
                        color: eyebrowColor,
                        fontSize: AppSizes.font(8, min: 8, max: 8),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.7,
                      ),
                    ),
                    SizedBox(height: AppSizes.scale(4)),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'Level $level',
                          maxLines: 1,
                          style: textTheme.titleLarge?.copyWith(
                            color: levelColor,
                            fontFamily: 'PlayfairDisplay',
                            fontSize: AppSizes.font(24, min: 21, max: 24),
                            height: 1.05,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: AppSizes.scale(7)),
                        Text(
                          '$percentage% progress',
                          maxLines: 1,
                          style: textTheme.labelSmall?.copyWith(
                            color: progressTextColor,
                            fontSize: AppSizes.font(11, min: 11, max: 11),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppSizes.scale(6)),
                    AppProgressBar(
                      value: safeProgress,
                      height: AppSizes.scale(5),
                      trackColor: AppColors.foundationSummaryProgressTrack,
                      gradient: const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          AppColors.foundationSummaryProgressStart,
                          AppColors.foundationSummaryProgressEnd,
                        ],
                      ),
                      semanticLabel: 'Overall Foundation',
                    ),
                  ],
                ),
              ),
              SizedBox(width: AppSizes.scale(10)),
              _FoundationSummaryMark(
                assetPath: AppAssets.foundationCardio,
                size: AppSizes.scale(50),
                iconSize: AppSizes.scale(21),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FoundationSummaryMark extends StatelessWidget {
  const _FoundationSummaryMark({
    required this.assetPath,
    required this.size,
    required this.iconSize,
  });

  final String assetPath;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppSizes.scale(13));

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.foundationSummaryDarkMarkBackground
            : AppColors.foundationSummaryLightMarkBackground,
        borderRadius: radius,
        border: Border.all(
          color: isDark
              ? AppColors.foundationSummaryDarkMarkBorder
              : AppColors.foundationSummaryLightMarkBorder,
        ),
      ),
      alignment: Alignment.center,
      child: AppSvgIcon(
        assetPath,
        size: iconSize,
        color: isDark
            ? AppColors.foundationSummaryDarkMarkColor
            : AppColors.foundationSummaryLightMarkColor,
      ),
    );
  }
}

class _FoundationSectionHeading extends StatelessWidget {
  const _FoundationSectionHeading();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            'Your physical skills',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(
              color: isDark
                  ? AppColors.foundationSectionTitleDark
                  : AppColors.foundationSectionTitleLight,
              fontWeight: FontWeight.w700,
              fontSize: AppSizes.font(12, min: 12, max: 12),
            ),
          ),
        ),
        AppSizes.gapW8,
        Text(
          'Level · Progress',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textDirection: TextDirection.ltr,
          style: textTheme.labelSmall?.copyWith(
            color: isDark
                ? AppColors.foundationIntroMetaDark
                : AppColors.foundationIntroMetaLight,
            fontSize: AppSizes.font(10, min: 10, max: 10),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _AddSubskillSheet extends StatefulWidget {
  const _AddSubskillSheet({
    required this.roots,
    this.initialRootId,
  });

  final List<SkillModel> roots;
  final String? initialRootId;

  @override
  State<_AddSubskillSheet> createState() => _AddSubskillSheetState();
}

class _AddSubskillSheetState extends State<_AddSubskillSheet> {
  late final TextEditingController _nameController;
  late String _selectedRootId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    final candidate = widget.initialRootId;
    final hasCandidate =
        candidate != null && widget.roots.any((root) => root.id == candidate);
    _selectedRootId = hasCandidate ? candidate : widget.roots.first.id;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _saving = true);
    var saveCompleted = false;

    try {
      await context.read<FoundationController>().addSubskill(
        rootSkillId: _selectedRootId,
        name: name,
      );
      if (!mounted) return;

      saveCompleted = true;
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      SkillOperationFeedback.show(context, error);
    } finally {
      // Do not schedule a rebuild while the sheet is already being popped.
      if (mounted && !saveCompleted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = (viewportHeight - bottomInset)
        .clamp(0.0, viewportHeight)
        .toDouble();

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: availableHeight * 0.85),
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSizes.s16,
              AppSizes.s16,
              AppSizes.s16,
              AppSizes.s28,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.stageThreeText('profession_add_skill'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                AppSizes.gapH16,
                TextField(
                  controller: _nameController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: strings.stageThreeText(
                      'foundation_subskill_name',
                    ),
                  ),
                ),
                AppSizes.gapH16,
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: _saving
                      ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    disabledBackgroundColor: Theme.of(context).colorScheme.primary,
                    disabledForegroundColor: Theme.of(context).colorScheme.onPrimary,
                  )
                      : null,
                  child: _saving
                      ? AppButtonLoadingIndicator(
                    color: Theme.of(context).colorScheme.onPrimary,
                    size: AppSizes.scale(18),
                  )
                      : Text(strings.stageThreeText('save')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FoundationSkillCard extends StatelessWidget {
  const _FoundationSkillCard({
    required this.skill,
    required this.name,
    required this.onAddPoint,
  });

  final SkillModel skill;
  final String name;
  final VoidCallback onAddPoint;

  String get _iconAsset {
    final key = (skill.systemKey ?? name).toLowerCase();
    if (key.contains('muscle')) return AppAssets.foundationDumbbell;
    if (key.contains('tendon')) return AppAssets.foundationTendons;
    if (key.contains('heart')) return AppAssets.foundationHeart;
    if (key.contains('cardio')) return AppAssets.foundationCardio;
    if (key.contains('flex')) return AppAssets.foundationFlexibility;
    return AppAssets.iconStar;
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<FoundationController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final xp = controller.skillXp(skill.id);
    final level = SkillCurve.levelFor(xp);
    final progress = SkillCurve.progressFor(xp);
    final safeProgress = progress.isFinite
        ? progress.clamp(0.0, 1.0).toDouble()
        : 0.0;
    final currentXp = SkillCurve.currentLevelXp(xp);
    final requiredXp = SkillCurve.xpRequiredForNextLevel(xp);
    final radius = BorderRadius.circular(AppSizes.scale(13));
    final cardBackground = isDark
        ? AppColors.foundationSkillDarkBackground
        : AppColors.foundationSkillLightBackground;
    final cardBorder = isDark
        ? AppColors.foundationSkillDarkBorder
        : AppColors.foundationSkillLightBorder;
    final titleColor = isDark
        ? AppColors.foundationSkillDarkTitle
        : AppColors.foundationSkillLightTitle;
    final metaColor = isDark
        ? AppColors.foundationSkillDarkMeta
        : AppColors.foundationSkillLightMeta;
    final pointsColor = isDark
        ? AppColors.foundationSkillDarkPoints
        : AppColors.foundationSkillLightPoints;
    final iconBackground = isDark
        ? AppColors.foundationSkillDarkIconBackground
        : AppColors.foundationSkillLightIconBackground;
    final iconBorder = isDark
        ? AppColors.foundationSkillDarkIconBorder
        : AppColors.foundationSkillLightIconBorder;
    final iconColor = isDark
        ? AppColors.foundationSkillDarkIcon
        : AppColors.foundationSkillLightIcon;
    final barTrack = isDark
        ? AppColors.foundationSkillDarkTrack
        : AppColors.foundationSkillLightTrack;
    final barStart = isDark
        ? AppColors.foundationSkillDarkProgressStart
        : AppColors.foundationSkillLightProgressStart;
    final barEnd = isDark
        ? AppColors.foundationSkillDarkProgressEnd
        : AppColors.foundationSkillLightProgressEnd;

    return Container(
      constraints: BoxConstraints(minHeight: AppSizes.scale(58)),
      decoration: BoxDecoration(
        color: cardBackground,
        borderRadius: radius,
        border: Border.all(color: cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSizes.scale(10),
            AppSizes.scale(9),
            AppSizes.scale(10),
            AppSizes.scale(9),
          ),
          child: Row(
            children: [
              Container(
                width: AppSizes.scale(34),
                height: AppSizes.scale(34),
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(AppSizes.scale(11)),
                  border: Border.all(color: iconBorder),
                ),
                alignment: Alignment.center,
                child: AppSvgIcon(
                  _iconAsset,
                  size: AppSizes.scale(17),
                  color: iconColor,
                ),
              ),
              SizedBox(width: AppSizes.scale(10)),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                              color: titleColor,
                              fontSize: AppSizes.font(11, min: 10, max: 12),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        AppSizes.gapW8,
                        Text(
                          'Lv $level',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: TextDirection.ltr,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                            color: isDark
                                ? AppColors.foundationIntroMetaDark
                                : AppColors.foundationIntroMetaLight,
                            fontSize: AppSizes.font(10, min: 10, max: 10),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppSizes.scale(6)),
                    AppProgressBar(
                      value: safeProgress,
                      height: AppSizes.scale(4),
                      trackColor: barTrack,
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [barStart, barEnd],
                      ),
                      semanticLabel: name,
                    ),
                    SizedBox(height: AppSizes.scale(2)),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Skill points',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                              color: metaColor,
                              fontSize: AppSizes.font(8, min: 8, max: 8),
                            ),
                          ),
                        ),
                        Text(
                          '$currentXp/$requiredXp',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          textDirection: TextDirection.ltr,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                            color: pointsColor,
                            fontSize: AppSizes.font(8, min: 8, max: 8),
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: AppSizes.scale(8)),
              _FoundationAddPointButton(
                tooltip: '+1',
                onPressed: onAddPoint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FoundationSubskillTile extends StatelessWidget {
  const _FoundationSubskillTile({
    required this.skill,
    required this.onAddPoint,
  });

  final SkillModel skill;
  final VoidCallback onAddPoint;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final controller = context.watch<FoundationController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final xp = controller.skillXp(skill.id);
    final level = SkillCurve.levelFor(xp);
    final progress = SkillCurve.progressFor(xp);
    final safeProgress = progress.isFinite
        ? progress.clamp(0.0, 1.0).toDouble()
        : 0.0;
    final radius = BorderRadius.circular(AppSizes.scale(11));
    final background = isDark
        ? AppColors.foundationSkillDarkBackground.withValues(alpha: 0.72)
        : AppColors.foundationSkillLightBackground.withValues(alpha: 0.85);
    final borderColor = isDark
        ? AppColors.foundationSkillDarkBorder
        : AppColors.foundationSkillLightBorder;
    final titleColor = isDark
        ? AppColors.foundationSkillDarkTitle
        : AppColors.foundationSkillLightTitle;
    final metaColor = isDark
        ? AppColors.foundationIntroMetaDark
        : AppColors.foundationIntroMetaLight;

    return Padding(
      padding: EdgeInsetsDirectional.only(start: AppSizes.scale(16)),
      child: Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: radius,
          border: Border.all(color: borderColor),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSizes.scale(10),
              AppSizes.scale(7),
              AppSizes.scale(8),
              AppSizes.scale(7),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              skill.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: titleColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          AppSizes.gapW8,
                          Text(
                            'Lv $level',
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: metaColor,
                              fontSize: AppSizes.font(10, min: 9, max: 10),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppSizes.scale(4)),
                      AppProgressBar(
                        value: safeProgress,
                        height: AppSizes.scale(3),
                        trackColor: isDark
                            ? AppColors.foundationSkillDarkTrack
                            : AppColors.foundationSkillLightTrack,
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: isDark
                              ? [
                            AppColors.foundationSkillDarkProgressStart,
                            AppColors.foundationSkillDarkProgressEnd,
                          ]
                              : [
                            AppColors.foundationSkillLightProgressStart,
                            AppColors.foundationSkillLightProgressEnd,
                          ],
                        ),
                        semanticLabel: skill.name,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: AppSizes.scale(8)),
                _FoundationAddPointButton(
                  tooltip: '+1',
                  onPressed: onAddPoint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FoundationAddPointButton extends StatelessWidget {
  const _FoundationAddPointButton({
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonBg = isDark
        ? AppColors.foundationSkillDarkIconBackground
        : AppColors.foundationSkillLightIconBackground;
    final buttonBorder = isDark
        ? AppColors.foundationSkillDarkIconBorder
        : AppColors.foundationSkillLightIconBorder;
    final iconColor = isDark
        ? AppColors.foundationSkillDarkIcon
        : AppColors.foundationSkillLightIcon;
    final radius = BorderRadius.circular(AppSizes.scale(10));

    return Tooltip(
      message: tooltip,
      child: Material(
        color: buttonBg,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            width: AppSizes.scale(34),
            height: AppSizes.scale(34),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: buttonBorder),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.add_rounded,
              size: AppSizes.scale(20),
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _FoundationMenuOption {
  const _FoundationMenuOption({
    required this.value,
    required this.label,
    required this.icon,
    this.isDestructive = false,
  });

  final String value;
  final String label;
  final IconData icon;
  final bool isDestructive;
}

class _FoundationOptionsMenu extends StatelessWidget {
  const _FoundationOptionsMenu({
    required this.tooltip,
    required this.items,
    required this.onSelected,
  });

  final String tooltip;
  final List<_FoundationMenuOption> items;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonBg = isDark
        ? AppColors.foundationSkillDarkIconBackground
        : AppColors.foundationSkillLightIconBackground;
    final buttonBorder = isDark
        ? AppColors.foundationSkillDarkIconBorder
        : AppColors.foundationSkillLightIconBorder;
    final iconColor = isDark
        ? AppColors.foundationSkillDarkIcon
        : AppColors.foundationSkillLightIcon;
    final menuBg = isDark
        ? AppColors.foundationSkillDarkBackground
        : AppColors.foundationSkillLightBackground;
    final menuBorder = isDark
        ? AppColors.foundationSkillDarkBorder
        : AppColors.foundationSkillLightBorder;
    final textColor = isDark
        ? AppColors.foundationSkillDarkTitle
        : AppColors.foundationSkillLightTitle;
    final errorColor = Theme.of(context).colorScheme.error;

    return PopupMenuButton<String>(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      elevation: 6,
      color: menuBg,
      offset: Offset(0, AppSizes.scale(38)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.scale(12)),
        side: BorderSide(color: menuBorder),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => items
          .map(
            (item) => PopupMenuItem<String>(
          value: item.value,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                item.icon,
                size: AppSizes.scale(18),
                color: item.isDestructive ? errorColor : iconColor,
              ),
              SizedBox(width: AppSizes.scale(10)),
              Flexible(
                child: Text(
                  item.label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: item.isDestructive ? errorColor : textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      )
          .toList(growable: false),
      child: Container(
        width: AppSizes.scale(34),
        height: AppSizes.scale(34),
        decoration: BoxDecoration(
          color: buttonBg,
          borderRadius: BorderRadius.circular(AppSizes.scale(10)),
          border: Border.all(color: buttonBorder),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.more_vert_rounded,
          size: AppSizes.scale(18),
          color: iconColor,
        ),
      ),
    );
  }
}

class _AddFoundationSkillCard extends StatelessWidget {
  const _AddFoundationSkillCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.foundationAddDarkBackground
        : AppColors.foundationAddLightBackground;
    final borderColor = isDark
        ? AppColors.foundationAddDarkBorder
        : AppColors.foundationAddLightBorder;
    final foreground = isDark
        ? AppColors.foundationAddDarkText
        : AppColors.foundationAddLightText;
    final radius = BorderRadius.circular(AppSizes.scale(12));

    return CustomPaint(
      foregroundPainter: _DashedRoundedBorderPainter(
        color: borderColor,
        radius: AppSizes.scale(12),
      ),
      child: Material(
        color: background,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.scale(9),
                  vertical: AppSizes.scale(9),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppSvgIcon(
                      AppAssets.iconPlus,
                      size: AppSizes.scale(15),
                      color: foreground,
                    ),
                    SizedBox(width: AppSizes.scale(7)),
                    Flexible(
                      child: Text(
                        AppStrings.instance.stageThreeText('profession_add_skill'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: foreground,
                          fontSize: AppSizes.font(11, min: 10, max: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

}

class _DashedRoundedBorderPainter extends CustomPainter {
  const _DashedRoundedBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final borderRect = rect.deflate(0.75);
    final borderPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(borderRect, Radius.circular(radius)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final dashedPath = Path();

    for (final metric in borderPath.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 4).clamp(0.0, metric.length).toDouble();
        dashedPath.addPath(metric.extractPath(distance, end), Offset.zero);
        distance += 7;
      }
    }
    canvas.drawPath(dashedPath, paint);
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
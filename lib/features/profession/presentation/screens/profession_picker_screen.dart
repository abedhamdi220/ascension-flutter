import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/constants/profession_presets.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_backdrop.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/app_text_entry_dialog.dart';
import 'package:life_game/core/widgets/skill_operation_feedback.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/profession/presentation/screens/profession_screen.dart';

class ProfessionTab extends StatefulWidget {
  const ProfessionTab({super.key});

  @override
  State<ProfessionTab> createState() => _ProfessionTabState();
}

class _ProfessionTabState extends State<ProfessionTab> {
  bool _isRecoveringPreset = true;
  Object? _recoveryError;
  ProfessionController? _observedController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = context.read<ProfessionController>();
    if (identical(_observedController, controller)) return;
    _observedController?.removeListener(_handleControllerChanged);
    _observedController = controller;
    controller.addListener(_handleControllerChanged);
  }

  void _handleControllerChanged() {
    final current = _observedController?.profession;
    if (!mounted ||
        _isRecoveringPreset ||
        _recoveryError != null ||
        current == null ||
        current.presetKey == null ||
        current.presetTreeInitialized) {
      return;
    }
    setState(() => _isRecoveringPreset = true);
    unawaited(_recoverPresetTree());
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_recoverPresetTree());
    });
  }

  @override
  void dispose() {
    _observedController?.removeListener(_handleControllerChanged);
    super.dispose();
  }

  Future<void> _recoverPresetTree() async {
    try {
      await context.read<ProfessionController>().ensureCurrentPresetTree();
      if (mounted) setState(() => _recoveryError = null);
    } catch (error) {
      if (mounted) setState(() => _recoveryError = error);
    } finally {
      if (mounted) setState(() => _isRecoveringPreset = false);
    }
  }

  void _retryRecovery() {
    if (_isRecoveringPreset) return;
    setState(() {
      _isRecoveringPreset = true;
      _recoveryError = null;
    });
    unawaited(_recoverPresetTree());
  }

  @override
  Widget build(BuildContext context) {
    final profession = context.watch<ProfessionController>().profession;
    if (_isRecoveringPreset) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_recoveryError != null) {
      return Scaffold(
        backgroundColor: context.palette.background,
        appBar: AppBar(
          backgroundColor: context.palette.background,
          surfaceTintColor: Colors.transparent,
          title: Text(AppStrings.instance.stageThreeText('profession_title')),
        ),
        body: Center(
          child: Padding(
            padding: AppSizes.screenPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber_rounded, size: 36),
                AppSizes.gapH12,
                const Text(
                  'Your professional skill tree could not be restored.',
                  textAlign: TextAlign.center,
                ),
                AppSizes.gapH12,
                FilledButton.icon(
                  onPressed: _retryRecovery,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return profession == null
        ? const ProfessionPickerScreen()
        : const ProfessionScreen();
  }
}

class ProfessionPickerScreen extends StatefulWidget {
  const ProfessionPickerScreen({super.key});

  @override
  State<ProfessionPickerScreen> createState() => _ProfessionPickerScreenState();
}

class _ProfessionPickerScreenState extends State<ProfessionPickerScreen> {
  late String _selectedPresetKey = ProfessionPresets.all.first.presetKey;
  bool _isCreating = false;

  Future<void> _createSelected() async {
    if (_isCreating) return;
    setState(() => _isCreating = true);
    try {
      await context.read<ProfessionController>().createFromPreset(
        _selectedPresetKey,
      );
    } catch (error) {
      if (mounted) {
        SkillOperationFeedback.show(context, error);
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _createCustom() async {
    final strings = AppStrings.instance;
    try {
      final name = await AppTextEntryDialog.show(
        context,
        title: strings.stageThreeText('profession_custom'),
        decoration: InputDecoration(
          labelText: strings.stageThreeText('profession_custom_hint'),
        ),
        cancelLabel: strings.stageThreeText('cancel'),
        saveLabel: strings.stageThreeText('save'),
        textCapitalization: TextCapitalization.words,
      );
      if (name == null || name.trim().isEmpty || !mounted) return;
      await context.read<ProfessionController>().createCustomProfession(name);
    } catch (error) {
      if (mounted) {
        SkillOperationFeedback.show(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    const presets = ProfessionPresets.all;
    final visuals = Theme.of(context).brightness == Brightness.dark
        ? AppColors.professionDark
        : AppColors.professionLight;
    final selectedPreset = presets.firstWhere(
      (preset) => preset.presetKey == _selectedPresetKey,
      orElse: () => presets.first,
    );
    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.8)
        .toDouble();
    final cardExtent = (78 * textScale).clamp(78.0, 148.0).toDouble();
    final isCompactLayout = MediaQuery.sizeOf(context).width <= 420;

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        centerTitle: false,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSvgIcon(
              AppAssets.iconArrowRight,
              size: 24,
              color: visuals.accent,
            ),
            const SizedBox(width: 8),
            Text(
              strings.stageThreeText('profession_title'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontFamily: AppFontFamilies.brand,
                fontSize: 21,
                letterSpacing: 0.05,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      body: AppBackdrop(
        child: SafeArea(
          top: false,
          child: AppContentWidth(
            maxWidth: 520,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AppSizes.scale(12),
                      AppSizes.s8,
                      AppSizes.scale(12),
                      AppSizes.s16,
                    ),
                    children: [
                      _buildHero(context, visuals),
                      const SizedBox(height: 9),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              strings.stageThreeText('profession_choose'),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    letterSpacing: 0.1,
                                    color: visuals.sectionTitle,
                                  ),
                            ),
                          ),
                          Text(
                            '${presets.length} curated paths',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: visuals.muted,
                                  fontSize: 10,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      GridView.builder(
                          itemCount: presets.length,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: AppSizes.s8,
                                mainAxisSpacing: AppSizes.s8,
                                mainAxisExtent: cardExtent,
                              ),
                          itemBuilder: (context, index) {
                            final preset = presets[index];
                            final selected =
                                preset.presetKey == _selectedPresetKey;
                            final name = strings.presetName(
                              preset.presetKey,
                              preset.name,
                            );
                            return _ProfessionOptionCard(
                              name: name,
                              description: _professionDescription(
                                preset.presetKey,
                              ),
                              iconAsset: _professionIconAsset(
                                preset.presetKey,
                              ),
                              selected: selected,
                              visuals: visuals,
                              compact: isCompactLayout,
                              onTap: () => setState(
                                () => _selectedPresetKey = preset.presetKey,
                              ),
                            );
                          },
                        ),
                      const SizedBox(height: 9),
                      _buildSelectedPath(
                        strings.presetName(
                          selectedPreset.presetKey,
                          selectedPreset.name,
                        ),
                        visuals,
                      ),
                      const SizedBox(height: 9),
                      _buildCustomProfessionButton(visuals),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSizes.scale(12),
                    AppSizes.s8,
                    AppSizes.scale(12),
                    AppSizes.s16,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: context.palette.goldGradient,
                      border: Border.all(
                        color: visuals.actionBorder,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: visuals.actionShadow,
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _isCreating ? null : _createSelected,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          disabledBackgroundColor: Colors.transparent,
                          foregroundColor: context.palette.onPrimary,
                          disabledForegroundColor: context.palette.onPrimary,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          side: BorderSide.none,
                          minimumSize: const Size.fromHeight(
                            AppSizes.minimumInteractiveDimension,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          textStyle: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isCreating
                            ? AppButtonLoadingIndicator(
                                color: context.palette.onPrimary,
                                size: AppSizes.scale(18),
                              )
                            : Text(strings.startJourney),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero(
    BuildContext context,
    AppProfessionPalette visuals,
  ) {
    return Container(
      constraints: const BoxConstraints(minHeight: 146),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: visuals.heroGradient,
        border: Border.all(color: visuals.heroBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          if (Theme.of(context).brightness == Brightness.dark)
            Positioned(
              left: 10,
              top: 0,
              bottom: 0,
              width: 116,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 0.75,
                      colors: [AppColors.professionSelectionGlow, Colors.transparent],
                      stops: [0.0, 0.65],
                    ),
                  ),
                ),
              ),
            ),
          Row(
            textDirection: TextDirection.ltr,
            children: [
              SizedBox(
                width: 72,
                child: Center(
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      gradient: visuals.emblemGradient,
                      border: Border.all(color: visuals.emblemBorder),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.31),
                          blurRadius: 16,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: AppSvgIcon(
                      AppAssets.iconProfessionCompass,
                      size: 31,
                      color: visuals.accent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR NEXT CHAPTER',
                      textAlign: TextAlign.left,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: visuals.eyebrow,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Build your professional identity',
                      textAlign: TextAlign.left,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: visuals.heroTitle,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Choose the path you want to master. Each profession has its own skill map.',
                      textAlign: TextAlign.left,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: visuals.heroSubtitle,
                        fontSize: 9,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedPath(String selectedName, AppProfessionPalette visuals) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(11, 9, 11, 9),
      decoration: BoxDecoration(
        color: visuals.summaryBackground,
        border: Border.all(color: visuals.summaryBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(
            'Selected path',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: visuals.summaryText,
              fontSize: 10,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              selectedName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: visuals.selectedText,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomProfessionButton(AppProfessionPalette visuals) {
    final strings = AppStrings.instance;
    final radius = BorderRadius.circular(12);
    return CustomPaint(
      foregroundPainter: _DashedRoundedBorderPainter(
        color: visuals.customBorder,
        radius: 12,
      ),
      child: Material(
        color: visuals.customBackground,
        borderRadius: radius,
        child: InkWell(
          onTap: _createCustom,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppSvgIcon(
                      AppAssets.iconPlus,
                      size: 15,
                      color: visuals.accent,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      strings.stageThreeText('profession_custom'),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: visuals.customText,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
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

String _professionIconAsset(String key) => switch (key) {
  'tour_guide' => AppAssets.iconProfessionCompass,
  'programmer' => AppAssets.iconProfessionCode,
  'designer' => AppAssets.iconProfessionPen,
  'entrepreneur' => AppAssets.iconProfessionBriefcase,
  'doctor' => AppAssets.iconProfessionMedical,
  'engineer' => AppAssets.iconProfessionRuler,
  _ => AppAssets.iconProfessionBriefcase,
};

String _professionDescription(String key) => switch (key) {
  'tour_guide' => 'Storytelling & culture',
  'programmer' => 'Engineering & systems',
  'designer' => 'Visual & user experience',
  'entrepreneur' => 'Business & leadership',
  'doctor' => 'Clinical knowledge',
  'engineer' => 'Design & analysis',
  _ => 'Professional development',
};

class _ProfessionOptionCard extends StatelessWidget {
  const _ProfessionOptionCard({
    required this.name,
    required this.description,
    required this.iconAsset,
    required this.selected,
    required this.visuals,
    required this.compact,
    required this.onTap,
  });

  final String name;
  final String description;
  final String iconAsset;
  final bool selected;
  final AppProfessionPalette visuals;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(13);
    return Semantics(
      button: true,
      selected: selected,
      label: '$name. $description',
      child: Container(
          decoration: BoxDecoration(
            color: selected
                ? visuals.selectedCardBackground
                : visuals.cardBackground,
            border: Border.all(
              color: selected
                  ? visuals.selectedCardBorder
                  : visuals.cardBorder,
            ),
            borderRadius: radius,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Stack(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 7 : 10,
                      vertical: compact ? 8 : 9,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: visuals.glyphBackground,
                            border: Border.all(color: visuals.glyphBorder),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: AppSvgIcon(
                            iconAsset,
                            size: 18,
                            color: visuals.accent,
                          ),
                        ),
                        SizedBox(width: compact ? 6 : 8),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: visuals.cardTitle,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                    ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: visuals.cardSubtitle,
                                      fontSize: 8,
                                      height: 1.35,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    PositionedDirectional(
                      top: 7,
                      end: 7,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: visuals.selectionAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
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
    const strokeWidth = 1.2;
    const dashLength = 5.0;
    const dashGap = 3.5;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashLength)
            .clamp(0.0, metric.length)
            .toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
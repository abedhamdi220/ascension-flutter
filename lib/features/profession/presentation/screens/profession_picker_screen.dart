import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/profession/domain/profession_presets.dart';
import 'package:life_game/core/widgets/app_backdrop.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/app_text_entry_dialog.dart';
import 'package:life_game/core/widgets/skill_operation_feedback.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/profession/presentation/screens/profession_screen.dart';
import 'package:life_game/features/profession/presentation/theme/profession_palette.dart';
import 'package:life_game/features/profession/presentation/widgets/profession_picker_widgets.dart';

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
          title: Text(AppStrings.instance.professionTitle),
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
        title: strings.professionCustom,
        decoration: InputDecoration(labelText: strings.professionCustomHint),
        cancelLabel: strings.commonCancel,
        saveLabel: strings.commonSave,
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
        ? ProfessionPalettes.dark
        : ProfessionPalettes.light;
    final selectedPreset = presets.firstWhere(
      (preset) => preset.presetKey == _selectedPresetKey,
      orElse: () => presets.first,
    );
    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.8)
        .toDouble();
    final cardExtent = (78 * textScale).clamp(78.0, 148.0).toDouble();
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final isCompactLayout = viewportWidth <= 420;
    final useSingleColumn = viewportWidth <= 340 || textScale >= 1.6;

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        centerTitle: false,
        title: Row(
          children: [
            AppSvgIcon(
              AppAssets.iconArrowRight,
              size: 24,
              color: visuals.accent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                strings.professionTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontFamily: AppFontFamilies.brand,
                  fontSize: 21,
                  letterSpacing: 0.05,
                  fontWeight: FontWeight.w700,
                ),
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
                      ProfessionPickerHero(visuals: visuals),
                      const SizedBox(height: 9),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              strings.professionChoose,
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
                                ?.copyWith(color: visuals.muted, fontSize: 10),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      GridView.builder(
                        itemCount: presets.length,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: useSingleColumn ? 1 : 2,
                          crossAxisSpacing: AppSizes.s8,
                          mainAxisSpacing: AppSizes.s8,
                          mainAxisExtent: useSingleColumn
                              ? (cardExtent + 12).clamp(90.0, 160.0)
                              : cardExtent,
                        ),
                        itemBuilder: (context, index) {
                          final preset = presets[index];
                          final selected =
                              preset.presetKey == _selectedPresetKey;
                          final name = strings.presetName(
                            preset.presetKey,
                            preset.name,
                          );
                          return ProfessionOptionCard(
                            name: name,
                            description: professionDescription(
                              preset.presetKey,
                            ),
                            iconAsset: professionIconAsset(preset.presetKey),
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
                      ProfessionSelectedPath(
                        selectedName: strings.presetName(
                          selectedPreset.presetKey,
                          selectedPreset.name,
                        ),
                        visuals: visuals,
                      ),
                      const SizedBox(height: 9),
                      ProfessionCustomProfessionButton(
                        visuals: visuals,
                        onTap: _createCustom,
                      ),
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
                      border: Border.all(color: visuals.actionBorder),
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
}

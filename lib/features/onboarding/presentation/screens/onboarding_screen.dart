import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:life_game/app/app_entry_policy.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/domain/age_calculator.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/chess_piece_widget.dart';
import 'package:life_game/features/onboarding/presentation/controllers/profile_controller.dart';
import 'package:life_game/features/onboarding/presentation/theme/onboarding_theme.dart';
import 'package:life_game/features/onboarding/presentation/widgets/onboarding_cycle_chip.dart';
import 'package:life_game/features/onboarding/presentation/widgets/onboarding_dots.dart';
import 'package:life_game/features/onboarding/presentation/widgets/onboarding_page_content.dart';
import 'package:life_game/features/onboarding/presentation/widgets/onboarding_progress_fact.dart';
import 'package:life_game/features/profile/presentation/controllers/inventory_controller.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    required this.onCompleted,
    this.isReplay = false,
    super.key,
  });

  final VoidCallback onCompleted;
  final bool isReplay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final GlobalKey<FormState> _profileFormKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  DateTime? _birthDate;
  int _page = 0;
  bool _isFinishing = false;
  bool _isPageTransitioning = false;

  bool get _readOnlyReplay => widget.isReplay;

  ThemeData? _cachedOnboardingTheme;
  ThemeData? _cachedOnboardingBaseTheme;
  AppPalette? _cachedOnboardingPalette;
  double? _cachedOnboardingScaleFactor;

  ThemeData _resolveOnboardingTheme(ThemeData baseTheme, AppPalette palette) {
    final scaleFactor = AppSizes.scaleFactor;
    if (!identical(_cachedOnboardingBaseTheme, baseTheme) ||
        !identical(_cachedOnboardingPalette, palette) ||
        _cachedOnboardingScaleFactor != scaleFactor) {
      _cachedOnboardingBaseTheme = baseTheme;
      _cachedOnboardingPalette = palette;
      _cachedOnboardingScaleFactor = scaleFactor;
      _cachedOnboardingTheme = OnboardingTheme.build(baseTheme, palette);
    }

    return _cachedOnboardingTheme!;
  }

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileController>().profile;
    _nameController = TextEditingController(text: profile?.name ?? '');
    if (profile != null) {
      _birthDate = AgeCalculator.tryFromDayKey(profile.birthDay);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _selectBirthDate() async {
    FocusScope.of(context).unfocus();
    final clock = context.read<GuardedClock>();
    final now = clock.now();
    final currentTheme = Theme.of(context);
    final palette = OnboardingTheme.paletteFor(currentTheme.brightness);
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? now,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: AppStrings.instance.birthDate,
      builder: (context, child) => Theme(
        data: _resolveOnboardingTheme(currentTheme, palette),
        child: child!,
      ),
    );
    if (selected != null && mounted) setState(() => _birthDate = selected);
  }

  Future<void> _moveToPage(int page) async {
    if (_isPageTransitioning || !_pageController.hasClients) return;
    setState(() => _isPageTransitioning = true);
    try {
      await _pageController.animateToPage(
        page,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    } finally {
      if (mounted) setState(() => _isPageTransitioning = false);
    }
  }

  Future<void> _skipStep() async {
    // The product permits skipping the optional idea page only. Name and
    // birth date are required before entering the main application.
    if (!OnboardingPolicy.canSkipPage(_page) || _isFinishing) return;
    await _moveToPage(OnboardingPolicy.skipDestination(_page));
  }

  Future<void> _next() async {
    if (_isFinishing || _isPageTransitioning) return;
    if (_page == 0) {
      await _moveToPage(1);
      return;
    }

    if (_page == 1) {
      if (!_readOnlyReplay) {
        final formState = _profileFormKey.currentState;
        if (formState == null || !formState.validate()) return;
      }
      if (!_readOnlyReplay && _birthDate == null) {
        _showMessage(AppStrings.instance.birthDateRequired);
        return;
      }
      await _moveToPage(2);
      return;
    }

    await _finish();
  }

  Future<void> _finish() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    try {
      // Resolve dependencies before awaiting so BuildContext is never used
      // across an asynchronous gap.
      final profileController = context.read<ProfileController>();
      final preferencesManager = context.read<PreferencesManager>();
      if (!_readOnlyReplay) {
        await profileController.saveProfile(
          name: _nameController.text,
          birthDate: _birthDate!,
        );
      }
      await preferencesManager.setOnboardingComplete(true);
      if (mounted) widget.onCompleted();
    } catch (error) {
      if (mounted) _showMessage(AppStrings.instance.saveFailed);
    } finally {
      if (mounted) setState(() => _isFinishing = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final selectedSkin = context.select<InventoryController, String?>(
      (controller) => controller.selectedSkin,
    );
    final baseTheme = Theme.of(context);
    final palette = OnboardingTheme.paletteFor(baseTheme.brightness);
    final onboardingTheme = _resolveOnboardingTheme(baseTheme, palette);

    return Theme(
      data: onboardingTheme,
      child: Builder(
        builder: (themedContext) {
          return Scaffold(
            backgroundColor: palette.background,
            body: DecoratedBox(
              decoration: BoxDecoration(
                gradient: baseTheme.brightness == Brightness.light
                    ? AppColors.onboardingLightBackgroundGradient
                    : RadialGradient(
                        center: Alignment.topCenter,
                        radius: 1.15,
                        colors: [
                          palette.primary.withValues(alpha: 0.055),
                          palette.background,
                        ],
                        stops: const [0, 0.68],
                      ),
              ),
              child: SafeArea(
                child: AppContentWidth(
                  maxWidth: 520,
                  child: Padding(
                    padding: AppSizes.screenPadding,
                    child: Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: AppSizes.scale(10)),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: palette.outline.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: EdgeInsets.only(
                                bottom: AppSizes.scale(12),
                              ),
                              child: Row(
                                children: [
                                  Semantics(
                                    label: strings.onboardingStep(_page + 1),
                                    child: Text(
                                      '${_page + 1} / 3',
                                      textDirection: TextDirection.ltr,
                                      style: Theme.of(themedContext)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            color: palette.muted,
                                            fontSize: AppSizes.font(
                                              14,
                                              min: 13,
                                              max: 14,
                                            ),
                                            fontWeight: FontWeight.w400,
                                            letterSpacing: 0.2,
                                          ),
                                    ),
                                  ),
                                  const Spacer(),
                                  if (OnboardingPolicy.canSkipPage(_page))
                                    TextButton(
                                      onPressed: _isPageTransitioning
                                          ? null
                                          : _skipStep,
                                      child: Text(
                                        strings.skip,
                                        style: Theme.of(themedContext)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              color: palette.muted,
                                              fontSize: AppSizes.font(
                                                14,
                                                min: 13,
                                                max: 14,
                                              ),
                                            ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        AppSizes.gapH12,
                        Expanded(
                          child: PageView(
                            controller: _pageController,
                            physics: const NeverScrollableScrollPhysics(),
                            onPageChanged: (value) =>
                                setState(() => _page = value),
                            children: [
                              _buildIdeaPage(themedContext, selectedSkin),
                              _buildProfilePage(themedContext),
                              _buildProgressPage(themedContext),
                            ],
                          ),
                        ),
                        AppSizes.gapH16,
                        OnboardingDots(activeIndex: _page),
                        AppSizes.gapH16,
                        SizedBox(
                          width: double.infinity,
                          height: AppSizes.buttonHeight,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: palette.goldGradient,
                              borderRadius: BorderRadius.circular(
                                AppSizes.scale(12),
                              ),
                            ),
                            child: FilledButton(
                              onPressed: _isFinishing || _isPageTransitioning
                                  ? null
                                  : _next,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: palette.onPrimary,
                                disabledBackgroundColor: Colors.transparent,
                                disabledForegroundColor: palette.onPrimary
                                    .withValues(alpha: 0.72),
                                elevation: 0,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSizes.scale(12),
                                  ),
                                ),
                              ),
                              child: _isFinishing
                                  ? AppButtonLoadingIndicator(
                                      color: palette.onPrimary,
                                      size: AppSizes.scale(18),
                                    )
                                  : Text(
                                      _page == 2
                                          ? strings.startJourney
                                          : strings.next,
                                      style: Theme.of(themedContext)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            fontSize: AppSizes.font(
                                              12,
                                              min: 12,
                                              max: 12,
                                            ),
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                            ),
                          ),
                        ),
                        AppSizes.gapH16,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildIdeaPage(BuildContext context, String? selectedSkin) {
    final strings = AppStrings.instance;
    return OnboardingPageContent(
      title: strings.onboardingIdeaTitle,
      description: strings.onboardingIdeaBody,
      children: [
        AppSizes.gapH12,
        Align(
          alignment: Alignment.center,
          child: ChessPieceWidget(
            piece: ChessPieceEnum.pawn,
            bandFill: 0.36,
            skinKey: selectedSkin,
            enableOnboardingEffects: true,
            semanticLabel: strings.onboardingCharacterMessage,
            size: AppSizes.onboardingPieceSize,
          ),
        ),
        AppSizes.gapH12,
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSizes.s10,
          runSpacing: AppSizes.s10,
          children: const [
            OnboardingCycleChip(number: '1', label: 'Choose'),
            OnboardingCycleChip(number: '2', label: 'Execute'),
            OnboardingCycleChip(number: '3', label: 'Earn XP', selected: true),
            OnboardingCycleChip(number: '4', label: 'Upgrade'),
            OnboardingCycleChip(number: '5', label: 'Unlock'),
            OnboardingCycleChip(number: '6', label: 'Evolve'),
            OnboardingCycleChip(number: '7', label: 'Repeat'),
          ],
        ),
      ],
    );
  }

  Widget _buildProfilePage(BuildContext context) {
    final strings = AppStrings.instance;
    final clock = context.read<GuardedClock>();
    final age = _birthDate == null
        ? null
        : AgeCalculator.tryAgeOn(_birthDate!, clock.now());

    return OnboardingPageContent(
      title: strings.onboardingProfileTitle,
      description: strings.onboardingProfileBody,
      children: [
        AppSizes.gapH12,
        Form(
          key: _profileFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.fullName,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontSize: AppSizes.font(13, min: 13, max: 13)),
              ),
              AppSizes.gapH12,
              TextFormField(
                controller: _nameController,
                readOnly: _readOnlyReplay,
                textInputAction: TextInputAction.done,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(fontSize: AppSizes.font(15, min: 15, max: 15)),
                decoration: InputDecoration(hintText: strings.enterYourName),
                onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? strings.nameRequired
                    : null,
              ),
              AppSizes.gapH12,
              Text(
                strings.birthDate,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontSize: AppSizes.font(13, min: 13, max: 13)),
              ),
              AppSizes.gapH12,
              InkWell(
                onTap: _readOnlyReplay ? null : _selectBirthDate,
                borderRadius: BorderRadius.circular(AppSizes.scale(11)),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.minimumInteractiveDimension,
                  ),
                  child: Container(
                    padding: EdgeInsets.all(AppSizes.s12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.light
                          ? AppColors.onboardingLightInputFill
                          : AppColors.onboardingDarkInputFill,
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.light
                            ? AppColors.onboardingLightInputOutline
                            : AppColors.onboardingDarkInputOutline,
                      ),
                      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _birthDate == null
                                ? strings.chooseBirthDate
                                : MaterialLocalizations.of(context)
                                      .formatMediumDate(_birthDate!),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  fontSize: AppSizes.font(15, min: 15, max: 15),
                                ),
                          ),
                        ),
                        if (age != null) ...[
                          AppSizes.gapW8,
                          Flexible(
                            child: Text(
                              strings.ageYears(age),
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(color: context.palette.gold),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (_readOnlyReplay) ...[
                AppSizes.gapH12,
                Text(
                  strings.replayKeepsData,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressPage(BuildContext context) {
    final strings = AppStrings.instance;
    return OnboardingPageContent(
      title: strings.onboardingProgressTitle,
      description: strings.onboardingProgressBody,
      children: [
        AppSizes.gapH16,
        OnboardingProgressFact(
          value: (EconomyConfig.secondsPerPoint ~/ 60).toString(),
          suffix: ' min',
          description: strings.tenMinutesOnePoint(
            EconomyConfig.secondsPerPoint ~/ 60,
          ),
        ),
        AppSizes.gapH10,
        OnboardingProgressFact(
          value: EconomyConfig.xpPerCharacterLevel.toString(),
          description: strings.oneThousandLevel(
            EconomyConfig.xpPerCharacterLevel,
          ),
        ),
        AppSizes.gapH10,
        OnboardingProgressFact(
          value: EconomyConfig.maxCharacterLevel.toString(),
          description: strings.sixtyLevelsDescription(
            EconomyConfig.maxCharacterLevel,
          ),
        ),
      ],
    );
  }
}

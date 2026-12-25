import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/features/focus/presentation/recover_navigation.dart';
import 'package:life_game/core/widgets/app_focus_action_buttons.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_shared_widgets.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_zone_bar.dart';

class FocusWarningSheet extends StatelessWidget {
  const FocusWarningSheet({required this.attention, super.key});

  final int attention;

  static Future<void> show(BuildContext context, int attention) async {
    final shouldRecover = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      useRootNavigator: false,
      // The sheet draws its own handle to match the V11.4 sheet composition.
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => AppBottomSheetSafeArea(
        child: FocusWarningSheet(attention: attention),
      ),
    );
    if (shouldRecover == true && context.mounted) {
      await RecoverNavigation.open(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final displayedAttention = AttentionRules.displayValue(
      attention.toDouble(),
    );
    final criticalUpperBound = AttentionRules.popcornMin.floor() - 1;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.s16,
        AppSizes.s10,
        AppSizes.s16,
        AppSizes.s16,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FocusSheetHandle(),
              AppSizes.gapH12,
              Text(
                AppStrings.instance.focusCriticalTitle,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              AppSizes.gapH12,
              const FocusHeroBanner(
                eyebrow: 'FOCUS CHECK-IN',
                title: 'Pause · Reset · Refocus',
                subtitle: 'A gentle reminder to recover your attention.',
                height: 116,
                editorial: true,
              ),
              AppSizes.gapH12,
              Container(
                padding: EdgeInsets.all(AppSizes.s16),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(AppSizes.radiusCard),
                  border: Border.all(
                    color: palette.zoneCritical,
                    width: AppSizes.borderWidth,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '$displayedAttention%',
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontSize: 30,
                        color: palette.danger,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    AppSizes.gapH4,
                    Text(
                      AppStrings.instance.focusCriticalRangeLabel(
                        criticalUpperBound,
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(fontSize: 11, color: palette.muted),
                    ),
                    AppSizes.gapH12,
                    FocusZoneBar(value: displayedAttention.toDouble()),
                  ],
                ),
              ),
              AppSizes.gapH8,
              Text(
                AppStrings.instance.focusCriticalGuidance,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontSize: 12, color: palette.muted, height: 1.4),
              ),
              AppSizes.gapH16,
              AppFocusPrimaryButton(
                label: 'Recover Focus',
                onPressed: () => Navigator.of(context).pop(true),
              ),
              AppSizes.gapH8,
              AppFocusSecondaryButton(
                label: 'Later',
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

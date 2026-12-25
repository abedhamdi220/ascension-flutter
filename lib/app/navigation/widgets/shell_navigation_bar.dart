import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';

class ShellNavigationBar extends StatelessWidget {
  const ShellNavigationBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
    super.key,
  });

  final int? selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final labels = [
      strings.homeTab,
      strings.tabFoundation,
      strings.tabProfession,
      strings.tabBusiness,
      strings.tabPlan,
    ];
    final icons = AppAssets.navigationIcons;
    final theme = Theme.of(context);
    final palette = theme.extension<AppPalette>()!;
    final labelStyle = theme.textTheme.labelSmall ?? const TextStyle();

    final viewportWidth = MediaQuery.sizeOf(context).width;
    final iconSize = AppSizes.bottomNavigationIconSizeForWidth(viewportWidth);
    final labelFontSize = AppSizes.bottomNavigationLabelSizeForWidth(
      viewportWidth,
    );
    final itemGap = AppSizes.bottomNavigationGapForWidth(viewportWidth);
    final navigationPadding = AppSizes.bottomNavigationPaddingForWidth(
      viewportWidth,
    );
    final textScaler = MediaQuery.textScalerOf(context);
    final scaledLabelFontSize = textScaler.scale(labelFontSize);
    final labelLineCount = scaledLabelFontSize > labelFontSize * 1.3 ? 2 : 1;
    final scaledLabelHeight = scaledLabelFontSize * 1.1 * labelLineCount;
    final contentHeight = iconSize + itemGap + scaledLabelHeight;
    // Keep enough room for the icon, label and compact tile insets. The
    // interactive tile itself remains the full available height.
    final navigationHeight = math
        .max(
          AppSizes.bottomNavigationHeightForWidth(viewportWidth),
          contentHeight + AppSizes.scale(20),
        )
        .toDouble();

    final activeColor = palette.gold;
    final inactiveColor = palette.muted;
    final selectedBackground = activeColor.withValues(
      alpha: theme.brightness == Brightness.dark ? 0.16 : 0.12,
    );
    final shadowColor = AppColors.black.withValues(
      alpha: theme.brightness == Brightness.dark ? 0.24 : 0.08,
    );

    return ColoredBox(
      // Keep the app-colored canvas behind Android's own system navigation
      // area. The system bar itself remains owned by Android/Flutter embedding.
      color: palette.background,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.symmetric(horizontal: 10),
        child: Align(
          // bottomNavigationBar is given a bounded height by Scaffold. Keep
          // this bar shrink-wrapped to its content instead of letting a
          // Center expand into the page's available vertical space.
          alignment: Alignment.center,
          heightFactor: 1,
          child: Padding(
            padding: EdgeInsets.only(top: AppSizes.s8, bottom: AppSizes.s4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Material(
                color: palette.surface,
                surfaceTintColor: Colors.transparent,
                elevation: 2,
                shadowColor: shadowColor,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusSheet),
                  side: BorderSide(
                    color: palette.outline,
                    width: AppSizes.borderWidth,
                  ),
                ),
                child: SizedBox(
                  height: navigationHeight,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: navigationPadding.left,
                    ),
                    child: Row(
                      children: List.generate(labels.length, (index) {
                        final isSelected = selectedIndex == index;
                        final color = isSelected ? activeColor : inactiveColor;

                        return Expanded(
                          child: Semantics(
                            button: true,
                            selected: isSelected,
                            label: labels[index],
                            child: InkWell(
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusCard,
                              ),
                              onTap: () => onDestinationSelected(index),
                              splashColor: activeColor.withValues(alpha: 0.10),
                              highlightColor: activeColor.withValues(
                                alpha: 0.06,
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: AppSizes.scale(2),
                                  vertical: AppSizes.scale(3),
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.center,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: AppSizes.scale(2),
                                    // Keep the selected pill visually inset
                                    // without taking too much height away from
                                    // the icon + label column on compact screens.
                                    vertical: AppSizes.scale(2),
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? selectedBackground
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radiusCard,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TweenAnimationBuilder<Color?>(
                                        tween: ColorTween(end: color),
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        curve: Curves.easeOutCubic,
                                        builder: (context, animatedColor, _) {
                                          return AppSvgIcon(
                                            icons[index],
                                            size: iconSize,
                                            color: animatedColor,
                                          );
                                        },
                                      ),
                                      SizedBox(height: itemGap),
                                      AnimatedDefaultTextStyle(
                                        duration: const Duration(
                                          milliseconds: 180,
                                        ),
                                        curve: Curves.easeOutCubic,
                                        style: labelStyle.copyWith(
                                          color: color,
                                          fontSize: labelFontSize,
                                          height: 1.1,
                                          letterSpacing: 0.1,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                        ),
                                        child: Text(
                                          labels[index],
                                          maxLines: 2,
                                          textAlign: TextAlign.center,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

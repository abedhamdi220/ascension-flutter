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
    final isLight = Theme.of(context).brightness == Brightness.light;
    final inactiveColor = isLight
        ? AppColors.navigationLightInactive
        : AppColors.navigationDarkInactive;
    final activeColor = isLight
        ? AppColors.navigationLightActive
        : AppColors.navigationDarkActive;
    final backgroundColor = isLight
        ? AppColors.navigationLightBackground
        : AppColors.navigationDarkBackground;
    final borderColor = isLight
        ? AppColors.navigationLightBorder
        : AppColors.navigationDarkBorder;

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
    final navigationHeight = math
        .max(
          AppSizes.bottomNavigationHeightForWidth(viewportWidth),
          contentHeight + navigationPadding.vertical,
        )
        .toDouble();

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          top: BorderSide(color: borderColor, width: AppSizes.borderWidth),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.center,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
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
                          onTap: () => onDestinationSelected(index),
                          splashColor: activeColor.withValues(alpha: 0.08),
                          highlightColor: activeColor.withValues(alpha: 0.05),
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: navigationPadding.top,
                              bottom: navigationPadding.bottom,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppSvgIcon(
                                  icons[index],
                                  size: iconSize,
                                  color: color,
                                ),
                                SizedBox(height: itemGap),
                                Text(
                                  labels[index],
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: color,
                                        fontSize: labelFontSize,
                                        height: 1.1,
                                        letterSpacing: 0.1,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                      ),
                                ),
                              ],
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
    );
  }
}

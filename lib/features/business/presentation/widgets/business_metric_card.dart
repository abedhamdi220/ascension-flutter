import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_font_sizes.dart';
import 'package:life_game/core/widgets/app_card.dart';

class BusinessMetricCard extends StatelessWidget {
  const BusinessMetricCard({
    required this.title,
    required this.value,
    required this.backgroundColor,
    required this.borderColor,
    required this.radius,
    this.valueIsMoney = false,
    super.key,
  });

  final String title;
  final String value;
  final bool valueIsMoney;
  final Color backgroundColor;
  final Color borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      radius: radius,
      padding: EdgeInsets.all(AppSizes.denseCardPadding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: const Alignment(0, -0.35),
              child: SizedBox(
                width: constraints.maxWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: AppFontSizes.businessMetricLabel,
                      ),
                    ),
                    AppSizes.gapH4,
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value,
                        textDirection: valueIsMoney ? TextDirection.ltr : null,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontSize: AppFontSizes.businessMetricValue,
                              fontWeight: FontWeight.w700,
                              color: valueIsMoney
                                  ? context.palette.moneyAccent
                                  : null,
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
    );
  }
}

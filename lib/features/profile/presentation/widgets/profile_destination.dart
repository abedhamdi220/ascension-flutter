import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';

class ProfileDestination extends StatelessWidget {
  const ProfileDestination({
    super.key,
    required this.title,
    required this.subtitle,
    required this.titleColor,
    required this.subtitleColor,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color titleColor;
  final Color subtitleColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      flat: true,
      onTap: onTap,
      backgroundColor: context.palette.cardBackground,
      borderColor: context.palette.cardBorder,
      radius: AppSizes.scale(16),
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.scale(14),
        vertical: AppSizes.scale(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: titleColor,
                    fontSize: AppSizes.font(15, min: 13.5, max: 16),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: subtitleColor,
                      fontSize: AppSizes.font(13, min: 11.5, max: 13.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: AppSizes.scale(10)),
          AppSvgIcon(
            AppAssets.iconArrowRight,
            size: AppSizes.scale(22),
            color: iconColor,
          ),
        ],
      ),
    );
  }
}

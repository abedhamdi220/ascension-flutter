import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/app_card.dart';

class StartupFailureScreen extends StatelessWidget {
  const StartupFailureScreen({
    super.key,
    required this.error,
    required this.isRetrying,
    required this.onRetry,
  });

  final Object error;
  final bool isRetrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.all(AppSizes.s24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - AppSizes.s48)
                    .clamp(0.0, constraints.maxHeight)
                    .toDouble(),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: AppCard(
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: EdgeInsets.all(AppSizes.s12),
                            decoration: BoxDecoration(
                              color: palette.danger.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(
                                AppSizes.scale(18),
                              ),
                              border: Border.all(
                                color: palette.danger.withValues(alpha: 0.24),
                              ),
                            ),
                            child: Icon(
                              Icons.error_outline_rounded,
                              size: AppSizes.iconL,
                              color: palette.danger,
                            ),
                          ),
                          AppSizes.gapH16,
                          Text(
                            'Ascension could not initialize.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          AppSizes.gapH8,
                          Text(
                            'The app could not finish preparing its local data. Try again to reopen it.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: palette.muted),
                          ),
                          if (kDebugMode) ...[
                            AppSizes.gapH12,
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(AppSizes.s12),
                              decoration: BoxDecoration(
                                color: palette.background,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.scale(12),
                                ),
                                border: Border.all(color: palette.outline),
                              ),
                              child: Text(
                                error.toString(),
                                maxLines: 6,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.start,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: palette.muted),
                              ),
                            ),
                          ],
                          AppSizes.gapH16,
                          Semantics(
                            button: true,
                            enabled: !isRetrying,
                            label: isRetrying ? 'Retrying' : 'Try again',
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: isRetrying ? null : onRetry,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusButton,
                                ),
                                child: Ink(
                                  width: double.infinity,
                                  height: AppSizes.buttonHeight,
                                  decoration: BoxDecoration(
                                    gradient: palette.goldGradient,
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radiusButton,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: palette.primary.withValues(
                                          alpha: 0.18,
                                        ),
                                        blurRadius: 14,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: isRetrying
                                        ? AppButtonLoadingIndicator(
                                            color: palette.onPrimary,
                                            size: AppSizes.scale(18),
                                          )
                                        : Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.refresh_rounded,
                                                color: palette.onPrimary,
                                              ),
                                              AppSizes.gapW8,
                                              Text(
                                                'Try again',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelLarge
                                                    ?.copyWith(
                                                      color: palette.onPrimary,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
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
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/enums/request_status_enum.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/empty_state.dart';
import 'package:life_game/core/constants/app_strings.dart';

class AsyncStatusView extends StatelessWidget {
  const AsyncStatusView({
    required this.status,
    required this.builder,
    super.key,
    this.emptyBuilder,
    this.onRetry,
    this.errorMessage,
  });

  final RequestStatusEnum status;
  final WidgetBuilder builder;

  final WidgetBuilder? emptyBuilder;
  final VoidCallback? onRetry;

  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      RequestStatusEnum.initial ||
      RequestStatusEnum.loading => const _Loading(),
      RequestStatusEnum.failure => _Failure(
        message: errorMessage,
        onRetry: onRetry,
      ),
      RequestStatusEnum.empty =>
        emptyBuilder?.call(context) ??
            EmptyState(title: AppStrings.instance.async_emptyTitle),
      RequestStatusEnum.success => builder(context),
    };
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final palette = context.palette;
    return AppCard(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButtonLoadingIndicator(
              color: palette.gold,
              size: AppSizes.scale(28),
              strokeWidth: AppSizes.scale(2.4),
            ),
            AppSizes.gapH12,
            Text(
              strings.async_loading,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({this.message, this.onRetry});

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final strings = AppStrings.instance;
    final text = Theme.of(context).textTheme;

    return AppCard(
      borderColor: p.danger,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(AppSizes.s8),
              decoration: BoxDecoration(
                color: p.danger.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppSizes.scale(14)),
                border: Border.all(
                  color: p.danger.withValues(alpha: 0.24),
                ),
              ),
              child: Icon(
                Icons.cloud_off_outlined,
                color: p.danger,
                size: AppSizes.iconL,
              ),
            ),
            AppSizes.gapH12,
            Text(
              strings.async_errorTitle,
              textAlign: TextAlign.center,
              style: text.titleSmall?.copyWith(
                color: p.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
            AppSizes.gapH4,
            Text(
              message ?? strings.async_errorBody,
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
            if (onRetry != null) ...[
              AppSizes.gapH12,
              OutlinedButton.icon(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  minimumSize: Size.fromHeight(
                    AppSizes.minimumInteractiveDimension,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.s16,
                    vertical: AppSizes.s8,
                  ),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(strings.async_retry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

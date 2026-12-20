import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/theme/app_colors.dart';

/// Branded startup screen for ASCENSION.
///
/// The artwork is intentionally limited to background imagery. Brand copy and
/// loading feedback remain real Flutter widgets so they stay crisp,
/// responsive, and accessible at every device size.
class SplashScreen extends StatefulWidget {
  /// Minimum branded splash duration shared by every startup path.
  static const Duration minimumDisplayDuration = Duration(milliseconds: 1600);

  const SplashScreen({
    super.key,
    this.onReady,
    this.delay = SplashScreen.minimumDisplayDuration,
  });

  final VoidCallback? onReady;
  final Duration delay;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const Color _background = AppColors.colorFF08090B;
  static const Color _gold = AppColors.colorFFD4AF70;
  static const Color _softGold = AppColors.colorFFE8D5AD;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.onReady != null) {
      _timer = Timer(widget.delay, () {
        if (mounted) widget.onReady?.call();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _background,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: _background,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: _background,
      ),
      child: Scaffold(
        backgroundColor: _background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            final compact = height < 680;
            final horizontalPadding = (width * 0.085)
                .clamp(20.0, 36.0)
                .toDouble();
            final titleSize = (width * 0.098)
                .clamp(28.0, 38.0)
                .toDouble();
            final progressWidth = (width * 0.76)
                .clamp(0.0, width - horizontalPadding * 2)
                .clamp(0.0, 360.0)
                .toDouble();
  
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: Image.asset(
                      AppAssets.startupSplashBackground,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, 0.48),
                      cacheWidth: 941,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (context, error, stackTrace) {
                        if (kDebugMode) {
                          FlutterError.reportError(
                            FlutterErrorDetails(
                              exception: error,
                              stack: stackTrace,
                              library: 'splash screen',
                              context: ErrorDescription(
                                'while loading ${AppAssets.startupSplashBackground}',
                              ),
                            ),
                          );
                        }
                        return const ColoredBox(color: _background);
                      },
                    ),
                  ),
                ),
                const Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.color66000000,
                            AppColors.color08000000,
                            AppColors.color22000000,
                            AppColors.colorE608090B,
                          ],
                          stops: [0, 0.30, 0.64, 1],
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: compact ? 10 : 22),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 850),
                          curve: Curves.easeOutCubic,
                          builder: (context, opacity, child) => Opacity(
                            opacity: opacity,
                            child: Transform.translate(
                              offset: Offset(0, 8 * (1 - opacity)),
                              child: child,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'ASCENSION',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: 'PlayfairDisplay',
                                    fontSize: titleSize,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 3.2,
                                    color: _softGold,
                                    height: 1.05,
                                    shadows: const [
                                      Shadow(
                                        color: AppColors.colorAA000000,
                                        blurRadius: 18,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(height: compact ? 9 : 13),
                              _GoldDivider(width: compact ? 78 : 96),
                              SizedBox(height: compact ? 9 : 12),
                              Text(
                                'YOUR LIFE · YOUR STRATEGY · YOUR RISE',
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'IBMPlexSans',
                                  fontSize: compact ? 9 : 10,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: compact ? 1.45 : 1.8,
                                  color: AppColors.colorFFD2C5A9,
                                  shadows: const [
                                    Shadow(
                                      color: Colors.black,
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 1100),
                          curve: Curves.easeOut,
                          builder: (context, opacity, child) => Opacity(
                            opacity: opacity,
                            child: child,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'LOADING YOUR LIFE GAME...',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'IBMPlexSans',
                                  fontSize: compact ? 11 : 12,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 1.25,
                                  color: _softGold,
                                  shadows: const [
                                    Shadow(
                                      color: Colors.black,
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: compact ? 13 : 18),
                              Semantics(
                                label: 'Loading your life game',
                                value: 'In progress',
                                liveRegion: true,
                                child: SizedBox(
                                  width: progressWidth,
                                  child: Container(
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: AppColors.color44D4AF70,
                                          blurRadius: 12,
                                          spreadRadius: 0.5,
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: LinearProgressIndicator(
                                        value: null,
                                        minHeight: 5,
                                        color: _gold,
                                        backgroundColor: Colors.transparent,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: compact ? 12 : 17),
                              Text(
                                'EVERY MOVE SHAPES YOUR FUTURE',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'IBMPlexSans',
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 1.55,
                                  color: AppColors.colorFFB8AA8D,
                                ),
                              ),
                              SizedBox(height: compact ? 5 : 12),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GoldDivider extends StatelessWidget {
  const _GoldDivider({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Row(
        children: [
          Expanded(
            child: Container(height: 1, color: AppColors.color66D4AF70),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '◆',
              style: TextStyle(
                fontSize: 8,
                color: AppColors.colorFFD4AF70,
                height: 1,
              ),
            ),
          ),
          Expanded(
            child: Container(height: 1, color: AppColors.color66D4AF70),
          ),
        ],
      ),
    );
  }
}

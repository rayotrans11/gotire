import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../state/game_state.dart';

/// Controls whether button taps inside a subtree count toward the 4-click
/// interstitial ad cadence (disabled inside Settings).
class InterstitialScope extends InheritedWidget {
  final bool enabled;

  const InterstitialScope({
    super.key,
    required this.enabled,
    required super.child,
  });

  static bool isEnabled(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<InterstitialScope>();
    return scope?.enabled ?? true;
  }

  @override
  bool updateShouldNotify(InterstitialScope oldWidget) =>
      oldWidget.enabled != enabled;
}

/// Helper to safely record a UI button click against GameState if present.
void recordInterstitialClick(BuildContext context) {
  if (!InterstitialScope.isEnabled(context)) return;
  try {
    context.read<GameState>().onUiButtonPressed();
  } on ProviderNotFoundException {
    // Allow standalone widget previews/tests without GameState.
  }
}

/// Glossy casual-mobile chunky button with rounded corners (16 px), top sheen
/// highlight, 5 px solid bottom shadow, and satisfying press-down sink motion.
class ChunkyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color topColor;
  final Color color;
  final Color shadowColor;
  final double height;
  final double? width;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final double borderWidth;
  final bool countForInterstitial;

  const ChunkyButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.topColor = AppTheme.primaryTop,
    this.color = AppTheme.primary,
    this.shadowColor = AppTheme.primaryShadow,
    this.height = 54,
    this.width,
    this.borderRadius = 16,
    this.padding = const EdgeInsets.symmetric(horizontal: 18),
    this.borderColor = AppTheme.panelBorder,
    this.borderWidth = 2.0,
    this.countForInterstitial = true,
  });

  factory ChunkyButton.primary({
    Key? key,
    required Widget child,
    required VoidCallback? onPressed,
    double height = 54,
    double? width,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 18),
    bool countForInterstitial = true,
  }) {
    return ChunkyButton(
      key: key,
      onPressed: onPressed,
      topColor: AppTheme.primaryTop,
      color: AppTheme.primary,
      shadowColor: AppTheme.primaryShadow,
      height: height,
      width: width,
      padding: padding,
      countForInterstitial: countForInterstitial,
      child: child,
    );
  }

  factory ChunkyButton.positive({
    Key? key,
    required Widget child,
    required VoidCallback? onPressed,
    double height = 54,
    double? width,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 18),
    Color? borderColor = const Color(0xFFB6FFD0),
    bool countForInterstitial = true,
  }) {
    return ChunkyButton(
      key: key,
      onPressed: onPressed,
      topColor: AppTheme.positiveTop,
      color: AppTheme.positive,
      shadowColor: AppTheme.positiveShadow,
      height: height,
      width: width,
      padding: padding,
      borderColor: borderColor,
      countForInterstitial: countForInterstitial,
      child: child,
    );
  }

  factory ChunkyButton.gold({
    Key? key,
    required Widget child,
    required VoidCallback? onPressed,
    double height = 46,
    double? width,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 12),
    bool countForInterstitial = true,
  }) {
    return ChunkyButton(
      key: key,
      onPressed: onPressed,
      topColor: AppTheme.goldTop,
      color: AppTheme.gold,
      shadowColor: AppTheme.goldShadow,
      height: height,
      width: width,
      padding: padding,
      borderColor: AppTheme.panelBorderHighlight,
      countForInterstitial: countForInterstitial,
      child: child,
    );
  }

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final top = _enabled ? widget.topColor : AppTheme.disabledTop;
    final body = _enabled ? widget.color : AppTheme.disabled;
    final shadow = _enabled ? widget.shadowColor : AppTheme.disabledShadow;
    final depth = _pressed && _enabled ? 1.0 : 5.0;

    return GestureDetector(
      onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: _enabled
          ? (_) {
              setState(() => _pressed = false);
              if (widget.countForInterstitial) {
                recordInterstitialClick(context);
              }
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 65),
        width: widget.width,
        height: widget.height,
        transform: Matrix4.translationValues(0, _pressed && _enabled ? 4.0 : 0.0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, body],
          ),
          border: widget.borderColor != null
              ? Border.all(
                  color: _enabled ? widget.borderColor! : Colors.white24,
                  width: widget.borderWidth,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: shadow,
              offset: Offset(0, depth),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              offset: Offset(0, depth + 3),
              blurRadius: 6,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius - 1.5),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Glossy top highlight band.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: widget.height * 0.42,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: _enabled ? 0.36 : 0.12),
                        Colors.white.withValues(alpha: 0.02),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: widget.padding,
                child: Center(child: widget.child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

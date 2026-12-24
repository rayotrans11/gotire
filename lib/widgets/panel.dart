import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'chunky_button.dart';

/// Signature golden-bordered glossy teal-blue panel matching the screenshots.
class GamePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double borderWidth;

  const GamePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 24,
    this.borderWidth = 4,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.panelBrightTop, AppTheme.panelTop, AppTheme.panelBottom],
          stops: [0.0, 0.35, 1.0],
        ),
        border: Border.all(
          color: AppTheme.panelBorder,
          width: borderWidth,
        ),
        boxShadow: [
          const BoxShadow(
            color: AppTheme.panelBorderShadow,
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            offset: const Offset(0, 12),
            blurRadius: 20,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - borderWidth * 0.6),
        child: Stack(
          children: [
            // Soft diagonal glossy sheen across top of panel.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 44,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.16),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Darker inset blue container inside a GamePanel.
class InsetCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  const InsetCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(10),
    this.borderRadius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppTheme.panelInset,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: AppTheme.panelInsetBorder.withValues(alpha: 0.72),
          width: 2,
        ),
      ),
      child: child,
    );
  }
}

/// Glossy ribbon banner (e.g. red "CONGRATULATIONS!", purple "DAILY TASK",
/// gold "MERGE" header).
class RibbonBanner extends StatelessWidget {
  final String text;
  final Color topColor;
  final Color bottomColor;
  final Color shadowColor;
  final double fontSize;
  final double horizontalPadding;

  const RibbonBanner({
    super.key,
    required this.text,
    this.topColor = const Color(0xFFFF5C47),
    this.bottomColor = const Color(0xFFC9241B),
    this.shadowColor = const Color(0xFF7D110C),
    this.fontSize = 18,
    this.horizontalPadding = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Left & right ribbon tails.
        Positioned(
          left: -14,
          child: Transform.rotate(
            angle: -0.08,
            child: Container(
              width: 28,
              height: 30,
              decoration: BoxDecoration(
                color: shadowColor,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppTheme.panelBorder, width: 1.5),
              ),
            ),
          ),
        ),
        Positioned(
          right: -14,
          child: Transform.rotate(
            angle: 0.08,
            child: Container(
              width: 28,
              height: 30,
              decoration: BoxDecoration(
                color: shadowColor,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppTheme.panelBorder, width: 1.5),
              ),
            ),
          ),
        ),
        // Main ribbon body.
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topColor, bottomColor],
            ),
            border: Border.all(color: AppTheme.panelBorder, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                offset: const Offset(0, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: OutlinedText(
            text,
            fontSize: fontSize,
            strokeWidth: 3.5,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

/// Golden square close "X" button overlapping a popup's top-right corner.
class CloseXButton extends StatelessWidget {
  final VoidCallback onPressed;

  const CloseXButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ChunkyButton.gold(
      width: 42,
      height: 42,
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: const Icon(
        Icons.close_rounded,
        color: Colors.white,
        size: 28,
        shadows: [
          Shadow(color: AppTheme.textOutline, offset: Offset(0, 2), blurRadius: 2),
        ],
      ),
    );
  }
}

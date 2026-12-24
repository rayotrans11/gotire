import 'package:flutter/material.dart';

import 'balance.dart';

/// Bright, glossy, casual mobile 3D theme palette and helpers.
class AppTheme {
  AppTheme._();

  // Panel & border colors (matching spec & screenshots).
  static const Color panelTop = Color(0xFF126E82);
  static const Color panelBottom = Color(0xFF0B4F63);
  static const Color panelBrightTop = Color(0xFF1889A1);
  static const Color panelInset = Color(0xFF083A4B);
  static const Color panelInsetBorder = Color(0xFF2AA1BC);
  static const Color panelBorder = Color(0xFFFFC857);
  static const Color panelBorderHighlight = Color(0xFFFFE7A3);
  static const Color panelBorderShadow = Color(0xFF9C5D00);

  // Buttons.
  static const Color primaryTop = Color(0xFFFF965E);
  static const Color primary = Color(0xFFFF7A45);
  static const Color primaryShadow = Color(0xFFB94A22);

  static const Color positiveTop = Color(0xFF63E089);
  static const Color positive = Color(0xFF3FBF6B);
  static const Color positiveShadow = Color(0xFF23803F);

  static const Color goldTop = Color(0xFFFFE17D);
  static const Color gold = Color(0xFFFFC857);
  static const Color goldShadow = Color(0xFFB56E00);

  static const Color purpleTop = Color(0xFFB95BFF);
  static const Color purple = Color(0xFF8C2FE6);
  static const Color purpleShadow = Color(0xFF531394);

  static const Color danger = Color(0xFFE9463B);
  static const Color dangerShadow = Color(0xFF941F17);

  static const Color disabledTop = Color(0xFF8A99A8);
  static const Color disabled = Color(0xFF687684);
  static const Color disabledShadow = Color(0xFF3E4852);

  // World palette.
  static const Color skyTop = Color(0xFF9ED8F0);
  static const Color skyBottom = Color(0xFFFFF1D6);
  static const Color snow = Color(0xFFEEF4F8);
  static const Color snowShade = Color(0xFFCBD8E3);
  static const Color road = Color(0xFF555B63);
  static const Color roadDark = Color(0xFF42474E);
  static const Color roadLine = Color(0xFFFFC93C);
  static const Color fog = Color(0xFFD6E7EC);

  // HUD chips.
  static const Color chipBg = Color(0xCC0A2230);
  static const Color coinGold = Color(0xFFFFC93C);
  static const Color gemPurple = Color(0xFFD24DFF);
  static const Color gearOrange = Color(0xFFFF8822);
  static const Color energyRed = Color(0xFFFF4D5A);
  static const Color apYellow = Color(0xFFFFD83B);

  static const Color textOutline = Color(0xFF1A1410);
  static const Color textDark = Color(0xFF1B2430);

  static double scaleFor(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final sx = size.width / Balance.refWidth;
    final sy = size.height / Balance.refHeight;
    return sx < sy ? sx : sy;
  }

  static ThemeData build() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: panelBottom,
      colorScheme: ColorScheme.fromSeed(
        seedColor: panelTop,
        brightness: Brightness.dark,
      ),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Heavy w900 white (or colored) text with a crisp dark outline and optional
/// drop shadow for that bold glossy casual mobile look.
class OutlinedText extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color color;
  final Color strokeColor;
  final double strokeWidth;
  final double shadowOffsetY;
  final TextAlign textAlign;
  final int? maxLines;
  final double letterSpacing;
  final FontWeight fontWeight;

  const OutlinedText(
    this.text, {
    super.key,
    required this.fontSize,
    this.color = Colors.white,
    this.strokeColor = AppTheme.textOutline,
    this.strokeWidth = 3.5,
    this.shadowOffsetY = 2.0,
    this.textAlign = TextAlign.center,
    this.maxLines,
    this.letterSpacing = 0.4,
    this.fontWeight = FontWeight.w900,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: 1.05,
    );

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (shadowOffsetY > 0)
          Transform.translate(
            offset: Offset(0, shadowOffsetY),
            child: Text(
              text,
              textAlign: textAlign,
              maxLines: maxLines,
              overflow: maxLines == 1 ? TextOverflow.ellipsis : null,
              style: baseStyle.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeJoin = StrokeJoin.round
                  ..strokeCap = StrokeCap.round
                  ..strokeWidth = strokeWidth + 0.8
                  ..color = strokeColor.withValues(alpha: 0.72),
              ),
            ),
          ),
        Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: maxLines == 1 ? TextOverflow.ellipsis : null,
          style: baseStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeJoin = StrokeJoin.round
              ..strokeCap = StrokeCap.round
              ..strokeWidth = strokeWidth
              ..color = strokeColor,
          ),
        ),
        Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: maxLines == 1 ? TextOverflow.ellipsis : null,
          style: baseStyle.copyWith(color: color),
        ),
      ],
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'chunky_button.dart';

enum CurrencyIconKind { coin, gem, gear, energy, apBolt }

/// Crisp custom-drawn glossy vector currency icon.
class CurrencyIcon extends StatelessWidget {
  final CurrencyIconKind kind;
  final double size;

  const CurrencyIcon({
    super.key,
    required this.kind,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CurrencyIconPainter(kind)),
    );
  }
}

class _CurrencyIconPainter extends CustomPainter {
  final CurrencyIconKind kind;

  const _CurrencyIconPainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.46;

    switch (kind) {
      case CurrencyIconKind.coin:
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.35),
              colors: [Color(0xFFFFF59D), Color(0xFFFFC107), Color(0xFFD17D00)],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
        canvas.drawCircle(
          c,
          r * 0.72,
          Paint()
            ..color = const Color(0xFFB56B00)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.14,
        );
        _drawStar(canvas, c, r * 0.42, const Color(0xFFFFF3A0));
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..color = const Color(0xFF7A4400)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.1,
        );

      case CurrencyIconKind.gem:
        final pts = <Offset>[
          Offset(c.dx - r * 0.55, c.dy - r * 0.7),
          Offset(c.dx + r * 0.55, c.dy - r * 0.7),
          Offset(c.dx + r * 0.95, c.dy - r * 0.15),
          Offset(c.dx, c.dy + r * 0.95),
          Offset(c.dx - r * 0.95, c.dy - r * 0.15),
        ];
        final p = Path()..addPolygon(pts, true);
        canvas.drawPath(
          p,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF39BFF), Color(0xFFB628F5), Color(0xFF6B0BA8)],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
        canvas.drawPath(
          Path()..addPolygon([pts[0], pts[1], Offset(c.dx, c.dy - r * 0.1)], true),
          Paint()..color = Colors.white.withValues(alpha: 0.38),
        );
        canvas.drawPath(
          p,
          Paint()
            ..color = const Color(0xFF3E0563)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.12,
        );

      case CurrencyIconKind.gear:
        final teeth = 8;
        final path = Path();
        for (int i = 0; i < teeth * 2; i++) {
          final a = (i / (teeth * 2)) * math.pi * 2;
          final rr = i.isEven ? r * 1.02 : r * 0.74;
          final pt = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
          if (i == 0) {
            path.moveTo(pt.dx, pt.dy);
          } else {
            path.lineTo(pt.dx, pt.dy);
          }
        }
        path.close();
        canvas.drawPath(
          path,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.25, -0.3),
              colors: [Color(0xFFFFCA58), Color(0xFFFF7A18), Color(0xFFB84300)],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF5D2100)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.1,
        );
        canvas.drawCircle(c, r * 0.42, Paint()..color = const Color(0xFF0B8AE8));
        canvas.drawCircle(c, r * 0.22, Paint()..color = const Color(0xFF093647));

      case CurrencyIconKind.energy:
        final hp = Path()
          ..moveTo(c.dx, c.dy + r * 0.85)
          ..cubicTo(
            c.dx - r * 1.15,
            c.dy + r * 0.15,
            c.dx - r * 1.05,
            c.dy - r * 0.85,
            c.dx,
            c.dy - r * 0.35,
          )
          ..cubicTo(
            c.dx + r * 1.05,
            c.dy - r * 0.85,
            c.dx + r * 1.15,
            c.dy + r * 0.15,
            c.dx,
            c.dy + r * 0.85,
          )
          ..close();
        canvas.drawPath(
          hp,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFF7582), Color(0xFFE5253A)],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
        canvas.drawPath(
          hp,
          Paint()
            ..color = const Color(0xFF6B0B15)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.12,
        );
        canvas.drawCircle(
          Offset(c.dx - r * 0.36, c.dy - r * 0.25),
          r * 0.16,
          Paint()..color = Colors.white.withValues(alpha: 0.6),
        );

      case CurrencyIconKind.apBolt:
        final bp = Path()
          ..moveTo(c.dx + r * 0.15, c.dy - r * 0.95)
          ..lineTo(c.dx - r * 0.55, c.dy + r * 0.1)
          ..lineTo(c.dx + r * 0.05, c.dy + r * 0.1)
          ..lineTo(c.dx - r * 0.18, c.dy + r * 0.95)
          ..lineTo(c.dx + r * 0.6, c.dy - r * 0.15)
          ..lineTo(c.dx, c.dy - r * 0.15)
          ..close();
        canvas.drawPath(bp, Paint()..color = const Color(0xFFFFDD33));
        canvas.drawPath(
          bp,
          Paint()
            ..color = const Color(0xFF7A4B00)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.12
            ..strokeJoin = StrokeJoin.round,
        );
    }
  }

  void _drawStar(Canvas canvas, Offset center, double r, Color color) {
    final p = Path();
    for (int i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r : r * 0.45;
      final pt = center + Offset(math.cos(a) * rr, math.sin(a) * rr);
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _CurrencyIconPainter oldDelegate) =>
      oldDelegate.kind != kind;
}

/// Dark translucent HUD pill displaying a currency icon, value, optional timer,
/// and optional golden "+" action button.
class CurrencyChip extends StatelessWidget {
  final CurrencyIconKind kind;
  final String value;
  final String? subLabel;
  final VoidCallback? onAdd;
  final double height;

  const CurrencyChip({
    super.key,
    required this.kind,
    required this.value,
    this.subLabel,
    this.onAdd,
    this.height = 30,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: EdgeInsets.only(
        left: 4,
        right: onAdd != null ? 3 : 9,
      ),
      decoration: BoxDecoration(
        color: AppTheme.chipBg,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.24),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CurrencyIcon(kind: kind, size: height * 0.8),
          const SizedBox(width: 5),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: subLabel != null ? 11 : 13,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
              ),
              if (subLabel != null)
                Text(
                  subLabel!,
                  style: const TextStyle(
                    color: AppTheme.panelBorder,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
            ],
          ),
          if (onAdd != null) ...[
            const SizedBox(width: 5),
            GestureDetector(
              onTap: () {
                recordInterstitialClick(context);
                onAdd?.call();
              },
              child: Container(
                width: height - 8,
                height: height - 8,
                decoration: BoxDecoration(
                  color: AppTheme.panelBorder,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFF7D4B00), width: 1),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: AppTheme.textOutline,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

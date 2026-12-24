import 'package:flutter/material.dart';

import '../core/balance.dart';
import '../core/theme.dart';

/// Road-themed progress bar marked 800, 1600, 2400, 3200, 4000 with a checkered
/// finish flag and yellow pin marker above the player's distance.
class ProgressRoad extends StatelessWidget {
  final double distance;

  const ProgressRoad({super.key, required this.distance});

  @override
  Widget build(BuildContext context) {
    final ratio = (distance / Balance.maxDistance).clamp(0.0, 1.0);
    const marks = <int>[800, 1600, 2400, 3200, 4000];

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalW = constraints.maxWidth;
        final barW = totalW - 18;
        final pinX = (ratio * barW).clamp(24.0, barW - 24.0);

        return SizedBox(
          height: 70,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Floating yellow distance pin above road.
              Positioned(
                top: 0,
                left: pinX - 28,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.panelBorder,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: AppTheme.textOutline,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        '${distance.round()}m',
                        style: const TextStyle(
                          color: AppTheme.textOutline,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    CustomPaint(
                      size: const Size(10, 6),
                      painter: _PinArrowPainter(),
                    ),
                  ],
                ),
              ),

              // Road strip.
              Positioned(
                top: 24,
                left: 0,
                right: 12,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF3E444B),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: Colors.white, width: 2.2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Stack(
                      children: [
                        // Dashed yellow center line.
                        Positioned.fill(
                          child: CustomPaint(painter: _RoadDashPainter()),
                        ),
                        // Filled progress highlight tint.
                        FractionallySizedBox(
                          widthFactor: ratio,
                          alignment: Alignment.centerLeft,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppTheme.panelBorder.withValues(alpha: 0.25),
                              border: const Border(
                                right: BorderSide(
                                  color: AppTheme.panelBorder,
                                  width: 2.5,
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

              // Checkered finish flag box on the right edge (4000m).
              Positioned(
                top: 17,
                right: 0,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        offset: const Offset(0, 2),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: CustomPaint(painter: _CheckerPainter()),
                  ),
                ),
              ),

              // Distance labels: 800, 1600, 2400, 3200, 4000.
              Positioned(
                top: 52,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 20),
                    for (final m in marks)
                      Text(
                        '$m',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          shadows: [
                            Shadow(
                              color: AppTheme.textOutline,
                              offset: Offset(0, 1),
                              blurRadius: 1,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PinArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = AppTheme.panelBorder);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RoadDashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.roadLine
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    for (double x = 8; x < size.width - 8; x += 18) {
      canvas.drawLine(Offset(x, y), Offset(x + 9, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CheckerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const n = 4;
    final cw = size.width / n;
    final ch = size.height / n;
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final isDark = (r + c).isEven;
        canvas.drawRect(
          Rect.fromLTWH(c * cw, r * ch, cw, ch),
          Paint()..color = isDark ? const Color(0xFF1A1E24) : Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

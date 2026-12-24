import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'chunky_button.dart';
import 'panel.dart';

/// Definition of one step in the first-time interactive UI tutorial.
class TutorialStep {
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;
  final GlobalKey? targetKey;
  final bool preferAbove;
  final double highlightPadding;

  const TutorialStep({
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    this.targetKey,
    this.preferAbove = false,
    this.highlightPadding = 8.0,
  });
}

/// Spotlighted step-by-step UI tutorial overlay shown on first launch.
///
/// Always wrapped in [InterstitialScope(enabled: false)] so tutorial taps
/// never count toward interstitial ads.
class TutorialOverlay extends StatefulWidget {
  final List<TutorialStep> steps;
  final VoidCallback onComplete;

  const TutorialOverlay({
    super.key,
    required this.steps,
    required this.onComplete,
  });

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  Rect? _targetRect;
  late final AnimationController _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
  }

  @override
  void dispose() {
    _pulseAnim.dispose();
    super.dispose();
  }

  void _measureTarget() {
    if (!mounted) return;
    final key = widget.steps[_index].targetKey;
    final ctx = key?.currentContext;
    if (ctx == null) {
      if (_targetRect != null) setState(() => _targetRect = null);
      return;
    }
    final box = ctx.findRenderObject() as RenderBox?;
    final overlayBox = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || overlayBox == null) {
      if (_targetRect != null) setState(() => _targetRect = null);
      return;
    }
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlayBox);
    final pad = widget.steps[_index].highlightPadding;
    final rect = (topLeft & box.size).inflate(pad);
    setState(() => _targetRect = rect);
  }

  void _next() {
    if (_index >= widget.steps.length - 1) {
      widget.onComplete();
      return;
    }
    setState(() => _index++);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
  }

  void _back() {
    if (_index <= 0) return;
    setState(() => _index--);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_index];
    final isLast = _index == widget.steps.length - 1;
    final size = MediaQuery.sizeOf(context);
    final target = _targetRect;

    // Place the tooltip card cleanly above or below the spotlighted widget.
    double? topPos;
    double? bottomPos;
    if (target == null) {
      topPos = size.height * 0.28;
    } else if (step.preferAbove || target.center.dy > size.height * 0.56) {
      bottomPos = (size.height - target.top + 18).clamp(24.0, size.height * 0.65);
    } else {
      topPos = (target.bottom + 18).clamp(24.0, size.height * 0.68);
    }

    return InterstitialScope(
      enabled: false,
      child: Material(
        color: Colors.transparent,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Dimmed scrim with rounded-rect spotlight cutout.
            GestureDetector(
              onTap: _next,
              child: AnimatedBuilder(
                animation: _pulseAnim,
                builder: (_, __) => CustomPaint(
                  painter: _SpotlightPainter(
                    target: target,
                    pulse: _pulseAnim.value,
                  ),
                ),
              ),
            ),

            // Top-right Skip button.
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 12, 14, 0),
                  child: GestureDetector(
                    onTap: widget.onComplete,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.chipBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                      ),
                      child: const Text(
                        'SKIP',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Animated tutorial tooltip card.
            Positioned(
              left: 20,
              right: 20,
              top: topPos,
              bottom: bottomPos,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: GamePanel(
                  key: ValueKey<int>(_index),
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Step badge + icon header.
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: step.accentColor.withValues(alpha: 0.25),
                              border: Border.all(
                                color: step.accentColor,
                                width: 2.5,
                              ),
                            ),
                            child: Icon(
                              step.icon,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'STEP ${_index + 1} OF ${widget.steps.length}',
                                  style: const TextStyle(
                                    color: AppTheme.panelBorder,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.9,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: OutlinedText(
                                    step.title,
                                    fontSize: 19,
                                    strokeWidth: 3.2,
                                    textAlign: TextAlign.left,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      InsetCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Text(
                          step.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            height: 1.32,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Progress dots.
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (int i = 0; i < widget.steps.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: i == _index ? 22 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: i == _index
                                    ? AppTheme.panelBorder
                                    : Colors.white30,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Navigation buttons.
                      Row(
                        children: [
                          if (_index > 0) ...[
                            Expanded(
                              flex: 2,
                              child: ChunkyButton.gold(
                                height: 46,
                                countForInterstitial: false,
                                onPressed: _back,
                                child: const OutlinedText(
                                  'BACK',
                                  fontSize: 14,
                                  strokeWidth: 2.8,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            flex: 3,
                            child: ChunkyButton.positive(
                              height: 46,
                              countForInterstitial: false,
                              onPressed: _next,
                              child: OutlinedText(
                                isLast ? "LET'S ROLL!" : 'NEXT',
                                fontSize: 16,
                                strokeWidth: 3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Rect? target;
  final double pulse;

  const _SpotlightPainter({
    required this.target,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final scrimPaint = Paint()..color = Colors.black.withValues(alpha: 0.68);

    if (target == null) {
      canvas.drawPath(fullPath, scrimPaint);
      return;
    }

    final rrect = RRect.fromRectAndRadius(target!, const Radius.circular(18));
    final holePath = Path()..addRRect(rrect);
    final combined = Path.combine(PathOperation.difference, fullPath, holePath);
    canvas.drawPath(combined, scrimPaint);

    // Pulsing outer golden glow ring around the highlighted UI control.
    final glowRect = target!.inflate(3.0 + pulse * 5.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(glowRect, const Radius.circular(21)),
      Paint()
        ..color = AppTheme.panelBorder.withValues(alpha: 0.35 + pulse * 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppTheme.panelBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.target != target || oldDelegate.pulse != pulse;
}

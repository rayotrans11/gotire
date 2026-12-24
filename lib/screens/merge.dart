import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/balance.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/tire_tier.dart';
import '../render/tire_mesh.dart';
import '../state/game_state.dart';
import '../widgets/chunky_button.dart';
import '../widgets/currency_chip.dart';
import '../widgets/panel.dart';

/// Merge popup matching screenshot 4: glossy gold-bordered blue panel, gold
/// header banner "MERGE", X button, gear counter pill, 3x3 draggable grid with
/// top-down tier icons & yellow tier badges, trash drop target, green BUY bar.
class MergeDialog extends StatefulWidget {
  const MergeDialog({super.key});

  @override
  State<MergeDialog> createState() => _MergeDialogState();
}

class _MergeDialogState extends State<MergeDialog> {
  String? _statusMessage;

  void _flashStatus(String msg) {
    setState(() => _statusMessage = msg);
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      if (mounted && _statusMessage == msg) {
        setState(() => _statusMessage = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();
    final grid = gs.grid;
    final canBuy = gs.canAffordBuyTire;
    final nextTier = gs.nextBuyTier;
    final nextCost = gs.nextBuyCost;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 24),
            child: GamePanel(
              padding: const EdgeInsets.fromLTRB(16, 48, 16, 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Gear counter pill.
                  CurrencyChip(
                    kind: CurrencyIconKind.gear,
                    value: Fmt.grouped(gs.gears),
                    height: 36,
                  ),
                  const SizedBox(height: 14),

                  // 3x3 merge grid.
                  AspectRatio(
                    aspectRatio: 1.0,
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: Balance.mergeGridCols,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: Balance.mergeGridSize,
                      itemBuilder: (context, index) {
                        final tierNum = grid[index];
                        return _MergeCell(
                          index: index,
                          tierNum: tierNum,
                          onDropFrom: (fromIdx) {
                            final merged = gs.moveOrMerge(fromIdx, index);
                            if (merged) {
                              final newTier = gs.grid[index] ?? 1;
                              _flashStatus(
                                'MERGED! TIER $newTier ${TireTier.of(newTier).name.toUpperCase()}',
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 8),
                  SizedBox(
                    height: 18,
                    child: _statusMessage != null
                        ? Text(
                            _statusMessage!,
                            style: const TextStyle(
                              color: AppTheme.panelBorder,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          )
                        : Text(
                            'EQUIPPED: TIER ${gs.highestTier} ${gs.equippedTire.name.toUpperCase()}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),

          // Golden header bar "MERGE".
          Positioned(
            top: 0,
            left: 16,
            right: 16,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppTheme.goldTop, AppTheme.gold],
                ),
                border: Border.all(
                  color: AppTheme.panelBorderHighlight,
                  width: 3,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: AppTheme.goldShadow,
                    offset: Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: const Center(
                child: OutlinedText(
                  'MERGE',
                  fontSize: 28,
                  strokeWidth: 4.5,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),

          // Golden square X close button overlapping top right.
          Positioned(
            top: -4,
            right: 2,
            child: CloseXButton(
              onPressed: () {
                gs.audio.playButton();
                Navigator.of(context).pop();
              },
            ),
          ),

          // Bottom row: Trash drop target + green BUY button.
          Positioned(
            bottom: 0,
            left: 22,
            right: 22,
            child: Row(
              children: [
                // Trash can drop target.
                DragTarget<int>(
                  onWillAcceptWithDetails: (_) => true,
                  onAcceptWithDetails: (details) {
                    final ok = gs.deleteTire(details.data);
                    if (!ok) {
                      _flashStatus('CANNOT DELETE LAST TIRE!');
                    } else {
                      _flashStatus('TIRE DELETED');
                    }
                  },
                  builder: (context, candidates, _) {
                    final hovering = candidates.isNotEmpty;
                    return AnimatedScale(
                      scale: hovering ? 1.18 : 1.0,
                      duration: const Duration(milliseconds: 100),
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hovering
                              ? AppTheme.danger
                              : const Color(0xFF1A6DC4),
                          border: Border.all(
                            color: AppTheme.panelBorder,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.4),
                              offset: const Offset(0, 4),
                              blurRadius: 5,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.delete_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 14),

                // Green glossy BUY button.
                Expanded(
                  child: ChunkyButton.positive(
                    height: 58,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onPressed: canBuy
                        ? () {
                            if (gs.buyTire()) {
                              _flashStatus('BOUGHT TIER $nextTier TIRE!');
                            }
                          }
                        : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedText(
                              Fmt.compact(nextCost),
                              fontSize: 13,
                              strokeWidth: 2.5,
                            ),
                            const CurrencyIcon(
                              kind: CurrencyIconKind.gear,
                              size: 20,
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedText(
                              gs.isGridFull ? 'FULL' : 'BUY',
                              fontSize: 18,
                              strokeWidth: 3.5,
                            ),
                            Text(
                              'TIRE $nextTier',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MergeCell extends StatelessWidget {
  final int index;
  final int? tierNum;
  final void Function(int fromIndex) onDropFrom;

  const _MergeCell({
    required this.index,
    required this.tierNum,
    required this.onDropFrom,
  });

  @override
  Widget build(BuildContext context) {
    return DragTarget<int>(
      onWillAcceptWithDetails: (d) => d.data != index,
      onAcceptWithDetails: (d) => onDropFrom(d.data),
      builder: (context, candidates, _) {
        final hovered = candidates.isNotEmpty;
        final box = Container(
          decoration: BoxDecoration(
            color: hovered
                ? const Color(0xFF145E78)
                : AppTheme.panelInset,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hovered
                  ? AppTheme.panelBorder
                  : AppTheme.panelInsetBorder.withValues(alpha: 0.75),
              width: hovered ? 3 : 2,
            ),
          ),
          child: tierNum == null
              ? const SizedBox.shrink()
              : _TireGridTile(tierNum: tierNum!),
        );

        if (tierNum == null) return box;

        return Draggable<int>(
          data: index,
          feedback: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: 82,
              height: 82,
              child: _TireGridTile(tierNum: tierNum!),
            ),
          ),
          childWhenDragging: Container(
            decoration: BoxDecoration(
              color: AppTheme.panelInset.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppTheme.panelInsetBorder.withValues(alpha: 0.4),
                width: 2,
              ),
            ),
          ),
          child: box,
        );
      },
    );
  }
}

class _TireGridTile extends StatelessWidget {
  final int tierNum;

  const _TireGridTile({required this.tierNum});

  @override
  Widget build(BuildContext context) {
    final tier = TireTier.of(tierNum);
    return Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: const EdgeInsets.all(6),
          child: CustomPaint(painter: TireBadgePainter(tier: tier)),
        ),
        // Yellow circular tier badge in top-right corner (matches screenshot 4).
        Positioned(
          top: 4,
          right: 4,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEA59),
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.textOutline, width: 1.8),
            ),
            child: Center(
              child: Text(
                '$tierNum',
                style: const TextStyle(
                  color: AppTheme.textOutline,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

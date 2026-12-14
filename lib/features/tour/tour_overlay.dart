import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/core/l10n.dart';
import 'package:owner/core/ui/tokens.dart';
import 'tour_controller.dart';

/// The first-run tour drawn over the app: a scrim with a hole over the element
/// the step talks about, and one card with the explanation.
///
/// The tour is ours rather than a package: it has to survive RTL, any screen
/// size, and an element that is simply not there. A step whose element has no
/// box on screen is skipped, and the tour closes itself when none are left.
class TourOverlay extends ConsumerStatefulWidget {
  const TourOverlay({super.key});

  @override
  ConsumerState<TourOverlay> createState() => _TourOverlayState();
}

class _TourOverlayState extends ConsumerState<TourOverlay> {
  bool _settled = false;

  @override
  Widget build(BuildContext context) {
    final tour = ref.watch(tourControllerProvider);
    if (!tour.active) {
      _settled = false;
      return const SizedBox.shrink();
    }
    // The first frame after the tour starts can land before every card in the
    // scrolling list has a box; one extra frame settles the step count.
    if (!_settled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _settled = true);
      });
    }

    final visible = <String>[];
    final rects = <String, Rect>{};
    for (final step in tourSteps) {
      final key = TourKeys.existing(step.id);
      final box = key?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final offset = box.localToGlobal(Offset.zero);
      if (box.size.isEmpty) continue;
      visible.add(step.id);
      rects[step.id] = offset & box.size;
    }

    // Nothing to point at: do not hold the owner hostage on an empty tour.
    if (visible.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(tourControllerProvider.notifier).finish();
      });
      return const SizedBox.shrink();
    }

    final index = tourSteps.indexWhere((step) => step.id == visible.first);
    final currentId = tourSteps[tour.index].id;
    final stepIndex = visible.contains(currentId)
        ? tour.index
        : (index < 0 ? 0 : index);
    final step = tourSteps[stepIndex];
    final rect = rects[step.id]!;
    final position = visible.indexOf(step.id);

    return Positioned.fill(
      child: _TourLayer(
        rect: rect,
        step: step,
        number: position + 1,
        total: visible.length,
        isLast: position == visible.length - 1,
        onNext: () => ref.read(tourControllerProvider.notifier).next(visible),
        onBack: position == 0
            ? null
            : () => ref.read(tourControllerProvider.notifier).back(visible),
        onSkip: () => ref.read(tourControllerProvider.notifier).finish(),
      ),
    );
  }
}

class _TourLayer extends StatelessWidget {
  const _TourLayer({
    required this.rect,
    required this.step,
    required this.number,
    required this.total,
    required this.isLast,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
  });

  final Rect rect;
  final TourStep step;
  final int number;
  final int total;
  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = context.l10n;
    final media = MediaQuery.of(context);
    final hole = rect.inflate(8);
    final cardWidth = media.size.width - 32;
    // The card goes under the element when there is room, above it otherwise.
    final below = hole.bottom + 12;
    final cardHeight = 168.0;
    final fitsBelow = below + cardHeight < media.size.height - 24;
    final top = fitsBelow ? below : (hole.top - cardHeight - 12);
    final left = ((media.size.width - cardWidth) / 2).clamp(8.0, 24.0);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(
        children: [
          // Scrim with a hole: four blocks instead of a shader, so the hole is
          // exactly the element's box on any size.
          Positioned.fill(
            child: GestureDetector(
              onTap: onNext,
              child: CustomPaint(
                painter: _SpotlightPainter(hole: hole),
              ),
            ),
          ),
          Positioned(
            left: left,
            top: top.clamp(12.0, media.size.height - cardHeight - 12),
            width: cardWidth,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: BoxDecoration(
                color: p.raised,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.line),
                boxShadow: const [
                  BoxShadow(color: Color(0x33000000), blurRadius: 18),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.brand,
                          shape: BoxShape.circle,
                        ),
                        child: Text('$number',
                            style: context.texts.labelSmall
                                ?.copyWith(color: Colors.white)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(step.title,
                            style: context.texts.titleMedium),
                      ),
                      Text('$number من $total',
                          key: const ValueKey('tour_counter'),
                          style: context.texts.labelSmall),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(step.body, style: context.texts.bodyMedium),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      TextButton(
                        onPressed: onSkip,
                        child: Text(l10n.cancel),
                      ),
                      const Spacer(),
                      if (onBack != null) ...[
                        TextButton(
                          onPressed: onBack,
                          child: const Text('السابق'),
                        ),
                        const SizedBox(width: 6),
                      ],
                      FilledButton(
                        onPressed: onNext,
                        style: FilledButton.styleFrom(
                          backgroundColor: p.brand,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(isLast ? 'تمام' : 'التالي'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({required this.hole});

  final Rect hole;

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Paint()..color = const Color(0xB3000000);
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(hole, const Radius.circular(14)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, scrim);
    canvas.drawRRect(
      RRect.fromRectAndRadius(hole, const Radius.circular(14)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFFFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.hole != hole;
}

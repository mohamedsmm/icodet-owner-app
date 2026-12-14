import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/ui/tokens.dart';

/// Everything the home-screen widget shows, in the shape every style needs.
class OwnerWidgetData {
  const OwnerWidgetData({
    required this.branch,
    required this.amount,
    required this.currency,
    required this.orders,
    required this.deltaPct,
    required this.spark,
    required this.updatedLabel,
    this.targetPct,
  });

  final String branch;

  /// Already formatted, western digits.
  final String amount;
  final String currency;
  final int orders;
  final double deltaPct;

  /// Seven days of net sales, oldest first, as relative heights.
  final List<double> spark;
  final String updatedLabel;

  /// Progress against the daily target, 0..1, when the owner has one.
  final double? targetPct;
}

enum OwnerWidgetStyle { lightCard, editorial, tinted }

/// One of the three home-screen widget designs, drawn at whatever box it gets.
///
/// The same drawing is used for the in-app preview and for the size renders, so
/// what the owner picks is what ships.
class OwnerWidgetVariant extends StatelessWidget {
  const OwnerWidgetVariant({
    super.key,
    required this.data,
    required this.style,
    required this.dark,
    this.compact = false,
  });

  final OwnerWidgetData data;
  final OwnerWidgetStyle style;
  final bool dark;

  /// True for the 2x2 size: less padding, smaller numbers, shorter sparkline.
  final bool compact;

  AppPalette get _p => dark ? AppPalette.dark : AppPalette.light;

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: switch (style) {
        OwnerWidgetStyle.lightCard => _lightCard(p),
        OwnerWidgetStyle.editorial => _editorial(p),
        OwnerWidgetStyle.tinted => _tinted(p),
      },
    );
  }

  // ---- shared pieces -------------------------------------------------------

  TextStyle _ink(AppPalette p, double size,
          {FontWeight weight = FontWeight.w700, Color? color}) =>
      TextStyle(
        fontFamily: 'IBMPlexSansArabic',
        fontSize: size,
        fontWeight: weight,
        color: color ?? p.t1,
        height: 1.05,
      );

  Widget _branchLine(AppPalette p, double size) => Text(
        data.branch,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _ink(p, size, weight: FontWeight.w600, color: p.t2),
      );

  Widget _updatedLine(AppPalette p, double size) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule_rounded, size: size + 1, color: p.t2),
          const SizedBox(width: 3),
          Text(
            data.updatedLabel,
            maxLines: 1,
            style: _ink(p, size, weight: FontWeight.w500, color: p.t2),
          ),
        ],
      );

  Widget _deltaChip(AppPalette p, {bool outlined = false}) {
    final positive = data.deltaPct >= 0;
    final rounded = data.deltaPct.round();
    final fg = positive ? p.okText : p.badText;
    final bg = outlined ? Colors.transparent : (positive ? p.okBg : p.badBg);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 5 : 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: outlined
            ? Border.all(color: fg.withValues(alpha: .35), width: 1)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            size: compact ? 11 : 12,
            color: fg,
          ),
          const SizedBox(width: 2),
          Text(
            '\u2066${positive ? '+' : ''}$rounded%\u2069',
            style:
                _ink(p, compact ? 10 : 11, weight: FontWeight.w700, color: fg),
          ),
        ],
      ),
    );
  }

  Widget _amountRow(AppPalette p, double size, {Color? color}) => Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(
            child: Text(
              data.amount,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _ink(p, size, color: color),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            data.currency,
            style: _ink(p, compact ? 10 : 11.5,
                weight: FontWeight.w600, color: color ?? p.t2),
          ),
        ],
      );

  Widget _ordersLine(AppPalette p, double size) => Text(
        '${data.orders} طلب',
        maxLines: 1,
        style: _ink(p, size, weight: FontWeight.w500, color: p.t2),
      );

  Widget _bars(AppPalette p, {required double width, required double height}) {
    final spark = data.spark.isEmpty ? const <double>[0] : data.spark;
    final top = spark.reduce(math.max);
    final low = spark.reduce(math.min);
    final span = top == low ? 1.0 : top - low;
    return SizedBox(
      width: width.isFinite ? width : null,
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < spark.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: FractionallySizedBox(
                  heightFactor:
                      (0.22 + 0.78 * ((spark[i] - low) / span)).clamp(0.14, 1.0),
                  alignment: Alignment.bottomCenter,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.brand
                          .withValues(alpha: i == spark.length - 1 ? 1 : .58),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---- 1: light card on a soft background ---------------------------------

  Widget _lightCard(AppPalette p) {
    return Container(
      padding: EdgeInsets.all(compact ? 6 : 8),
      decoration: BoxDecoration(
        color: p.isDark ? p.soft : const Color(0xFFEDF3F3),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Container(
        padding: EdgeInsets.all(compact ? 11 : 14),
        decoration: BoxDecoration(
          color: p.raised,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: p.line),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isDark ? .35 : .06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (compact)
              _updatedLine(p, 8)
            else
              Row(
                children: [
                  Expanded(child: _branchLine(p, 11.5)),
                  const SizedBox(width: 6),
                  _updatedLine(p, 9),
                ],
              ),
            _amountRow(p, compact ? 21 : 29),
            if (compact) ...[
              Row(
                children: [
                  _deltaChip(p),
                  const SizedBox(width: 5),
                  Flexible(child: _ordersLine(p, 9)),
                ],
              ),
              _bars(p, width: double.infinity, height: 12),
            ] else
              Row(
                children: [
                  _deltaChip(p),
                  const SizedBox(width: 7),
                  _ordersLine(p, 11),
                  const Spacer(),
                  _bars(p, width: 84, height: 26),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ---- 2: editorial card, sparkline behind the number ---------------------

  Widget _editorial(AppPalette p) {
    return Container(
      decoration: BoxDecoration(
        color: p.raised,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: 0.80,
                widthFactor: 1,
                child: CustomPaint(
                  painter: _AreaSparkPainter(
                    values: data.spark,
                    color: p.brand,
                    dark: p.isDark,
                  ),
                ),
              ),
            ),
          ),
          // Keeps the number readable where the sparkline passes under it.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    p.raised.withValues(alpha: 0),
                    p.raised.withValues(alpha: .78),
                    p.raised.withValues(alpha: .98),
                  ],
                  stops: const [0.40, 0.70, 0.95],
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: compact ? 6 : 8,
            child: DecoratedBox(decoration: BoxDecoration(color: p.brand)),
          ),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
                compact ? 13 : 18,
                compact ? 11 : 14,
                compact ? 11 : 14,
                compact ? 11 : 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (compact)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _updatedLine(p, 8),
                  )
                else
                  Row(
                    children: [
                      Expanded(child: _branchLine(p, 11.5)),
                      const SizedBox(width: 6),
                      _updatedLine(p, 9),
                    ],
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _amountRow(p, compact ? 23 : 31),
                    SizedBox(height: compact ? 3 : 5),
                    Row(
                      children: [
                        _deltaChip(p, outlined: true),
                        const SizedBox(width: 6),
                        Flexible(child: _ordersLine(p, compact ? 9.5 : 11)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- 3: tinted card with a target ring ----------------------------------

  Widget _tinted(AppPalette p) {
    final target = data.targetPct;
    return Container(
      padding: EdgeInsets.all(compact ? 11 : 14),
      decoration: BoxDecoration(
        color: p.brandLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.brand.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (compact)
            _updatedLine(p, 8)
          else
            Row(
              children: [
                Expanded(child: _branchLine(p, 11.5)),
                const SizedBox(width: 6),
                _updatedLine(p, 9),
              ],
            ),
          if (compact)
            _amountRow(p, 21, color: p.brandDark)
          else
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _amountRow(p, 28, color: p.brandDark),
                      const SizedBox(height: 5),
                      _deltaChip(p, outlined: true),
                    ],
                  ),
                ),
                if (target != null) ...[
                  const SizedBox(width: 6),
                  _TargetRing(
                    progress: target.clamp(0.0, 1.0),
                    color: p.brand,
                    track: p.brand.withValues(alpha: .22),
                    textColor: p.brandDark,
                    size: 46,
                  ),
                ],
              ],
            ),
          if (compact)
            Row(
              children: [
                _deltaChip(p, outlined: true),
                const SizedBox(width: 5),
                Flexible(child: _ordersLine(p, 9)),
              ],
            )
          else
            Row(
              children: [
                _ordersLine(p, 11),
                const Spacer(),
                _bars(p, width: 78, height: 18),
              ],
            ),
          if (compact) _bars(p, width: double.infinity, height: 12),
        ],
      ),
    );
  }
}

class _AreaSparkPainter extends CustomPainter {
  const _AreaSparkPainter({
    required this.values,
    required this.color,
    required this.dark,
  });

  final List<double> values;
  final Color color;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final top = values.reduce(math.max);
    final bottom = values.reduce(math.min);
    final span = (top - bottom) == 0 ? 1.0 : (top - bottom);
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        Offset(
          size.width - (i / (values.length - 1)) * size.width,
          size.height * 0.92 -
              ((values[i] - bottom) / span) * size.height * 0.62,
        ),
    ];

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      line.lineTo(point.dx, point.dy);
    }
    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: dark ? .30 : .20),
            color.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: dark ? .85 : .55),
    );
  }

  @override
  bool shouldRepaint(_AreaSparkPainter old) =>
      old.values != values || old.color != color || old.dark != dark;
}

class _TargetRing extends StatelessWidget {
  const _TargetRing({
    required this.progress,
    required this.color,
    required this.track,
    required this.textColor,
    required this.size,
  });

  final double progress;
  final Color color;
  final Color track;
  final Color textColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(progress: progress, color: color, track: track),
        child: Center(
          child: Text(
            '\u2066${(progress * 100).round()}%\u2069',
            style: TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: size * .26,
              fontWeight: FontWeight.w700,
              color: textColor,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * .11;
    final rect = Offset.zero & size;
    final inner = rect.deflate(stroke / 2);
    canvas.drawArc(
      inner,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    canvas.drawArc(
      inner,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}

import 'package:material_ui/material_ui.dart';

import 'package:owner/api/models/session.dart';
import '../money.dart';
import 'tokens.dart';

/// Soft or raised card, radius 18, 12px gap like the prototype.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.raised = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    this.onTap,
    this.color,
    this.borderColor,
    this.margin = const EdgeInsets.only(top: AppSizes.cardGap),
    this.radius = AppSizes.radiusCard,
  });

  final Widget child;
  final bool raised;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final EdgeInsets margin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radiusValue = BorderRadius.circular(radius);
    final body = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? (raised ? p.raised : p.soft),
        borderRadius: radiusValue,
        border: Border.all(color: borderColor ?? p.line),
        boxShadow: raised && !p.isDark
            ? const [
                BoxShadow(
                  color: Color(0x0F10282E),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                )
              ]
            : null,
      ),
      child: child,
    );
    if (onTap == null) return body;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: body,
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: p.soft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.bodySmall,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.titleSmall,
          ),
        ],
      ),
    );
  }
}

/// Stat tile with the change versus the previous period underneath.
class ReportStatTile extends StatelessWidget {
  const ReportStatTile({
    super.key,
    required this.label,
    required this.value,
    this.changePct,
  });

  final String label;
  final String value;
  final double? changePct;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final change = changePct;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: p.soft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.bodySmall,
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: context.texts.titleSmall),
          ),
          if (change != null)
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                '${change >= 0 ? '+' : ''}${formatPercent(change)}%',
                maxLines: 1,
                style: context.texts.labelSmall?.copyWith(
                  color: change >= 0 ? p.ok : p.bad,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.background,
    this.foreground,
    this.icon,
  });

  final String label;
  final Color? background;
  final Color? foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = foreground ?? p.t2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background ?? p.soft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: context.texts.labelSmall?.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}

class AlertCard extends StatelessWidget {
  const AlertCard({
    super.key,
    required this.background,
    required this.foreground,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: background,
      borderColor: background,
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 22, color: foreground),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.texts.titleMedium?.copyWith(color: foreground),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: context.texts.bodySmall
                        ?.copyWith(color: foreground.withValues(alpha: .85)),
                  ),
              ],
            ),
          ),
          if (onTap != null)
            // Forward in Arabic points left; stop the framework mirroring it.
            Icon(
              Icons.chevron_left,
              size: 20,
              color: foreground,
              textDirection: TextDirection.ltr,
            ),
        ],
      ),
    );
  }
}

class MiniBars extends StatelessWidget {
  const MiniBars({
    super.key,
    required this.values,
    this.height = 46,
    this.color = Colors.white,
    this.dimColor,
    this.highlightLast = true,
    this.gap = 5,
    this.zeroColor,
  });

  final List<double> values;
  final double height;
  final Color color;
  final Color? dimColor;
  final bool highlightLast;
  final double gap;

  /// Drawn as a flat floor mark for an hour with no sales, so an empty hour
  /// reads as empty instead of as a tiny sale.
  final Color? zeroColor;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return SizedBox(height: height);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final safeMax = maxValue <= 0 ? 1.0 : maxValue;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(
              child: FractionallySizedBox(
                heightFactor: values[i] <= 0
                    ? 0.03
                    : (values[i] / safeMax).clamp(0.06, 1.0),
                alignment: Alignment.bottomCenter,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: values[i] <= 0
                        ? (zeroColor ?? dimColor ?? color.withValues(alpha: .2))
                        : highlightLast && i == values.length - 1
                            ? color
                            : (dimColor ?? color.withValues(alpha: .4)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.height = 6,
    this.background,
    this.color,
    this.radius = 3,
  });

  final double value;
  final double height;
  final Color? background;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        height: height,
        color: background ?? p.line,
        child: FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: value.clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(
              color: color ?? p.brand,
              borderRadius: BorderRadius.circular(radius),
            ),
          ),
        ),
      ),
    );
  }
}

class FlashText extends StatefulWidget {
  const FlashText({
    super.key,
    required this.text,
    required this.style,
    this.flashColor = const Color(0xFF86EFAC),
  });

  final String text;
  final TextStyle? style;
  final Color flashColor;

  @override
  State<FlashText> createState() => _FlashTextState();
}

class _FlashTextState extends State<FlashText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void didUpdateWidget(FlashText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.style?.color ?? Colors.white;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeOut.transform(_controller.value);
        final color = Color.lerp(widget.flashColor, base, t)!;
        return Text(widget.text, style: widget.style?.copyWith(color: color));
      },
    );
  }
}

class SegmentedPicker<T> extends StatelessWidget {
  const SegmentedPicker({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.margin = const EdgeInsets.only(top: 10),
  });

  final List<({T value, String label})> options;
  final T value;
  final ValueChanged<T> onChanged;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.soft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          for (final option in options)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(option.value),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: option.value == value ? p.raised : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: option.value == value && !p.isDark
                        ? const [
                            BoxShadow(
                              color: Color(0x1A000000),
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            )
                          ]
                        : null,
                  ),
                  child: Text(
                    option.label,
                    textAlign: TextAlign.center,
                    style: context.texts.labelMedium?.copyWith(
                      color: option.value == value ? p.brandDark : p.t2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ChipsRow extends StatelessWidget {
  const ChipsRow({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final label = labels[index];
          final on = label == selected;
          return GestureDetector(
            onTap: () => onSelected(label),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? p.brand : p.raised,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: on ? p.brand : p.line),
              ),
              child: Text(
                label,
                style: context.texts.labelMedium?.copyWith(
                  color: on ? Colors.white : p.t1,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 46,
        height: 27,
        decoration: BoxDecoration(
          color: value ? p.brand : const Color(0xFF9FB3B8),
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          alignment: value ? Alignment.centerLeft : Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Container(
              width: 21,
              height: 21,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.icon,
    required this.title,
    this.meta,
    this.onTap,
    this.trailing,
    this.iconColor,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String? meta;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? iconColor;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.line)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: p.brandLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: iconColor ?? p.brandDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.texts.titleMedium),
                  if (meta != null) Text(meta!, style: context.texts.bodySmall),
                ],
              ),
            ),
            ?trailing,
            if (trailing == null && onTap != null && showChevron)
              Icon(Icons.chevron_left, size: 20, color: p.t2, textDirection: TextDirection.ltr),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.color,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 10),
      child: Column(
        children: [
          Icon(icon, size: 56, color: color ?? p.ok),
          const SizedBox(height: 6),
          Text(title, style: context.texts.titleMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: context.texts.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    required this.height,
    this.width,
    this.radius = 10,
  });

  final double height;
  final double? width;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: p.soft.withValues(alpha: .6 + 0.4 * _controller.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

class AppToast {
  static void show(BuildContext context, String message) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final entry = OverlayEntry(
      builder: (context) => Positioned(
        left: 16,
        right: 16,
        bottom: 96,
        child: IgnorePointer(
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: context.texts.bodyMedium?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future<void>.delayed(AppDurations.toast, entry.remove);
  }
}

class CountdownBar extends StatelessWidget {
  const CountdownBar({
    super.key,
    required this.remaining,
    required this.total,
    this.height = 3,
  });

  final Duration remaining;
  final Duration total;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final totalMs = total.inMilliseconds <= 0 ? 1 : total.inMilliseconds;
    final ratio = remaining.inMilliseconds / totalMs;
    final urgent = remaining.inSeconds < 60;
    return AppProgressBar(
      value: ratio,
      height: height,
      color: urgent ? p.bad : p.brand,
    );
  }
}

/// Bottom sheet asking to pick a branch. Returns the branch id, or -1 for all.
Future<int?> showBranchPicker({
  required BuildContext context,
  required List<Branch> branches,
  required int? selectedId,
  required String allLabel,
  required String title,
  required String cancelLabel,
}) {
  final p = context.palette;
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: p.raised,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(title, style: context.texts.titleMedium),
            const SizedBox(height: 6),
            _BranchOption(
              label: allLabel,
              selected: selectedId == null,
              onTap: () => Navigator.of(context).pop(-1),
            ),
            for (final branch in branches)
              _BranchOption(
                label: branch.name,
                selected: selectedId == branch.id,
                onTap: () => Navigator.of(context).pop(branch.id),
              ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(cancelLabel),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BranchOption extends StatelessWidget {
  const _BranchOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: context.texts.bodyLarge?.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? p.brandDark : p.t1,
                ),
              ),
            ),
            if (selected) Icon(Icons.check, size: 20, color: p.brand),
          ],
        ),
      ),
    );
  }
}

/// Danger confirmation sheet. Returns true when the owner confirms.
Future<bool> showConfirmSheet({
  required BuildContext context,
  required String title,
  required String body,
  required String confirmLabel,
  required String cancelLabel,
  bool danger = true,
}) async {
  final p = context.palette;
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: p.raised,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: context.texts.titleMedium),
            const SizedBox(height: 6),
            Text(body, style: context.texts.bodyMedium?.copyWith(color: p.t2)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: AppSizes.heightButton,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.line),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusField),
                        ),
                      ),
                      child: Text(cancelLabel,
                          style: context.texts.labelLarge
                              ?.copyWith(color: p.t1)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: AppSizes.heightButton,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: danger ? p.bad : p.brand,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusField),
                        ),
                      ),
                      child: Text(
                        confirmLabel,
                        style: context.texts.labelLarge
                            ?.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Money + currency, e.g. "48,250 ج.م".
class MoneyText extends StatelessWidget {
  const MoneyText({
    super.key,
    required this.amount,
    required this.currency,
    this.style,
    this.currencyStyle,
  });

  final Money amount;
  final String currency;
  final TextStyle? style;
  final TextStyle? currencyStyle;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: amount.formatted, style: style),
            TextSpan(
              text: ' $currency',
              style: currencyStyle ??
                  style?.copyWith(fontSize: (style?.fontSize ?? 14) * .55),
            ),
          ],
        ),
      ),
    );
  }
}

/// One error card for every screen: a plain sentence plus a retry button.
class AppErrorCard extends StatelessWidget {
  const AppErrorCard({
    super.key,
    required this.title,
    this.message,
    required this.retryLabel,
    this.onRetry,
    this.icon = Icons.cloud_off_rounded,
  });

  final String title;
  final String? message;
  final String retryLabel;
  final VoidCallback? onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      margin: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          Icon(icon, size: 40, color: p.bad),
          const SizedBox(height: 8),
          Text(title,
              textAlign: TextAlign.center,
              style: context.texts.titleMedium),
          if (message != null) ...[
            const SizedBox(height: 2),
            Text(message!,
                textAlign: TextAlign.center,
                style: context.texts.bodySmall),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: AppSizes.heightButton,
              child: FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(backgroundColor: p.brand),
                child: Text(retryLabel),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

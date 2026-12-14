import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/ui/tokens.dart';

/// How an alert looks in the Android shade, drawn inside the app so the owner
/// can see it before one arrives. Mirrors the channel settings in
/// `LocalNotifications` (high-importance channel, accent colour, inline actions).
class NotificationPreviewCard extends StatelessWidget {
  const NotificationPreviewCard({
    super.key,
    required this.title,
    required this.body,
    required this.branch,
    required this.time,
    this.withActions = true,
  });

  final String title;
  final String body;
  final String branch;
  final String time;
  final bool withActions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.isDark ? p.raised : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.brand,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.notifications,
                    size: 12, color: Colors.white),
              ),
              const SizedBox(width: 6),
              Text('iCodet Owner',
                  style: context.texts.labelSmall?.copyWith(color: p.t2)),
              const SizedBox(width: 6),
              Text('·', style: context.texts.labelSmall?.copyWith(color: p.t2)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  branch,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelSmall?.copyWith(color: p.t2),
                ),
              ),
              Text(time,
                  style: context.texts.labelSmall?.copyWith(color: p.t2)),
            ],
          ),
          const SizedBox(height: 6),
          Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.texts.titleMedium),
          const SizedBox(height: 2),
          Text(body, style: context.texts.bodySmall),
          if (withActions) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.brand,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(l10n.actionApprove,
                        style: context.texts.labelMedium
                            ?.copyWith(color: Colors.white)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.raised,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.line),
                    ),
                    child: Text(l10n.actionReject,
                        style: context.texts.labelMedium
                            ?.copyWith(color: p.t1)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

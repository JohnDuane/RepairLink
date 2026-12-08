import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/models/app_notification.dart';

IconData _iconFor(NotificationKind kind) {
  switch (kind) {
    case NotificationKind.repairIssue:
      return Icons.warning_amber_rounded;
    case NotificationKind.repairStarted:
      return Icons.build_outlined;
    case NotificationKind.repairComplete:
      return Icons.check_circle_outline;
    case NotificationKind.quoteReceived:
      return Icons.description_outlined;
  }
}

/// Customer notification card: icon, title, time, message and an optional
/// action link (e.g. "View note"). Unread items get a teal border and dot.
///
/// [onTap] fires when the card is tapped, [onAction] when the action link
/// is tapped.
class CustNotificationCard extends StatelessWidget {
  final AppNotification item;
  final VoidCallback onTap;
  final VoidCallback onAction;

  const CustNotificationCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final unread = !item.isRead;

    return AppCard(
      padding: const EdgeInsets.all(14),
      color: unread ? Colors.teal.withValues(alpha: 0.10) : null,
      borderColor: unread ? Colors.teal : Colors.white12,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: unread
                  ? Colors.teal.withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.05),
              border: Border.all(
                color: unread
                    ? Colors.teal.withValues(alpha: 0.5)
                    : Colors.white24,
              ),
            ),
            child: Icon(
              _iconFor(item.kind),
              size: 20,
              color: unread ? Colors.teal : Colors.white70,
            ),
          ),
          const SizedBox(width: 12),

          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (unread) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.teal,
                        ),
                      ),
                    ],
                    const Spacer(),
                    Text(
                      item.timeLabel,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.body,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
                if (item.actionLabel != null) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onAction,
                    behavior: HitTestBehavior.opaque,
                    child: Text(
                      item.actionLabel!,
                      style: const TextStyle(
                        color: Colors.teal,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
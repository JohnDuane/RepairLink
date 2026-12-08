import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/components/custnotifcards.dart';
import 'package:repairlink/models/app_notification.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/views/customer/notifications/viewnote.dart';
import 'package:repairlink/views/customer/notifications/viewquote.dart';
import 'package:repairlink/views/customer/notifications/lar.dart';

import 'package:repairlink/data/dummy_data.dart';

/// Customer notifications tab: filter chips, "Today" and "Earlier" groups.
///
/// [onUnreadChanged] reports the unread count (on load and after every
/// change) so the parent can update the bottom-nav badge.
class CustomerNotifications extends StatefulWidget {
  final ValueChanged<int>? onUnreadChanged;

  const CustomerNotifications({super.key, this.onUnreadChanged});

  @override
  State<CustomerNotifications> createState() => _CustomerNotificationsState();
}

class _CustomerNotificationsState extends State<CustomerNotifications> {
  static const _filters = ['All', 'Repairs', 'Quotes'];

  String _filter = 'All';

  // TODO: replace the sample data with Firestore notifications.
  late List<AppNotification> _items;

  @override
  void initState() {
    super.initState();

    _items = [...notificationsCollection];

    WidgetsBinding.instance.addPostFrameCallback((_) => _reportUnread());
  }

  int get _unread => _items.where((n) => !n.isRead).length;

  void _reportUnread() => widget.onUnreadChanged?.call(_unread);

  void _update(VoidCallback change) {
    setState(change);
    _reportUnread();
  }

  void _markRead(String id) {
    _update(() {
      _items = [
        for (final n in _items) n.id == id ? n.copyWith(isRead: true) : n,
      ];
    });
  }

  void _markAllRead() {
    _update(() {
      _items = [for (final n in _items) n.copyWith(isRead: true)];
    });
  }

  bool _matchesFilter(AppNotification n) {
    switch (_filter) {
      case 'Repairs':
        return n.kind.category == NotificationCategory.repair;
      case 'Quotes':
        return n.kind.category == NotificationCategory.quote;
      default:
        return true;
    }
  }

  /// Opens the page behind the notification's action link.
  /// Opens the page behind the notification's action link.
  void _openAction(AppNotification n) {
    // "View note" opens the technician's note for that repair.
    if (n.kind == NotificationKind.repairIssue && n.repairId != null) {
      // TODO: load the repair from Firestore instead of the sample data.
      final repair = repairById(n.repairId!);
      if (repair != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ViewNotePage(repair: repair),
          ),
        );
        return;
      }
    }

    // "View quote" opens the quote the shop sent.
    if (n.kind == NotificationKind.quoteReceived && n.quoteId != null) {
      // TODO: load the quote request from Firestore instead of the sample data.
      final quote = quoteRequestById(n.quoteId!);
      if (quote != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ViewQuotePage(request: quote),
          ),
        );
        return;
      }
    }

    // "Leave a review" opens the review form for the finished repair.
    if (n.kind == NotificationKind.repairComplete && n.repairId != null) {
      // TODO: load the finished repair from Firestore instead of the sample data.
      final repair = reviewableRepairById(n.repairId!);
      if (repair != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LeaveReviewPage(repair: repair),
          ),
        );
        return;
      }
    }

    // TODO: navigate to the chat.
    showComingSoon(context, n.actionLabel ?? n.title);
  }

  @override
  Widget build(BuildContext context) {
    final visible = _items.where(_matchesFilter).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final today = visible.where((n) => n.isToday).toList();
    final earlier = visible.where((n) => !n.isToday).toList();
    final unread = _unread;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      children: [
        // Header
        Row(
          children: [
            const Expanded(
              child: Text(
                'Notifications',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Mark all as read',
              icon: const Icon(Icons.done_all, color: Colors.white70),
              onPressed: unread == 0 ? null : _markAllRead,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(
              unread == 0 ? "You're all caught up" : '$unread unread',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            if (unread > 0) ...[
              const Text(
                ' · ',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              GestureDetector(
                onTap: _markAllRead,
                child: const Text(
                  'Mark all as read',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),

        // Filter chips
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final f in _filters) ...[
                AppFilterChip(
                  label: f,
                  selected: _filter == f,
                  onTap: () => setState(() => _filter = f),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        if (visible.isEmpty)
          const EmptyState(
            icon: Icons.notifications_none,
            title: 'No notifications here',
          ),

        if (today.isNotEmpty) ...[
          const SectionLabel('TODAY'),
          for (final n in today) _cardFor(n),
        ],
        if (earlier.isNotEmpty) ...[
          const SizedBox(height: 8),
          const SectionLabel('EARLIER'),
          for (final n in earlier) _cardFor(n),
        ],
      ],
    );
  }

  Widget _cardFor(AppNotification n) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CustNotificationCard(
        item: n,
        onTap: () => _markRead(n.id),
        onAction: () {
          _markRead(n.id);
          _openAction(n);
        },
      ),
    );
  }
}
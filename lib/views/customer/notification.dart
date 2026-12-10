 import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/components/custnotifcards.dart';
import 'package:repairlink/models/app_notification.dart';
import 'package:repairlink/service/app_service.dart';
import 'package:repairlink/views/customer/profile/myquotereq.dart';
import 'package:repairlink/views/customer/repair_history.dart';

class CustomerNotifications extends StatefulWidget {
  final ValueChanged<int>? onUnreadChanged;

  const CustomerNotifications({super.key, this.onUnreadChanged});

  @override
  State<CustomerNotifications> createState() => _CustomerNotificationsState();
}

class _CustomerNotificationsState extends State<CustomerNotifications> {
  static const _filters = ['All', 'Repairs', 'Quotes'];
  String _filter = 'All';
  final AppService _service = AppService();
  List<AppNotification> _currentItems = [];

  int get _unread => _currentItems.where((n) => !n.isRead).length;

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

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppNotification>>(
      stream: _service.customerNotificationsStream(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          _currentItems = snapshot.data!;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            widget.onUnreadChanged?.call(_unread);
          });
        }

        final visible = _currentItems.where(_matchesFilter).toList();
        final today = visible.where((n) => n.isToday).toList();
        final earlier = visible.where((n) => !n.isToday).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          children: [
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
              ],
            ),
            const SizedBox(height: 16),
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
            if (snapshot.connectionState == ConnectionState.waiting)
              const Center(
                child: CircularProgressIndicator(color: Colors.teal),
              ),
            if (visible.isEmpty &&
                snapshot.connectionState != ConnectionState.waiting)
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
      },
    );
  }

  Widget _cardFor(AppNotification n) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CustNotificationCard(
        item: n,
        onTap: () async {
          if (!n.isRead) {
            try {
              await _service.markNotificationRead(n.id);
            } catch (e) {
              debugPrint('Mark read error: $e');
            }
          }
        },
        onAction: () {
          if (n.kind == NotificationKind.quoteReceived &&
              n.quoteId != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const MyQuoteRequests(),
              ),
            );
          } else if (n.repairId != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RepairHistoryPage(),
              ),
            );
          }
        },
      ),
    );
  }
}
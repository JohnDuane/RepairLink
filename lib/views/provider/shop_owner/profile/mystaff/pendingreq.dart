import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/models/staff_request.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/formatters.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/views/provider/shop_owner/profile/mystaff/addstaff.dart';

import 'package:repairlink/data/dummy_data.dart';

/// Shop owner "Technicians" requests page: invites the shop sent, and
/// requests from technicians who want to join.
///
/// [onChanged] reports the number of pending requests after every change so
/// the previous page can update its badge.
class PendingRequests extends StatefulWidget {
  final ValueChanged<int>? onChanged;

  const PendingRequests({super.key, this.onChanged});

  @override
  State<PendingRequests> createState() => _PendingRequestsState();
}

class _PendingRequestsState extends State<PendingRequests> {
  // TODO: load these from Firestore instead of the sample data.
  late List<StaffRequest> _requests = [...staffRequestsCollection];

  List<StaffRequest> get _sent => _requests.where((r) => r.isSent).toList();
  List<StaffRequest> get _received =>
      _requests.where((r) => r.isReceived).toList();

  void _remove(StaffRequest request, String message) {
    // TODO: update the request in Firestore.
    setState(() => _requests.removeWhere((r) => r.id == request.id));
    widget.onChanged?.call(_requests.length);
    showAppSnack(context, message);
  }

  void _accept(StaffRequest r) {
    // TODO: also add the technician to the shop's staff in Firestore.
    _remove(r, '${r.name} joined your shop.');
  }

  @override
  Widget build(BuildContext context) {
    final sent = _sent;
    final received = _received;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Text(
                      'Technicians',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),

            Expanded(
              child: _requests.isEmpty
                  ? const EmptyState(
                      icon: Icons.group_add_outlined,
                      title: 'No pending requests',
                      subtitle: 'Invites and join requests will show up here.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      children: [
                        if (sent.isNotEmpty) ...[
                          const SectionLabel('SENT BY YOU'),
                          for (final r in sent) ...[
                            _SentCard(
                              request: r,
                              onCancel: () =>
                                  _remove(r, 'Invite to ${r.name} cancelled.'),
                            ),
                            const SizedBox(height: 12),
                          ],
                          const SizedBox(height: 12),
                        ],
                        if (received.isNotEmpty) ...[
                          const SectionLabel('REQUESTS TO JOIN'),
                          for (final r in received) ...[
                            _ReceivedCard(
                              request: r,
                              onDecline: () =>
                                  _remove(r, 'Request from ${r.name} declined.'),
                              onAccept: () => _accept(r),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ],
                    ),
            ),

            // Add technician
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: AppPrimaryButton(
                label: '+ Add technician',
                // TODO: push AddStaff (addstaff.dart).
                onPressed: () async {
                  final sent = await Navigator.push<StaffRequest>(
                    context,
                    MaterialPageRoute(builder: (context) => const AddStaff()),
                  );
                  if (sent == null || !mounted) return;
                  // TODO: the AddStaff page should save this to Firestore.
                  setState(() => _requests.insert(0, sent));
                  widget.onChanged?.call(_requests.length);
                  showAppSnack(context, 'Invite sent to ${sent.name}.');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

/// An invite the shop sent: name, "Sent 2h ago", Pending pill, Cancel invite.
class _SentCard extends StatelessWidget {
  final StaffRequest request;
  final VoidCallback onCancel;

  const _SentCard({required this.request, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final ago = timeAgo(request.createdAt);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ago == 'now' ? 'Sent just now' : 'Sent $ago ago',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const _PendingPill(),
            ],
          ),
          const SizedBox(height: 14),
          AppOutlinedButton(label: 'Cancel invite', onPressed: onCancel),
        ],
      ),
    );
  }
}

/// A technician's request to join: name, specialty + time, message and
/// Decline / Accept buttons.
class _ReceivedCard extends StatelessWidget {
  final StaffRequest request;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  const _ReceivedCard({
    required this.request,
    required this.onDecline,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    final r = request;
    final subtitle = [
      if ((r.specialty ?? '').isNotEmpty) r.specialty!,
      '${timeAgo(r.createdAt)} ago',
    ].join(' · ');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          if ((r.message ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              '"${r.message}"',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppOutlinedButton(label: 'Decline', onPressed: onDecline),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppPrimaryButton(label: 'Accept', onPressed: onAccept),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Small amber "Pending" pill.
class _PendingPill extends StatelessWidget {
  const _PendingPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
      ),
      child: const Text(
        'Pending',
        style: TextStyle(
          color: Colors.amber,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
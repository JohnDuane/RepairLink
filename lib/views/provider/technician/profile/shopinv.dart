import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/models/provider_listing.dart';
import 'package:repairlink/models/staff_request.dart';
import 'package:repairlink/service/app_service.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/formatters.dart';
import 'package:repairlink/utils/snackbars.dart';

/// "2h ago", or "just now" for anything under a minute.
String _agoLabel(DateTime t) {
  final ago = timeAgo(t);
  return ago == 'now' ? 'just now' : '$ago ago';
}

/// Technician "Shop invitations" page: invites from shops and requests the
/// technician sent to join a shop.
///
/// Reuses [StaffRequest] from the technician's side: [StaffRequest.name] is the
/// shop, 'received' is an invite from it and 'sent' is a request to join it.
class TechShopInvitations extends StatefulWidget {
  const TechShopInvitations({super.key});

  @override
  State<TechShopInvitations> createState() => _TechShopInvitationsState();
}

class _TechShopInvitationsState extends State<TechShopInvitations> {
  // TODO: load these from Firestore instead of the sample data.
  final List<StaffRequest> _requests = [...techShopRequestsCollection];

  // shop name -> listing, loaded from Firestore
  Map<String, ProviderListing> _shops = {};

  @override
  void initState() {
    super.initState();
    _loadShops();
  }

  Future<void> _loadShops() async {
    try {
      final all = await AppService().fetchProviders();
      if (!mounted) return;
      setState(() => _shops = {for (final p in all) p.name: p});
    } catch (_) {
      // Cards just won't show the specialty and distance.
    }
  }

  void _remove(StaffRequest request, String message) {
    // TODO: update the request in Firestore.
    setState(() => _requests.removeWhere((r) => r.id == request.id));
    showAppSnack(context, message);
  }

  void _accept(StaffRequest r) {
    // TODO: also add the technician to the shop's staff in Firestore.
    _remove(r, 'You joined ${r.name}.');
  }

  @override
  Widget build(BuildContext context) {
    final invites = _requests.where((r) => r.isReceived).toList();
    final sent = _requests.where((r) => r.isSent).toList();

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
                  const SizedBox(width: 4),
                  const Text(
                    'Shop invitations',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _requests.isEmpty
                  ? const EmptyState(
                      icon: Icons.storefront_outlined,
                      title: 'No invitations yet',
                      subtitle: 'Invites and requests will show up here.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      children: [
                        if (invites.isNotEmpty) ...[
                          const SectionLabel('INVITES FOR YOU'),
                          for (final r in invites) ...[
                            _InviteCard(
                              request: r,
                              shop: _shops[r.name],
                              onDecline: () => _remove(
                                r,
                                'Invite from ${r.name} declined.',
                              ),
                              onAccept: () => _accept(r),
                            ),
                            const SizedBox(height: 12),
                          ],
                          const SizedBox(height: 12),
                        ],
                        if (sent.isNotEmpty) ...[
                          const SectionLabel('REQUESTS YOU SENT'),
                          for (final r in sent) ...[
                            _SentCard(
                              request: r,
                              onCancel: () => _remove(
                                r,
                                'Request to ${r.name} cancelled.',
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'Joining a shop adds you to its team. '
                            'You can still take your own jobs.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),

            // Find a shop
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: AppPrimaryButton(
                label: 'Find a shop to join',
                // TODO: open the shop search page.
                onPressed: () => showComingSoon(context, 'Find a shop'),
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

/// An invite from a shop: details, message and Decline / Accept.
class _InviteCard extends StatelessWidget {
  final StaffRequest request;
  final ProviderListing? shop;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  const _InviteCard({
    required this.request,
    required this.shop,
    required this.onDecline,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    final r = request;
    final shop = this.shop;
    final message = r.message ?? '';
    final subtitle = [
      if (shop != null && shop.specialty.isNotEmpty) shop.specialty,
      if (shop != null && shop.distanceKm > 0) '${shop.distanceKm} km',
      _agoLabel(r.createdAt),
    ].join(' · ');

    return AppCard(
      borderColor: Colors.teal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(title: r.name, subtitle: subtitle, pill: 'New'),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              '"$message"',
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
                child: AppOutlinedButton(
                  label: 'Decline',
                  onPressed: onDecline,
                ),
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

/// A request the technician sent: shop, "Sent 1d ago" and Cancel request.
class _SentCard extends StatelessWidget {
  final StaffRequest request;
  final VoidCallback onCancel;

  const _SentCard({required this.request, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(
            title: request.name,
            subtitle: 'Sent ${_agoLabel(request.createdAt)}',
            pill: 'Pending',
          ),
          const SizedBox(height: 14),
          AppOutlinedButton(label: 'Cancel request', onPressed: onCancel),
        ],
      ),
    );
  }
}

/// Shop name and subtitle on the left, an amber pill on the right.
class _CardHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String pill;

  const _CardHeader({
    required this.title,
    required this.subtitle,
    required this.pill,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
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
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
          ),
          child: Text(
            pill,
            style: const TextStyle(
              color: Colors.amber,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/models/quote_request.dart';
import 'package:repairlink/service/app_service.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

String _peso(double v) {
  final s = v.toStringAsFixed(0);
  final withCommas = s.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '₱$withCommas';
}

/// "30 days" -> "30-day warranty", "None" -> "No warranty".
String _warrantyLabel(String warranty) {
  final w = warranty.trim();
  if (w.toLowerCase() == 'none') return 'No warranty';
  final days = RegExp(r'^(\d+)\s*days?$', caseSensitive: false).firstMatch(w);
  if (days != null) return '${days.group(1)}-day warranty';
  return '$w warranty';
}

/// "View quote" page, opened from a quote notification.
/// Shows the price a shop or technician quoted, with Decline / Accept quote.
class ViewQuotePage extends StatelessWidget {
  final QuoteRequest request;

  ViewQuotePage({super.key, required this.request});

  final AppService _service = AppService();

  Future<void> _respond(BuildContext context, bool accept) async {
    try {
      await _service.respondToQuote(quoteId: request.id, accept: accept);
      if (!context.mounted) return;
      showAppSnack(context, accept ? 'Quote accepted.' : 'Quote declined.');
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Respond to quote error: $e');
      if (context.mounted) {
        showAppSnack(context, 'Could not update the quote. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = request;
    final price = r.price;
    final eta = (r.eta ?? '').trim();
    final warranty = (r.warranty ?? '').trim();
    final note = (r.note ?? '').trim();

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
                    'Quote',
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                children: [
                  // Who quoted what
                  Text(
                    '${r.provider} quoted your ${r.device}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 8),

                  // Price
                  Text(
                    price == null ? '-' : _peso(price),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.teal,
                      fontSize: 44,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Repair time + warranty
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (eta.isNotEmpty)
                        _InfoPill(icon: Icons.schedule, label: eta),
                      if (warranty.isNotEmpty)
                        _InfoPill(
                          icon: Icons.shield_outlined,
                          label: _warrantyLabel(warranty),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // The customer's own request
                  _InfoCard(label: 'YOUR REQUEST', text: r.issue),

                  // The shop's note
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _InfoCard(label: 'NOTE FROM THE SHOP', text: note),
                  ],
                ],
              ),
            ),

            // Actions
            _ActionBar(
              canAnswer: r.status == 'Quoted',
              onDecline: () => _respond(context, false),
              onAccept: () => _respond(context, true),
              onClose: () => Navigator.pop(context),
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

/// Teal-outlined card with a small label and a paragraph.
class _InfoCard extends StatelessWidget {
  final String label;
  final String text;

  const _InfoCard({required this.label, required this.text});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderColor: Colors.teal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(label),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small rounded pill with an icon, e.g. "1 to 2 days".
class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white70),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// Bottom bar: Decline + Accept quote. If the quote was already answered
/// (Accepted / Declined), only a Back button is shown.
class _ActionBar extends StatelessWidget {
  final bool canAnswer;
  final VoidCallback onDecline;
  final VoidCallback onAccept;
  final VoidCallback onClose;

  const _ActionBar({
    required this.canAnswer,
    required this.onDecline,
    required this.onAccept,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: canAnswer
          ? Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppOutlinedButton(
                    label: 'Decline',
                    onPressed: onDecline,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: AppPrimaryButton(
                    label: 'Accept quote',
                    onPressed: onAccept,
                  ),
                ),
              ],
            )
          : AppOutlinedButton(label: 'Back', onPressed: onClose),
    );
  }
}
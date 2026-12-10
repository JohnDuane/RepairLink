import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/photo_strip.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/models/shop_quote_request.dart';
import 'package:repairlink/service/app_service.dart';

String _peso(double v) {
  final s = v.toStringAsFixed(0);
  final withCommas = s.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '₱$withCommas';
}

/// '10m', '3h' or '2d'.
String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'now';
  if (d.inMinutes < 60) return '${d.inMinutes}m';
  if (d.inHours < 24) return '${d.inHours}h';
  return '${d.inDays}d';
}

/// Shop owner quotes tab: status chips, then the requests for that status.
///
/// [onNewChanged] reports the number of new requests (on load and after
/// every change) so the parent can update the bottom-nav badge.
class ShopQuotes extends StatefulWidget {
  final ValueChanged<int>? onNewChanged;

  const ShopQuotes({super.key, this.onNewChanged});

  @override
  State<ShopQuotes> createState() => _ShopQuotesState();
}

class _ShopQuotesState extends State<ShopQuotes> {
  static const _filters = [
    'New',
    'Quoted',
    'Accepted',
    'Declined',
    'In Progress'
  ];

  String _filter = 'New';

  final _service = AppService();
  late final Stream<List<ShopQuoteRequest>> _requests =
      _service.providerQuoteRequestsStream();

  int _count(List<ShopQuoteRequest> list, String status) =>
      list.where((r) => r.status == status).length;

  void _reportNew(List<ShopQuoteRequest> list) =>
      widget.onNewChanged?.call(_count(list, 'New'));

  Future<void> _openEstimate(ShopQuoteRequest request) async {
    final result = await showModalBottomSheet<(double, String, String, String)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _EstimateSheet(request: request),
    );

    if (result == null || !mounted) return;

    try {
      await _service.sendQuoteEstimate(
        quoteId: request.id,
        price: result.$1,
        eta: result.$2,
        warranty: result.$3,
        note: result.$4,
      );
      if (!mounted) return;
      showAppSnack(context, 'Estimate sent.');
    } catch (e) {
      debugPrint('Send estimate error: $e');
      if (mounted) {
        showAppSnack(context, 'Could not send estimate. Try again.');
      }
    }
  }

  Future<void> _startRepair(ShopQuoteRequest request) async {
    try {
      await _service.startRepairFromQuote(
        quoteId: request.id,
        device: request.device,
      );
      if (!mounted) return;
      showAppSnack(context, 'Repair started. Check your Jobs tab.');
    } catch (e) {
      debugPrint('Start repair error: $e');
      if (mounted) {
        showAppSnack(context, 'Could not start repair. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ShopQuoteRequest>>(
      stream: _requests,
      builder: (context, snapshot) {
        final list = snapshot.data ?? const <ShopQuoteRequest>[];
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _reportNew(list);
        });

        final results = list.where((r) => r.status == _filter).toList()
          ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text(
                'Quote requests',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // Filter chips
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final f = _filters[i];
                  return AppFilterChip(
                    label: '$f (${_count(list, f)})',
                    selected: _filter == f,
                    onTap: () => setState(() => _filter = f),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // List
            Expanded(
              child: () {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.teal),
                  );
                }
                if (snapshot.hasError) {
                  return const EmptyState(
                    icon: Icons.error_outline,
                    title: 'Could not load your quotes',
                    subtitle: 'Check your connection and try again.',
                  );
                }
                if (results.isEmpty) {
                  return EmptyState(
                    icon: Icons.description_outlined,
                    title: 'No ${_filter.toLowerCase()} requests',
                    subtitle: 'Requests from customers will show up here.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: results.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final r = results[i];
                    return _QuoteCard(
                      request: r,
                      onSendEstimate: () => _openEstimate(r),
                      onMessage: () => showComingSoon(context, 'Message'),
                      onStartRepair: () => _startRepair(r),
                    );
                  },
                );
              }(),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

class _QuoteCard extends StatelessWidget {
  final ShopQuoteRequest request;
  final VoidCallback onSendEstimate;
  final VoidCallback onMessage;
  final VoidCallback onStartRepair;

  const _QuoteCard({
    required this.request,
    required this.onSendEstimate,
    required this.onMessage,
    required this.onStartRepair,
  });

  @override
  Widget build(BuildContext context) {
    final r = request;
    final summary = [
      if (r.price != null) _peso(r.price!),
      if (r.eta != null) r.eta!,
    ].join(' · ');

    return AppCard(
      onTap: r.status == 'New' ? onSendEstimate : null,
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
                      r.device,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      r.customer,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _ago(r.receivedAt),
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            r.issue,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              height: 1.4,
            ),
          ),

          // Customer photos
          if (r.photoUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            PhotoStrip(urls: r.photoUrls, size: 64),
          ],

          // New: send estimate + message
          if (r.status == 'New') ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppPrimaryButton(
                    label: 'Send estimate',
                    onPressed: onSendEstimate,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: onMessage,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Icon(Icons.chat_bubble_outline, size: 18),
                  ),
                ),
              ],
            ),
          ],

          // Quoted: price + edit
          if (r.status == 'Quoted') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$summary · Waiting for customer',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                _LinkText(label: 'Edit estimate', onTap: onSendEstimate),
              ],
            ),
          ],

          // Accepted: price + start repair
          if (r.status == 'Accepted') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    summary,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                _LinkText(label: 'Start repair', onTap: onStartRepair),
              ],
            ),
          ],

          // Declined: label
          if (r.status == 'Declined') ...[
            const SizedBox(height: 12),
            const Text(
              'Customer declined',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],

          // In Progress: label
          if (r.status == 'In Progress') ...[
            const SizedBox(height: 12),
            const Text(
              'Repair in progress',
              style: TextStyle(color: Colors.teal, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom sheet for viewing a request and sending an estimate.
/// Pops with (price, repair time, warranty, note).
class _EstimateSheet extends StatefulWidget {
  final ShopQuoteRequest request;

  const _EstimateSheet({required this.request});

  @override
  State<_EstimateSheet> createState() => _EstimateSheetState();
}

class _EstimateSheetState extends State<_EstimateSheet> {
  late final TextEditingController _priceCon;
  late final TextEditingController _etaCon;
  late final TextEditingController _warrantyCon;
  late final TextEditingController _noteCon;

  String? _priceError;
  String? _etaError;

  @override
  void initState() {
    super.initState();
    final r = widget.request;
    _priceCon = TextEditingController(text: r.price?.toStringAsFixed(0) ?? '');
    _etaCon = TextEditingController(text: r.eta ?? '');
    _warrantyCon = TextEditingController(text: r.warranty ?? '');
    _noteCon = TextEditingController(text: r.note ?? '');
  }

  @override
  void dispose() {
    _priceCon.dispose();
    _etaCon.dispose();
    _warrantyCon.dispose();
    _noteCon.dispose();
    super.dispose();
  }

  InputDecoration _decoration(
    String hint, {
    String? prefixText,
    String? errorText,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.white12),
    );
    final errorBorder = border.copyWith(
      borderSide: const BorderSide(color: Colors.redAccent),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38, fontSize: 15),
      prefixText: prefixText,
      prefixStyle: const TextStyle(color: Colors.white, fontSize: 15),
      errorText: errorText,
      errorStyle: const TextStyle(color: Colors.redAccent),
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border,
      border: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: Colors.teal),
      ),
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder,
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white54, fontSize: 13),
      ),
    );
  }

  void _submit() {
    final price = double.tryParse(_priceCon.text.replaceAll(',', '').trim());
    final eta = _etaCon.text.trim();
    final validPrice = price != null && price > 0;

    setState(() {
      _priceError = validPrice ? null : 'Enter a valid price';
      _etaError = eta.isEmpty ? 'Enter the repair time' : null;
    });
    if (!validPrice || eta.isEmpty) return;

    final warranty = _warrantyCon.text.trim();

    Navigator.pop(context, (
      price,
      eta,
      warranty.isEmpty ? 'None' : warranty,
      _noteCon.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.device,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(r.customer, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 4),
          Text(
            r.issue,
            style: const TextStyle(color: Colors.white54, height: 1.4),
          ),
          const SizedBox(height: 14),

          _label(
            r.photoUrls.isEmpty
                ? 'No photos from the customer'
                : 'Photos from customer (tap to enlarge)',
          ),
          if (r.photoUrls.isNotEmpty) PhotoStrip(urls: r.photoUrls, size: 96),
          const SizedBox(height: 16),

          _label('Estimated price'),
          TextField(
            controller: _priceCon,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: _decoration(
              '0',
              prefixText: '₱ ',
              errorText: _priceError,
            ),
          ),
          const SizedBox(height: 14),

          _label('Repair time'),
          TextField(
            controller: _etaCon,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: _decoration('e.g. 1 to 2 days', errorText: _etaError),
          ),
          const SizedBox(height: 14),

          _label('Warranty'),
          TextField(
            controller: _warrantyCon,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: _decoration('e.g. 30 days'),
          ),
          const SizedBox(height: 14),

          _label('Note (optional)'),
          TextField(
            controller: _noteCon,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: _decoration('Anything the customer should know'),
          ),
          const SizedBox(height: 18),

          AppPrimaryButton(
            label: r.status == 'New' ? 'Send estimate' : 'Update estimate',
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _LinkText extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LinkText({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.teal,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/models/quote_request.dart';
import 'package:repairlink/views/customer/notifications/viewquote.dart';


import 'package:repairlink/data/dummy_data.dart';


const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _date(DateTime d) => '${_months[d.month - 1]} ${d.day}';

String _peso(double v) {
  final s = v.toStringAsFixed(0);
  final withCommas = s.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '₱$withCommas';
}

/// My quote requests: search, status chips, then requests grouped by status.
class MyQuoteRequests extends StatefulWidget {
  const MyQuoteRequests({super.key});

  @override
  State<MyQuoteRequests> createState() => _MyQuoteRequestsState();
}

class _MyQuoteRequestsState extends State<MyQuoteRequests> {
  final _searchCon = TextEditingController();
  String _filter = 'All';

  // TODO: replace with Firestore quote requests.
  final List<QuoteRequest> _requests = [...quoteRequestsCollection];

  static const _filters = ['All', 'Quoted', 'Waiting', 'Accepted', 'Declined'];

  // Section order and titles. Quotes needing an answer go first.
  static const _sections = [
    ('Quoted', 'Quotes received'),
    ('Waiting', 'Waiting for reply'),
    ('Accepted', 'Accepted'),
    ('Declined', 'Declined'),
  ];

  @override
  void dispose() {
    _searchCon.dispose();
    super.dispose();
  }

  List<QuoteRequest> get _results {
    final query = _searchCon.text.trim().toLowerCase();
    return _requests.where((r) {
      if (_filter != 'All' && r.status != _filter) return false;
      if (query.isEmpty) return true;
      return r.device.toLowerCase().contains(query) ||
          r.provider.toLowerCase().contains(query);
    }).toList();
  }

  void _open(QuoteRequest request) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => request.status == 'Quoted'
            ? ViewQuotePage(request: request)
            : QuoteDetailPage(request: request),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                    'My quote requests',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: AppSearchField(
                controller: _searchCon,
                hint: 'Search device or shop',
                onChanged: (_) => setState(() {}),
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
                  final count = f == 'All'
                      ? _requests.length
                      : _requests.where((r) => r.status == f).length;
                  return AppFilterChip(
                    label: '$f ($count)',
                    selected: _filter == f,
                    onTap: () => setState(() => _filter = f),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // Grouped list
            Expanded(
              child: results.isEmpty
                  ? const EmptyState(
                      icon: Icons.description_outlined,
                      title: 'No quote requests found',
                      subtitle: 'Try a different search or filter.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        for (final (status, title) in _sections)
                          ..._buildSection(
                            title,
                            results.where((r) => r.status == status).toList(),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSection(String title, List<QuoteRequest> items) {
    if (items.isEmpty) return const [];

    return [
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 10),
        child: Text(
          '$title (${items.length})',
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      for (final r in items) ...[
        _QuoteCard(request: r, onTap: () => _open(r)),
        const SizedBox(height: 12),
      ],
    ];
  }
}

// ---------------------------------------------------------------------------
// Quote detail ("View quote")
// ---------------------------------------------------------------------------

class QuoteDetailPage extends StatelessWidget {
  final QuoteRequest request;

  const QuoteDetailPage({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final hasQuote = r.price != null;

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
                  const Expanded(
                    child: Text(
                      'Quote',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _StatusBadge(status: r.status),
                  const SizedBox(width: 8),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  // Provider + device
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.device,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          r.provider,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Sent ${_date(r.sentAt)}',
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  const SectionLabel('YOUR REQUEST'),
                  AppCard(
                    child: Text(
                      r.issue,
                      style: const TextStyle(
                        color: Colors.white70,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  const SectionLabel('THE QUOTE'),
                  if (hasQuote)
                    AppCard(
                      borderColor: Colors.teal,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Estimated price',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _peso(r.price!),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Divider(height: 1, color: Colors.white12),
                          const SizedBox(height: 14),
                          _DetailRow(label: 'Repair time', value: r.eta ?? '-'),
                          const SizedBox(height: 10),
                          _DetailRow(
                            label: 'Warranty',
                            value: r.warranty ?? '-',
                          ),
                          if (r.note != null) ...[
                            const SizedBox(height: 14),
                            Text(
                              r.note!,
                              style: const TextStyle(
                                color: Colors.white70,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    AppCard(
                      child: Text(
                        r.status == 'Waiting'
                            ? '${r.provider} has not replied yet. '
                                "You'll get a notification when the quote is ready."
                            : (r.note ?? 'No quote was provided.'),
                        style: const TextStyle(
                          color: Colors.white70,
                          height: 1.4,
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),

                  // Actions depend on the status
                  if (r.status == 'Quoted') ...[
                    AppPrimaryButton(
                      label: 'Accept quote',
                      onPressed: () {
                        // TODO: update the quote status in Firestore.
                        showAppSnack(context, 'Quote accepted.');
                        Navigator.pop(context);
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () {
                          // TODO: update the quote status in Firestore.
                          showAppSnack(context, 'Quote declined.');
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Decline'),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (r.status != 'Declined')
                    Center(
                      child: _LinkText(
                        label: 'Message ${r.provider}',
                        onTap: () => showComingSoon(context, 'Message'),
                      ),
                    ),
                ],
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

class _QuoteCard extends StatelessWidget {
  final QuoteRequest request;
  final VoidCallback onTap;

  const _QuoteCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final isQuoted = r.status == 'Quoted';

    return AppCard(
      onTap: onTap,
      borderColor: isQuoted ? Colors.teal : Colors.white12,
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
                      r.provider,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusBadge(status: r.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            r.issue,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, height: 1.4),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                r.price != null
                    ? '${_peso(r.price!)} · ${_date(r.sentAt)}'
                    : 'Sent ${_date(r.sentAt)}',
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
              if (isQuoted) _LinkText(label: 'View quote', onTap: onTap),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 14),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (Color? fill, Color border, Color text, IconData? icon) =
        switch (status) {
      'Quoted' => (AppColors.tealDark, AppColors.tealDark, Colors.white, null),
      'Accepted' => (
          Colors.teal.withValues(alpha: 0.15),
          Colors.teal.withValues(alpha: 0.4),
          Colors.tealAccent,
          Icons.check,
        ),
      'Declined' => (null, Colors.white38, Colors.white54, null),
      _ => (null, Colors.teal, Colors.tealAccent, null), // Waiting
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: text),
            const SizedBox(width: 4),
          ],
          Text(status, style: TextStyle(color: text, fontSize: 13)),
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
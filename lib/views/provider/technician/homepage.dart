import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/stat_box.dart';
import 'package:repairlink/components/techbotnav.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/formatters.dart';
import 'package:repairlink/views/provider/technician/job.dart';
import 'package:repairlink/views/provider/technician/quotes.dart';
import 'package:repairlink/views/provider/technician/profile.dart';

import 'package:repairlink/data/dummy_data.dart';

import 'package:repairlink/models/shop_job.dart';
import 'package:repairlink/models/shop_quote_request.dart';

/// Technician homepage: bottom nav + the four tabs.
///
/// Only Home is built so far. Jobs, Quotes and Profile show a placeholder.
class TechHome extends StatefulWidget {
  const TechHome({super.key});

  @override
  State<TechHome> createState() => _TechHomeState();
}

class _TechHomeState extends State<TechHome> {
  int _index = 0;

  // Updated by the quotes tab (number of new requests).
  int _newQuotes =
    techQuoteRequestsCollection.where((q) => q.status == 'New').length;

  void _goTo(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [

            _Dashboard(
              onOpenJobs: () => _goTo(1),
              onOpenQuotes: () => _goTo(2),
            ),

            const TechJobs(),

            TechQuotes(
              onNewChanged: (n) {
                if (n != _newQuotes) setState(() => _newQuotes = n);
              },
            ),

            const TechProfile(),
          ],
        ),
      ),
      bottomNavigationBar: TechBotNav(
        currentIndex: _index,
        quoteCount: _newQuotes,
        onTap: _goTo,
      ),
    );
  }
}

String _peso(double v) {
  final s = v.toStringAsFixed(0);
  final withCommas = s.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '₱$withCommas';
}

// ---------------------------------------------------------------------------
// Dashboard
// ---------------------------------------------------------------------------

class _Dashboard extends StatelessWidget {
  final VoidCallback onOpenJobs;
  final VoidCallback onOpenQuotes;

  /// How many quote requests and repairs the dashboard previews.
  static const _previewCount = 1;

  const _Dashboard({required this.onOpenJobs, required this.onOpenQuotes});

  String _firstName() {
    final name = FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    if (name.isEmpty) return 'there';
    return name.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final newQuotes = techQuoteRequestsCollection
        .where((q) => q.status == 'New')
        .take(_previewCount)
        .toList();
    final activeRepairs = techJobsCollection
        .where((j) => j.status == 'Repairing')
        .take(_previewCount)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      children: [
        Text(
          'Hi, ${_firstName()}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 36,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          "Here's your work overview",
          style: TextStyle(color: Colors.white60, fontSize: 18),
        ),
        const SizedBox(height: 24),

        // Status tiles
        Row(
          children: [
            for (var i = 0; i < techStatusCounts.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: StatBox(
                  label: techStatusCounts[i].$1,
                  count: techStatusCounts[i].$2,
                  accentTop: true,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),

        // Earnings
        const _EarningsCard(
          amount: techEarningsThisMonth,
          changePercent: techEarningsChangePercent,
        ),
        const SizedBox(height: 24),

        // New quote requests
        _SectionHeader(title: 'New quote requests', onSeeAll: onOpenQuotes),
        const SizedBox(height: 12),
        if (newQuotes.isEmpty)
          const _EmptyNote('No new quote requests')
        else
          for (final q in newQuotes) ...[
            _QuoteCard(quote: q, onTap: onOpenQuotes),
            const SizedBox(height: 12),
          ],
        const SizedBox(height: 12),

        // Active repairs
        _SectionHeader(title: 'Active repairs', onSeeAll: onOpenJobs),
        const SizedBox(height: 12),
        if (activeRepairs.isEmpty)
          const _EmptyNote('No active repairs')
        else
          for (final r in activeRepairs) ...[
            _RepairCard(repair: r, onTap: onOpenJobs),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onSeeAll;

  const _SectionHeader({required this.title, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        GestureDetector(
          onTap: onSeeAll,
          child: const Text('See all', style: TextStyle(color: Colors.white70)),
        ),
      ],
    );
  }
}

class _EmptyNote extends StatelessWidget {
  final String text;

  const _EmptyNote(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, style: const TextStyle(color: Colors.white38)),
    );
  }
}

/// Teal-outlined card: earnings this month with a +/- percent pill.
class _EarningsCard extends StatelessWidget {
  final double amount;
  final int changePercent;

  const _EarningsCard({required this.amount, required this.changePercent});

  @override
  Widget build(BuildContext context) {
    final up = changePercent >= 0;

    return AppCard(
      borderColor: Colors.teal,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Earnings this month',
                  style: TextStyle(color: Colors.white54, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  _peso(amount),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.teal.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.teal.withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  up ? Icons.trending_up : Icons.trending_down,
                  size: 16,
                  color: Colors.tealAccent,
                ),
                const SizedBox(width: 4),
                Text(
                  '${up ? '+' : ''}$changePercent%',
                  style: const TextStyle(
                    color: Colors.tealAccent,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A new quote request: device, customer, time, issue and "Send estimate".
class _QuoteCard extends StatelessWidget {
  final ShopQuoteRequest quote;
  final VoidCallback onTap;

  const _QuoteCard({required this.quote, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      borderColor: Colors.teal,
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
                      quote.device,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      quote.customer,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                timeAgo(quote.receivedAt),
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            quote.issue,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, height: 1.4),
          ),
          const SizedBox(height: 12),
          const Text(
            'Send estimate',
            style: TextStyle(
              color: Colors.teal,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// An active repair: device, customer, Repairing pill and a progress bar.
class _RepairCard extends StatelessWidget {
  final ShopJob repair;
  final VoidCallback onTap;

  const _RepairCard({required this.repair, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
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
                      repair.device,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      repair.customer,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.tealDark,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Repairing',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: repair.progress,
              minHeight: 6,
              backgroundColor: Colors.white12,
              color: Colors.teal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${(repair.progress * 100).round()}% done',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Stand-in for tabs that are not built yet (Jobs, Quotes, Profile).
class _PlaceholderTab extends StatelessWidget {
  final String title;
  final IconData icon;

  const _PlaceholderTab({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Expanded(
          child: EmptyState(
            icon: icon,
            title: '$title is coming soon',
            subtitle: 'This tab is not built yet.',
          ),
        ),
      ],
    );
  }
}
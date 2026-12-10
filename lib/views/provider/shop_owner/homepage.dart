import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/components/common/stat_box.dart';
import 'package:repairlink/components/shopbotnav.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/views/provider/shop_owner/job.dart';
import 'package:repairlink/views/provider/shop_owner/profile.dart';
import 'package:repairlink/views/provider/shop_owner/quotes.dart';

import 'package:repairlink/data/dummy_data.dart';

import 'package:repairlink/models/shop_job.dart';
import 'package:repairlink/models/shop_quote_request.dart';
import 'package:repairlink/models/staff_member.dart';
import 'package:repairlink/utils/formatters.dart';

import 'package:repairlink/service/app_service.dart';

/// Shop owner homepage: bottom nav + the four tabs.
class ShopHome extends StatefulWidget {
  const ShopHome({super.key});

  @override
  State<ShopHome> createState() => _ShopHomeState();
}

class _ShopHomeState extends State<ShopHome> {
  int _index = 0;

  // Updated by the quotes tab (number of new requests).
  int _newQuotes = 0;

  final _quotes = AppService().providerQuoteRequestsStream();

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
              quotes: _quotes,
              onOpenJobs: () => _goTo(1),
              onOpenQuotes: () => _goTo(2),
            ),
            const ShopJobs(),
            ShopQuotes(
              onNewChanged: (n) {
                if (n != _newQuotes) setState(() => _newQuotes = n);
              },
            ),
            ShopProfile(onBack: () => _goTo(0)),
          ],
        ),
      ),
      bottomNavigationBar: ShopBotNav(
        currentIndex: _index,
        quoteCount: _newQuotes,
        onTap: _goTo,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sample data (TODO: replace with Firestore)
// ---------------------------------------------------------------------------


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
  final Stream<List<ShopQuoteRequest>> quotes;

  const _Dashboard({
    required this.quotes,
    required this.onOpenJobs,
    required this.onOpenQuotes,
  });

  String _firstName() {
    final name = FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    if (name.isEmpty) return 'there';
    return name.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final activeRepairs =
      jobsCollection.where((j) => j.status == 'Repairing').take(2).toList();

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
          "Here's your shop overview",
          style: TextStyle(color: Colors.white60, fontSize: 18),
        ),
        const SizedBox(height: 24),

        // Earnings
        const _EarningsCard(amount: 48500, changePercent: 12),
        const SizedBox(height: 24),

        // New quote requests
        _SectionHeader(title: 'New quote requests', onSeeAll: onOpenQuotes),
        const SizedBox(height: 12),
        StreamBuilder<List<ShopQuoteRequest>>(
          stream: quotes,
          builder: (context, snapshot) {
            final newQuotes = (snapshot.data ?? const <ShopQuoteRequest>[])
                .where((q) => q.status == 'New')
                .take(2)
                .toList();

            if (newQuotes.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('No new quote requests',
                    style: TextStyle(color: Colors.white38)),
              );
            }
            return Column(
              children: [
                for (final q in newQuotes) ...[
                  _QuoteCard(quote: q, onTap: onOpenQuotes),
                  const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 12),

        // Active repairs
        _SectionHeader(title: 'Active repairs', onSeeAll: onOpenJobs),
        const SizedBox(height: 12),
        for (final r in activeRepairs) ...[
          _RepairCard(repair: r, onTap: onOpenJobs),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 12),

        // Technicians
        const SectionLabel('MY TECHNICIANS'),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: staffCollection.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, i) => _TechItem(
              tech: staffCollection[i],
              onTap: () => showComingSoon(context, staffCollection[i].name),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Chart
        _MonthlyChart(data: shopRepairsPerMonth),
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
                      '${repair.customer} · Tech: ${repair.tech}',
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

class _TechItem extends StatelessWidget {
  final StaffMember tech;
  final VoidCallback onTap;

  const _TechItem({required this.tech, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surface,
                    border: Border.all(color: Colors.teal, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.person_outline,
                    color: Colors.teal,
                    size: 28,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tech.busy ? Colors.amber : Colors.tealAccent,
                      border: Border.all(color: AppColors.bg, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              tech.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            Text(
              tech.busy ? 'Busy' : 'Free',
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyChart extends StatelessWidget {
  final List<(String, int)> data;

  const _MonthlyChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxValue = data.map((e) => e.$2).reduce((a, b) => a > b ? a : b);
    const maxBarHeight = 90.0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Repairs per month',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: maxBarHeight + 24,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < data.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: maxBarHeight * data[i].$2 / maxValue,
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(
                              alpha: i == data.length - 1 ? 0.85 : 0.5,
                            ),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          data[i].$1,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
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
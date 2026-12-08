import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_wordmark.dart';
import 'package:repairlink/theme/app_colors.dart';

/// Splits "Maria Santos Cruz" into first / middle / last.
({String first, String middle, String last}) splitName(String? fullName) {
  final parts = (fullName ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();

  if (parts.isEmpty) return (first: '', middle: '', last: '');
  if (parts.length == 1) return (first: parts.first, middle: '', last: '');

  return (
    first: parts.first,
    middle: parts.length > 2 ? parts.sublist(1, parts.length - 1).join(' ') : '',
    last: parts.last,
  );
}

/// Page frame used by every registration step: dark background,
/// RepairLink wordmark, 4-segment progress bar, then the step content.
/// [step] is 0 to 3.
class RegScaffold extends StatelessWidget {
  final int step;
  final Widget child;

  const RegScaffold({super.key, required this.step, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppWordmark(fontSize: 40),
                const SizedBox(height: 16),
                Row(
                  children: List.generate(4, (index) {
                    return Expanded(
                      child: Container(
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: index <= step ? Colors.teal : Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 28),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RegHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const RegHeading({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 28),
      ],
    );
  }
}
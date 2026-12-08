import 'package:flutter/material.dart';

/// Number + label tile. Replaces _StatTile (dashboard) and _StatBox (profile).
/// Set [accentTop] for the dashboard look with the thicker teal top edge.
class StatBox extends StatelessWidget {
  final String label;
  final num count;
  final bool accentTop;

  const StatBox({
    super.key,
    required this.label,
    required this.count,
    this.accentTop = false,
  });

  @override
  Widget build(BuildContext context) {
    final soft = BorderSide(color: Colors.teal.withValues(alpha: 0.3));

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.teal.withValues(alpha: accentTop ? 0.10 : 0.08),
        borderRadius: BorderRadius.circular(10),
        border: accentTop
            ? Border(
                top: const BorderSide(color: Colors.teal, width: 2),
                left: soft,
                right: soft,
                bottom: soft,
              )
            : Border.fromBorderSide(soft),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
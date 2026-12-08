import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/models/repair_record.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/formatters.dart';
import 'package:repairlink/utils/snackbars.dart';

/// "View note" page, opened from a repair notification.
/// Shows the technician's note about a delay or problem with the repair.
class ViewNotePage extends StatelessWidget {
  final RepairRecord repair;

  const ViewNotePage({super.key, required this.repair});

  @override
  Widget build(BuildContext context) {
    final r = repair;
    final note = (r.note ?? '').trim();
    final updated = r.updatedAt;
    final ago = updated == null ? null : timeAgo(updated);

    // label, value, value color
    final facts = <(String, String, Color)>[
      if ((r.technician ?? '').isNotEmpty)
        ('Technician', r.technician!, Colors.white),
      if (ago != null)
        ('Updated', ago == 'now' ? 'Just now' : '$ago ago', Colors.white),
      (
        'Repair status',
        r.status,
        r.status == 'Issue' ? Colors.amber : Colors.white,
      ),
    ];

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
                    'Technician note',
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
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  const SizedBox(height: 8),

                  // Alert
                  const _AlertIcon(),
                  const SizedBox(height: 14),
                  const Text(
                    'Your repair has a delay',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${r.device} · ${r.provider}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 24),

                  // The note
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionLabel('NOTE FROM THE TECHNICIAN'),
                        Text(
                          note.isEmpty
                              ? 'The technician did not leave a note.'
                              : '\u201C$note\u201D',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Facts
                  AppCard(
                    child: Column(
                      children: [
                        for (var i = 0; i < facts.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _FactRow(
                            label: facts[i].$1,
                            value: facts[i].$2,
                            valueColor: facts[i].$3,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                children: [ 
                  AppOutlinedButton(
                    label: 'Got it',
                    onPressed: () => Navigator.pop(context),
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

/// Amber warning icon in a circle.
class _AlertIcon extends StatelessWidget {
  const _AlertIcon();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.amber.withValues(alpha: 0.12),
          border: Border.all(color: Colors.amber, width: 1.5),
        ),
        child: const Icon(
          Icons.warning_amber_rounded,
          color: Colors.amber,
          size: 34,
        ),
      ),
    );
  }
}

/// Label on the left, value on the right.
class _FactRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _FactRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
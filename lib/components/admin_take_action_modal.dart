import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/models/admin_report.dart';
import 'package:repairlink/theme/app_colors.dart';

/// Result returned when the admin confirms an action on a report.
class ReportActionResult {
  final bool sendWarning;
  final bool applyPenalty;
  final String? suspensionLength;
  final String message;

  const ReportActionResult({
    required this.sendWarning,
    required this.applyPenalty,
    this.suspensionLength,
    required this.message,
  });

  /// Human-readable summary used as the resolved badge label.
  String get summaryLabel {
    if (sendWarning && applyPenalty) {
      return 'Warned & suspended ($suspensionLength)';
    }
    if (applyPenalty) {
      return 'Suspended ($suspensionLength)';
    }
    return 'Warning sent';
  }
}

/// Opens the "Take action" bottom sheet modal for a given [report].
Future<ReportActionResult?> showTakeActionModal(
  BuildContext context, {
  required AdminReport report,
}) {
  return showModalBottomSheet<ReportActionResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    builder: (context) => TakeActionModal(report: report),
  );
}

class TakeActionModal extends StatefulWidget {
  final AdminReport report;

  const TakeActionModal({super.key, required this.report});

  @override
  State<TakeActionModal> createState() => _TakeActionModalState();
}

class _TakeActionModalState extends State<TakeActionModal> {
  bool _sendWarning = true;
  bool _applyPenalty = true;
  String _selectedSuspension = adminSuspensionLengths.first;
  late final TextEditingController _messageController;

  static const int _maxLength = 500;

  @override
  void initState() {
    super.initState();
    final initialMessage = widget.report.type == 'Technician report'
        ? adminDefaultTechnicianWarningMessage
        : adminDefaultShopWarningMessage;
    _messageController = TextEditingController(text: initialMessage);
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  bool get _canConfirm =>
      (_sendWarning || _applyPenalty) &&
      _messageController.text.trim().isNotEmpty;

  void _submit() {
    if (!_canConfirm) return;
    Navigator.pop(
      context,
      ReportActionResult(
        sendWarning: _sendWarning,
        applyPenalty: _applyPenalty,
        suspensionLength: _applyPenalty ? _selectedSuspension : null,
        message: _messageController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: Colors.white12)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Header Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Take action',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.report.title} · ${widget.report.type}',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white70),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Action Checkboxes Section
                const SectionLabel('WHAT WOULD YOU LIKE TO DO?'),
                _ActionOptionCard(
                  icon: Icons.warning_amber_rounded,
                  iconColor: Colors.amber,
                  title: 'Send a warning',
                  subtitle: 'Notify the user and log it',
                  selected: _sendWarning,
                  onTap: () => setState(() => _sendWarning = !_sendWarning),
                ),
                const SizedBox(height: 10),
                _ActionOptionCard(
                  icon: Icons.block_rounded,
                  iconColor: Colors.redAccent,
                  title: 'Apply a penalty',
                  subtitle: 'Limit or suspend the account',
                  selected: _applyPenalty,
                  onTap: () => setState(() => _applyPenalty = !_applyPenalty),
                ),

                // Suspension Length Chips (shown when Apply a penalty is checked)
                if (_applyPenalty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'Suspension length',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: adminSuspensionLengths.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final length = adminSuspensionLengths[index];
                        return AppFilterChip(
                          label: length,
                          selected: _selectedSuspension == length,
                          onTap: () =>
                              setState(() => _selectedSuspension = length),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 18),

                // Message to the user
                const Text(
                  'Message to the user',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _messageController,
                  maxLines: 4,
                  maxLength: _maxLength,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                  cursorColor: Colors.teal,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.teal.withValues(alpha: 0.14),
                    counterText: '',
                    contentPadding: const EdgeInsets.all(14),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.teal.withValues(alpha: 0.55),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Colors.teal,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Helper & Character Counter Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'They will see this in their notifications',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11.5,
                      ),
                    ),
                    Text(
                      '${_messageController.text.length} / $_maxLength',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Bottom Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          onPressed: _canConfirm ? _submit : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                Colors.teal.withValues(alpha: 0.35),
                            disabledForegroundColor: Colors.white54,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Confirm action',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionOptionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ActionOptionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      color: selected ? Colors.teal.withValues(alpha: 0.14) : AppColors.bg,
      borderColor: selected ? Colors.teal : Colors.white12,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: iconColor.withValues(alpha: 0.12),
              border: Border.all(
                color: iconColor.withValues(alpha: 0.45),
              ),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: selected ? Colors.teal : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: selected ? Colors.teal : Colors.white38,
                width: 1.5,
              ),
            ),
            child: selected
                ? const Icon(Icons.check, color: Colors.white, size: 15)
                : null,
          ),
        ],
      ),
    );
  }
}
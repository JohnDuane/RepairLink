import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/models/admin_report.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/components/admin_take_action_modal.dart';

class AdminReports extends StatefulWidget {
  const AdminReports({super.key});

  @override
  State<AdminReports> createState() => _AdminReportsState();
}

class _AdminReportsState extends State<AdminReports> {
  late List<AdminReport> _reports;
  String _selectedTab = 'Open'; // 'Open' or 'Resolved'

  @override
  void initState() {
    super.initState();
    _reports = List<AdminReport>.from(adminReportsCollection);
  }

  int get _openCount => _reports.where((r) => r.status == 'Open').length;
  int get _resolvedCount => _reports.where((r) => r.status == 'Resolved').length;

  List<AdminReport> get _visibleReports =>
      _reports.where((r) => r.status == _selectedTab).toList();

  void _resolveReport(AdminReport report, String resolutionLabel) {
    setState(() {
      final index = _reports.indexWhere((r) => r.id == report.id);
      if (index != -1) {
        _reports[index] = report.copyWith(
          status: 'Resolved',
          resolution: resolutionLabel,
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.card,
        content: Text(
          '${report.title}: $resolutionLabel',
          style: const TextStyle(color: Colors.white),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleReports;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              const Text(
                'Reports',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Complaints from customers',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),

              // Filter Chips: "Open 3" and "Resolved 12" (preset)
              SizedBox(
                height: 36,
                child: Row(
                  children: [
                    AppFilterChip(
                      label: 'Open $_openCount',
                      selected: _selectedTab == 'Open',
                      onTap: () => setState(() => _selectedTab = 'Open'),
                    ),
                    const SizedBox(width: 10),
                    AppFilterChip(
                      label: 'Resolved $_resolvedCount',
                      selected: _selectedTab == 'Resolved',
                      onTap: () => setState(() => _selectedTab = 'Resolved'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Report Cards List
              Expanded(
                child: visible.isEmpty
                    ? EmptyState(
                        icon: Icons.flag_outlined,
                        title: _selectedTab == 'Open'
                            ? 'No open reports'
                            : 'No resolved reports yet',
                        subtitle: _selectedTab == 'Open'
                            ? 'All customer complaints have been reviewed.'
                            : 'Handled reports will appear here.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: visible.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final report = visible[index];
                          return _AdminReportCard(
                            report: report,
                            onSecondaryAction: () => _resolveReport(
                              report,
                              report.isReviewFlag ? 'Review kept' : 'Dismissed',
                            ),
                            onPrimaryAction: () async {
                              if (report.isReviewFlag) {
                                _resolveReport(report, 'Review removed');
                                return;
                              }

                              final result = await showTakeActionModal(
                                context,
                                report: report,
                              );
                              if (result == null || !mounted) return;

                              _resolveReport(report, result.summaryLabel);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminReportCard extends StatelessWidget {
  final AdminReport report;
  final VoidCallback onSecondaryAction;
  final VoidCallback onPrimaryAction;

  const _AdminReportCard({
    required this.report,
    required this.onSecondaryAction,
    required this.onPrimaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final isOpen = report.status == 'Open';

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Amber Report Type Badge + Reporter & Time
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.55),
                  ),
                ),
                child: Text(
                  report.type,
                  style: const TextStyle(
                    color: Colors.amber,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${report.reporter} · ${report.timeAgoLabel}',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Target Title
          Text(
            report.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),

          // Complaint Description
          Text(
            report.description,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),

          // Bottom Action Buttons (when Open) or Resolution Pill (when Resolved)
          if (isOpen)
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: OutlinedButton(
                      onPressed: onSecondaryAction,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        report.secondaryActionLabel,
                        style: const TextStyle(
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
                    height: 42,
                    child: ElevatedButton(
                      onPressed: onPrimaryAction,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        report.primaryActionLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.teal.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: Colors.tealAccent,
                    size: 15,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    report.resolution ?? 'Resolved',
                    style: const TextStyle(
                      color: Colors.tealAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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
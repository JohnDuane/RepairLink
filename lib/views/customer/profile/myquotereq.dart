import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/models/quote_request.dart';
import 'package:repairlink/service/app_service.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/views/customer/notifications/viewquote.dart';

class MyQuoteRequests extends StatefulWidget {
  const MyQuoteRequests({super.key});

  @override
  State<MyQuoteRequests> createState() => _MyQuoteRequestsState();
}

class _MyQuoteRequestsState extends State<MyQuoteRequests> {
  final _searchCon = TextEditingController();
  String _filter = 'All';
  final AppService _service = AppService();

  static const _filters = ['All', 'Quoted', 'Waiting', 'Accepted', 'Declined'];

  @override
  void dispose() {
    _searchCon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  const Text('My quote requests', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: AppSearchField(
                controller: _searchCon,
                hint: 'Search device or shop',
                onChanged: (_) => setState(() {}),
              ),
            ),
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
                    label: f,
                    selected: _filter == f,
                    onTap: () => setState(() => _filter = f),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<QuoteRequest>>(
                stream: _service.customerQuoteRequestsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: Colors.teal));
                  }
                  final allRequests = snapshot.data ?? [];
                  
                  final query = _searchCon.text.trim().toLowerCase();
                  final results = allRequests.where((r) {
                    if (_filter != 'All' && r.status != _filter) return false;
                    if (query.isEmpty) return true;
                    return r.device.toLowerCase().contains(query) || r.provider.toLowerCase().contains(query);
                  }).toList();

                  if (results.isEmpty) {
                    return const EmptyState(
                      icon: Icons.description_outlined,
                      title: 'No quote requests found',
                      subtitle: 'Try a different search or filter.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final r = results[i];
                      return ListTile(
                        tileColor: AppColors.card,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        title: Text(r.device, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Text(r.provider, style: const TextStyle(color: Colors.white70)),
                        trailing: Text(r.status, style: const TextStyle(color: Colors.teal)),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ViewQuotePage(request: r)),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/custseacards.dart';
import 'package:repairlink/data/dummy_data.dart' show categoriesCollection;
import 'package:repairlink/models/provider_listing.dart';
import 'package:repairlink/service/app_service.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/views/customer/provider_detail/mainpage.dart';

/// Saved shops and technicians, read live from Firestore
/// (users/{uid}.savedProviders).
class SavedShopsTechnicians extends StatefulWidget {
  const SavedShopsTechnicians({super.key});

  @override
  State<SavedShopsTechnicians> createState() => _SavedShopsTechniciansState();
}

class _SavedShopsTechniciansState extends State<SavedShopsTechnicians> {
  final _searchCon = TextEditingController();
  final AppService _service = AppService();
  late final Stream<List<ProviderListing>> _saved =
      _service.savedProvidersStream();

  String _filter = 'All';
  String? _category;

  @override
  void dispose() {
    _searchCon.dispose();
    super.dispose();
  }

  List<ProviderListing> _filtered(List<ProviderListing> all) {
    final query = _searchCon.text.trim().toLowerCase();

    return all.where((provider) {
      if (_filter == 'Shops' && provider.type != 'Shop') return false;
      if (_filter == 'Technicians' && provider.type != 'Technician') {
        return false;
      }
      if (_category != null && !provider.categories.contains(_category)) {
        return false;
      }
      if (query.isEmpty) return true;

      return provider.name.toLowerCase().contains(query) ||
          provider.specialty.toLowerCase().contains(query);
    }).toList();
  }

  String _meta(ProviderListing p) {
    final parts = <String>[
      p.type,
      if (p.rating > 0) p.rating.toStringAsFixed(1),
      if (p.distanceKm > 0)
        p.distanceKm == p.distanceKm.roundToDouble()
            ? '${p.distanceKm.toInt()} km'
            : '${p.distanceKm} km',
    ];
    return parts.join(' · ');
  }

  void _openProvider(ProviderListing provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProviderDetailPage(provider: provider),
      ),
    );
  }

  Future<void> _pickCategory() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: Text(
                    'Categories',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ListTile(
                  title: const Text('All categories',
                      style: TextStyle(color: Colors.white)),
                  trailing: _category == null
                      ? const Icon(Icons.check, color: Colors.teal)
                      : null,
                  onTap: () => Navigator.pop(context, ''),
                ),
                for (final category in categoriesCollection)
                  ListTile(
                    title: Text(category,
                        style: const TextStyle(color: Colors.white)),
                    trailing: _category == category
                        ? const Icon(Icons.check, color: Colors.teal)
                        : null,
                    onTap: () => Navigator.pop(context, category),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (picked == null) return;
    setState(() => _category = picked.isEmpty ? null : picked);
  }

  @override
  Widget build(BuildContext context) {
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
                  const Expanded(
                    child: Text(
                      'Saved',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.tune, color: Colors.white),
                    onPressed: () => showComingSoon(context, 'Filters'),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: AppSearchField(
                controller: _searchCon,
                hint: 'Search saved shops or technicians',
                onChanged: (_) => setState(() {}),
              ),
            ),

            // Filter chips
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final filter in const ['All', 'Shops', 'Technicians']) ...[
                    AppFilterChip(
                      label: filter,
                      selected: _filter == filter,
                      onTap: () => setState(() => _filter = filter),
                    ),
                    const SizedBox(width: 8),
                  ],
                  AppFilterChip(
                    label: _category ?? 'Categories',
                    selected: _category != null,
                    trailingIcon: Icons.expand_more,
                    onTap: _pickCategory,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Saved results
            Expanded(
              child: StreamBuilder<List<ProviderListing>>(
                stream: _saved,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.teal),
                    );
                  }
                  if (snapshot.hasError) {
                    return EmptyState(
                      icon: Icons.error_outline,
                      title: 'Could not load saved providers',
                      subtitle: '${snapshot.error}',
                    );
                  }

                  final results = _filtered(snapshot.data ?? const []);
                  if (results.isEmpty) {
                    return const EmptyState(
                      icon: Icons.bookmark_border,
                      title: 'No saved shops or technicians',
                      subtitle: 'Tap Favorite on a profile to find it here.',
                    );
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    itemCount: results.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.62,
                    ),
                    itemBuilder: (context, index) {
                      final provider = results[index];
                      return CustSearchCard(
                        name: provider.name,
                        specialty: provider.specialty,
                        meta: _meta(provider),
                        imageUrl: provider.imageUrl,
                        onTap: () => _openProvider(provider),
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
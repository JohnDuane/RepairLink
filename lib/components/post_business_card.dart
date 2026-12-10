import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/service/business_service.dart';
import 'package:repairlink/views/provider/post_business_page.dart';

/// "Post your shop" card for the technician and shop owner dashboards.
/// Takes no space once the business is posted.
class PostBusinessCard extends StatefulWidget {
  const PostBusinessCard({super.key});

  @override
  State<PostBusinessCard> createState() => _PostBusinessCardState();
}

class _PostBusinessCardState extends State<PostBusinessCard> {
  // Created once so rebuilds don't re-subscribe to Firestore.
  late final Stream<bool> _needsPosting =
      BusinessService().needsPostingStream();

  void _openForm() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PostBusinessPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _needsPosting,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: AppCard(
            padding: const EdgeInsets.all(14),
            color: Colors.teal.withValues(alpha: 0.10),
            borderColor: Colors.teal,
            onTap: _openForm,
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.teal.withValues(alpha: 0.15),
                    border: Border.all(
                      color: Colors.teal.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    color: Colors.teal,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Post your shop',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Show up in customer search. Not posted yet.',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _openForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Post shop'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
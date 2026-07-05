import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/listing_providers.dart';
import '../../models/car_listing_model.dart';
import '../listings/car_details_screen.dart';

class BuyingHistoryScreen extends ConsumerWidget {
  const BuyingHistoryScreen({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inquiriesAsync = ref.watch(userInquiriesProvider(userId));
    final purchasesAsync = ref.watch(userPurchasesProvider(userId));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AppBar(
          title: const Text('Inquiries & History', style: TextStyle(fontWeight: FontWeight.w700)),
          backgroundColor: Theme.of(context).cardColor,
          foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          bottom: TabBar(
            indicatorColor: const Color(0xFF6C63FF),
            labelColor: const Color(0xFF6C63FF),
            unselectedLabelColor: Theme.of(context).hintColor,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabs: const [
              Tab(text: 'INQUIRIES'),
              Tab(text: 'HISTORY'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Inquiries Tab
            inquiriesAsync.when(
              data: (questions) {
                if (questions.isEmpty) {
                  return _EmptyState(
                    icon: Icons.help_outline_rounded,
                    title: 'No records to display',
                    subtitle: 'Questions asked on listings appear here.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: questions.length,
                  itemBuilder: (context, index) => _InquiryCard(question: questions[index]),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => _ErrorState(onRetry: () => ref.invalidate(userInquiriesProvider(userId))),
            ),

            // History Tab (Bookings)
            purchasesAsync.when(
              data: (listings) {
                if (listings.isEmpty) {
                  return _EmptyState(
                    icon: Icons.shopping_bag_outlined,
                    title: 'No records to display',
                    subtitle: 'Cars you have purchased will appear here.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: listings.length,
                  itemBuilder: (context, index) => _BookingCard(listing: listings[index]),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => _ErrorState(onRetry: () => ref.invalidate(userPurchasesProvider(userId))),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08)),
            child: Icon(icon, size: 38, color: Theme.of(context).colorScheme.primary),
          ),
          const SizedBox(height: 20),
          Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.w600, fontSize: 17)),
          const SizedBox(height: 6),
          Text(subtitle, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, color: Color(0xFFFF4D6D), size: 48),
            const SizedBox(height: 12),
            const Text('Failed to load data', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF), foregroundColor: Colors.white),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final CarListingModel listing;
  const _BookingCard({required this.listing});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: listing))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Theme.of(context).dividerColor),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: listing.images.isNotEmpty
                      ? Image.network(listing.images.first, width: 60, height: 60, fit: BoxFit.cover)
                      : Container(width: 60, height: 60, color: Theme.of(context).colorScheme.surface, child: const Icon(Icons.directions_car_rounded)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${listing.make} ${listing.model}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text('Purchased on ${listing.soldAt?.day}/${listing.soldAt?.month}/${listing.soldAt?.year}', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('₹${listing.soldPrice?.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF00C97A), fontSize: 16)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFF00C97A).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                      child: const Text('PAID', style: TextStyle(color: Color(0xFF00C97A), fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.verified_user_rounded, size: 14, color: Color(0xFF6C63FF)),
                const SizedBox(width: 6),
                Text('Transaction secured by NovaPay', style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor, fontWeight: FontWeight.w500)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InquiryCard extends ConsumerWidget {
  final dynamic question;
  const _InquiryCard({required this.question});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingAsync = ref.watch(listingByIdProvider(question.listingId));

    return listingAsync.when(
      data: (listing) => GestureDetector(
        onTap: () {
          if (listing != null) Navigator.push(context, MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: listing)));
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.04), blurRadius: 10, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: listing?.images.isNotEmpty == true
                        ? Image.network(listing!.images.first, width: 44, height: 44, fit: BoxFit.cover)
                        : Container(width: 44, height: 44, color: Theme.of(context).colorScheme.surface,
                            child: const Icon(Icons.directions_car_rounded, color: Color(0xFFCCCCDD), size: 22)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      listing != null ? '${listing.make} ${listing.model}' : 'Unknown Car',
                      style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 14),
                    ),
                  ),
                  Text(
                    '${question.timestamp.day}/${question.timestamp.month}',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
                  ),
                ],
              ),
              Container(margin: const EdgeInsets.symmetric(vertical: 12), height: 1, color: Theme.of(context).dividerColor),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 28, height: 28, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF6C63FF).withValues(alpha: 0.1)),
                      child: const Icon(Icons.help_outline_rounded, size: 14, color: Color(0xFF6C63FF))),
                  const SizedBox(width: 10),
                  Expanded(child: Text(question.questionText, style: TextStyle(fontSize: 14, color: Theme.of(context).textTheme.bodyMedium?.color, height: 1.5))),
                ],
              ),
              if (question.answerText != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: const Color(0xFF00C97A).withValues(alpha: 0.07),
                    border: Border.all(color: const Color(0xFF00C97A).withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.reply_rounded, size: 16, color: Color(0xFF00C97A)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(question.answerText!, style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.bodyMedium?.color, fontStyle: FontStyle.italic, height: 1.4))),
                    ],
                  ),
                ),
              ] else ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(width: 6, height: 6, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFFB547))),
                    const SizedBox(width: 8),
                    Text('Waiting for seller response...', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor, fontStyle: FontStyle.italic)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      loading: () => Container(
        height: 80, margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18)),
        child: const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6C63FF)))),
      ),
      error: (_, _) => const SizedBox(),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/listing_providers.dart';
import '../listings/car_details_screen.dart';
import '../listings/add_listing_wizard.dart';

class MyListingsScreen extends ConsumerWidget {
  const MyListingsScreen({super.key, required this.userId});
  final String userId;

  String _formatPrice(double price) {
    if (price >= 100000) return '${(price / 100000).toStringAsFixed(1)}L';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myListingsAsync = ref.watch(myListingsProvider(userId));

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('My Listings', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(color: Theme.of(context).dividerColor, height: 1)),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddListingWizard())),
        backgroundColor: const Color(0xFF6C63FF),
        elevation: 4,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: myListingsAsync.when(
        data: (listings) {
          if (listings.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF6C63FF).withValues(alpha: 0.08)),
                    child: const Icon(Icons.directions_car_rounded, size: 38, color: Color(0xFF6C63FF)),
                  ),
                  const SizedBox(height: 20),
                  Text('No records to display', style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600, fontSize: 17)),
                  const SizedBox(height: 6),
                  Text('Tap + to add your first listing.', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddListingWizard())),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('List Your Car'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: listings.length,
            itemBuilder: (context, index) {
              final listing = listings[index];
              final img = listing.images.isEmpty ? null : listing.images.first;
              final isActive = listing.status == 'active';

              return GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: listing))),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Theme.of(context).dividerColor),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.04), blurRadius: 10, offset: const Offset(0, 2))],
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: img == null
                            ? Container(width: 72, height: 72, color: Theme.of(context).colorScheme.surface, child: const Icon(Icons.directions_car_rounded, color: Color(0xFFCCCCDD), size: 30))
                            : Image.network(img, width: 72, height: 72, fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(width: 72, height: 72, color: Theme.of(context).colorScheme.surface)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text('${listing.make} ${listing.model}', style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color, fontSize: 15))),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: isActive ? const Color(0xFF00C97A).withValues(alpha: 0.1) : Theme.of(context).dividerColor,
                                  ),
                                  child: Text(
                                    isActive ? 'Active' : listing.status,
                                    style: TextStyle(color: isActive ? const Color(0xFF00C97A) : Theme.of(context).textTheme.bodyMedium?.color, fontSize: 12, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('${listing.year} • ${listing.mileage} km', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
                            const SizedBox(height: 6),
                            ShaderMask(
                              shaderCallback: (b) => const LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF00BFFF)]).createShader(b),
                              child: Text('₹${_formatPrice(listing.price)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).colorScheme.surface),
                        child: Icon(Icons.chevron_right_rounded, color: Theme.of(context).hintColor, size: 18),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF))),
        error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: Color(0xFFFF4D6D)))),
      ),
    );
  }
}

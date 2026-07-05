import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/car_listing_model.dart';
import '../../providers/listing_providers.dart';
import 'car_details_screen.dart';

class FavoriteListingsScreen extends ConsumerWidget {
  const FavoriteListingsScreen({super.key, required this.user});
  final User user;

  String _formatPrice(double price) {
    if (price >= 100000) return '${(price / 100000).toStringAsFixed(1)}L';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stream = ref.read(listingServiceProvider).getFavoriteListings(user.uid);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Saved Cars', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(color: Theme.of(context).dividerColor, height: 1)),
      ),
      body: StreamBuilder<List<CarListingModel>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)));
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Color(0xFFFF4D6D))));
          }

          final listings = snapshot.data ?? [];
          if (listings.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFF4D6D).withValues(alpha: 0.08)),
                    child: const Icon(Icons.favorite_outline_rounded, size: 38, color: Color(0xFFFF4D6D)),
                  ),
                  const SizedBox(height: 20),
                  Text('No records to display', style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600, fontSize: 17)),
                  const SizedBox(height: 6),
                  Text('Hearts on listings will save them here.', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: listings.length,
            itemBuilder: (context, index) {
              final listing = listings[index];
              final imageUrl = listing.images.isEmpty ? null : listing.images.first;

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
                        child: imageUrl == null
                            ? Container(width: 72, height: 72, color: Theme.of(context).colorScheme.surface, child: const Icon(Icons.directions_car_rounded, color: Color(0xFFCCCCDD), size: 30))
                            : Image.network(imageUrl, width: 72, height: 72, fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(width: 72, height: 72, color: Theme.of(context).colorScheme.surface)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${listing.make} ${listing.model}', style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.titleMedium?.color, fontSize: 15)),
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
                      IconButton(
                        icon: const Icon(Icons.favorite_rounded, color: Color(0xFFFF4D6D), size: 22),
                        onPressed: () => ref.read(listingServiceProvider).setFavorite(userId: user.uid, listingId: listing.id, isFavorite: false),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../config/cloudinary_config.dart';
import '../models/car_listing_model.dart';
import '../models/listing_filter.dart';
import '../models/question_model.dart';
import '../services/cloudinary_service.dart';
import '../services/listing_service.dart';

final cloudinaryServiceProvider = Provider<CloudinaryService>((ref) {
  return CloudinaryService(
    cloudName: CloudinaryConfig.cloudName,
    uploadPreset: CloudinaryConfig.uploadPreset,
  );
});

final listingServiceProvider = Provider<ListingService>((ref) {
  return ListingService(
    firestore: FirebaseFirestore.instance,
    auth: FirebaseAuth.instance,
    cloudinary: ref.read(cloudinaryServiceProvider),
  );
});

final featuredListingsProvider = StreamProvider<List<CarListingModel>>((ref) {
  return ref.read(listingServiceProvider).getFeaturedListings();
});

final recentListingsProvider = StreamProvider<List<CarListingModel>>((ref) {
  return ref.read(listingServiceProvider).getRecentListings();
});

final allActiveListingsProvider = StreamProvider<List<CarListingModel>>((ref) {
  return ref.read(listingServiceProvider).getListings();
});

// EFFICIENT: Live location provider managed by Riverpod
final userLocationProvider = StreamProvider<Position?>((ref) {
  return Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.medium,
      distanceFilter: 50, // Only update every 50 meters
    ),
  );
});

// EFFICIENT: Filter state provider using modern Notifier
class SearchFilterNotifier extends Notifier<ListingFilter> {
  @override
  ListingFilter build() => ListingFilter();

  void update(ListingFilter filter) => state = filter;
}

final searchFilterProvider =
    NotifierProvider<SearchFilterNotifier, ListingFilter>(
      SearchFilterNotifier.new,
    );

// EFFICIENT: Memoized filtered listings
final filteredListingsProvider = Provider<AsyncValue<List<CarListingModel>>>((
  ref,
) {
  final listingsAsync = ref.watch(allActiveListingsProvider);
  final filter = ref.watch(searchFilterProvider);
  final locationAsync = ref.watch(userLocationProvider);

  return listingsAsync.whenData((listings) {
    return listings.where((listing) {
      // Basic Text Filters
      if (filter.make != null &&
          filter.make!.isNotEmpty &&
          !listing.make.toLowerCase().contains(filter.make!.toLowerCase())) {
        return false;
      }
      if (filter.model != null &&
          filter.model!.isNotEmpty &&
          !listing.model.toLowerCase().contains(filter.model!.toLowerCase())) {
        return false;
      }

      // Numeric Range Filters
      if (filter.minPrice != null && listing.price < filter.minPrice!)
        return false;
      if (filter.maxPrice != null && listing.price > filter.maxPrice!)
        return false;
      if (filter.minYear != null && listing.year < filter.minYear!)
        return false;
      if (filter.maxYear != null && listing.year > filter.maxYear!)
        return false;

      // Distance Filter (High Efficiency check)
      if (filter.radiusKm != null) {
        final userPos = locationAsync.value;
        if (userPos == null)
          return true; // Show all if location not yet available

        final distance =
            Geolocator.distanceBetween(
              userPos.latitude,
              userPos.longitude,
              listing.locationLat,
              listing.locationLng,
            ) /
            1000.0;

        if (distance > filter.radiusKm!) return false;
      }

      return true;
    }).toList();
  });
});
final listingByIdProvider = StreamProvider.family<CarListingModel?, String>((
  ref,
  id,
) {
  return FirebaseFirestore.instance
      .collection('listings')
      .doc(id)
      .snapshots()
      .map(
        (doc) =>
            doc.exists ? CarListingModel.fromMap(doc.data()!, doc.id) : null,
      );
});

final myListingsProvider = StreamProvider.family<List<CarListingModel>, String>(
  (ref, userId) {
    return FirebaseFirestore.instance
        .collection('listings')
        .where('sellerId', isEqualTo: userId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => CarListingModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  },
);

final questionsProvider = StreamProvider.family<List<QuestionModel>, String>((
  ref,
  listingId,
) {
  return ref.read(listingServiceProvider).watchQuestions(listingId);
});

final userInquiriesProvider =
    StreamProvider.family<List<QuestionModel>, String>((ref, userId) {
      return ref.read(listingServiceProvider).watchUserQuestions(userId);
    });

final userPurchasesProvider =
    StreamProvider.family<List<CarListingModel>, String>((ref, userId) {
      return FirebaseFirestore.instance
          .collection('listings')
          .where('soldToUserId', isEqualTo: userId)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => CarListingModel.fromMap(doc.data(), doc.id))
                .toList(),
          );
    });

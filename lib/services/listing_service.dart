import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../services/cloudinary_service.dart';
import '../services/app_notification_service.dart';
import '../models/car_listing_model.dart';
import '../models/listing_filter.dart';
import '../models/question_model.dart';

class ListingService {
  ListingService({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
    required CloudinaryService cloudinary,
  }) : _firestore = firestore,
       _auth = auth,
       _cloudinary = cloudinary;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final CloudinaryService _cloudinary;

  Future<String> createListing({
    required CarListingModel listing,
    required List<XFile> images,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'not_authenticated',
        message: 'Please sign in to create a listing.',
      );
    }

    final docRef = _firestore.collection('listings').doc();
    final listingId = docRef.id;

    final imageUrls = images.isEmpty
        ? <String>[]
        : await _cloudinary.uploadImages(images);

    final payload = listing.copyWith(
      id: listingId,
      sellerId: user.uid,
      images: imageUrls,
      createdAt: DateTime.now(),
    );

    final batch = _firestore.batch();
    batch.set(docRef, payload.toMap());
    final userListingRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('listings')
        .doc(listingId);
    batch.set(userListingRef, {
      'listingId': listingId,
      'status': payload.status,
      'createdAt': payload.createdAt.toIso8601String(),
    });
    await batch.commit();
    return listingId;
  }

  Stream<List<CarListingModel>> getListings({ListingFilter? filter}) {
    // Fetch all listings and filter in memory to avoid Firestore index issues
    return _firestore.collection('listings').limit(500).snapshots().map((snapshot) {
      try {
        var items = snapshot.docs
            .map((doc) {
              try {
                return CarListingModel.fromMap(doc.data(), doc.id);
              } catch (e) {
                 debugPrint('Error parsing listing ${doc.id}: $e');
                return null;
              }
            })
            .whereType<CarListingModel>()
            .where((listing) => listing.status == 'active')
            .toList();

        // Apply filter conditions if provided
        if (filter != null) {
          if (filter.make != null && filter.make!.isNotEmpty) {
            items = items
                .where((l) => l.make.toLowerCase() == filter.make!.toLowerCase())
                .toList();
          }
          if (filter.model != null && filter.model!.isNotEmpty) {
            items = items
                .where((l) => l.model.toLowerCase() == filter.model!.toLowerCase())
                .toList();
          }
          if (filter.minPrice != null) {
            items = items.where((l) => l.price >= filter.minPrice!).toList();
          }
          if (filter.maxPrice != null) {
            items = items.where((l) => l.price <= filter.maxPrice!).toList();
          }
          if (filter.minYear != null) {
            items = items.where((l) => l.year >= filter.minYear!).toList();
          }
          if (filter.maxYear != null) {
            items = items.where((l) => l.year <= filter.maxYear!).toList();
          }
          if (filter.radiusKm != null && filter.userLat != null && filter.userLng != null) {
            items = items.where((l) {
              final distanceMeters = Geolocator.distanceBetween(
                filter.userLat!,
                filter.userLng!,
                l.locationLat,
                l.locationLng,
              );
              return distanceMeters / 1000.0 <= filter.radiusKm!;
            }).toList();
          }
        }

        return items;
      } catch (e) {
         debugPrint('Error in getListings stream map: $e');
        rethrow;
      }
    });
  }

  Stream<List<CarListingModel>> getFeaturedListings() {
    return _firestore
        .collection('listings')
        .where('isPremium', isEqualTo: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
          final items = snapshot.docs
              .map((doc) {
                return CarListingModel.fromMap(doc.data(), doc.id);
              })
              .where((listing) => listing.status == 'active')
              .toList();

          items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return items.take(10).toList();
        });
  }

  Stream<List<CarListingModel>> getRecentListings() {
    return _firestore.collection('listings').limit(100).snapshots().map((
      snapshot,
    ) {
      final items = snapshot.docs
          .map((doc) {
            return CarListingModel.fromMap(doc.data(), doc.id);
          })
          .where((listing) => listing.status == 'active')
          .toList();

      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items.take(20).toList();
    });
  }

  // Simple geo-query approximation
  Stream<List<CarListingModel>> getNearbyListings(
    double lat,
    double lng,
    double radiusKm,
  ) {
    // 1 degree of latitude is approx 111km
    final latDelta = radiusKm / 111.0;
    final lngDelta =
        radiusKm / (111.0 * 0.7); // Approximate adjustment for longitude

    return _firestore
        .collection('listings')
        .where('locationLat', isGreaterThanOrEqualTo: lat - latDelta)
        .where('locationLat', isLessThanOrEqualTo: lat + latDelta)
        // Note: Firestore doesn't allow multiple range filters on different fields easily without composite indexes
        // and it can be tricky with longitude. For now, we filter by latitude range in DB and longitude in memory or just use lat only for DB.
        .snapshots()
        .map((snapshot) {
          final nearbyWithDistance = snapshot.docs
              .map((doc) => CarListingModel.fromMap(doc.data(), doc.id))
              .where((listing) => listing.status == 'active')
              .where(
                (listing) =>
                    (listing.locationLng >= lng - lngDelta) &&
                    (listing.locationLng <= lng + lngDelta),
              )
              .map((listing) {
                final distanceMeters = Geolocator.distanceBetween(
                  lat,
                  lng,
                  listing.locationLat,
                  listing.locationLng,
                );
                return MapEntry(listing, distanceMeters / 1000.0);
              })
              .where((entry) => entry.value <= radiusKm)
              .toList();

          nearbyWithDistance.sort((a, b) => a.value.compareTo(b.value));
          return nearbyWithDistance.map((entry) => entry.key).toList();
        });
  }

  Stream<Set<String>> watchFavoriteIds(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => (doc.data()['listingId'] ?? doc.id).toString())
              .toSet();
        });
  }

  Future<void> setFavorite({
    required String userId,
    required String listingId,
    required bool isFavorite,
  }) async {
    final ref = _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .doc(listingId);

    if (isFavorite) {
      await ref.set({
        'listingId': listingId,
        'createdAt': DateTime.now().toIso8601String(),
      });
    } else {
      await ref.delete();
    }
  }

  Stream<List<CarListingModel>> getFavoriteListings(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .snapshots()
        .asyncMap((snapshot) async {
          final ids = snapshot.docs
              .map((doc) => (doc.data()['listingId'] ?? doc.id).toString())
              .toList();

          if (ids.isEmpty) {
            return <CarListingModel>[];
          }

          final docs = await Future.wait(
            ids.map((id) => _firestore.collection('listings').doc(id).get()),
          );

          final idOrder = <String, int>{
            for (var i = 0; i < ids.length; i++) ids[i]: i,
          };

          final listings = docs
              .where((doc) => doc.exists)
              .map((doc) => CarListingModel.fromMap(doc.data()!, doc.id))
              .where((listing) => listing.status == 'active')
              .toList();

          listings.sort((a, b) {
            final ai = idOrder[a.id] ?? 999999;
            final bi = idOrder[b.id] ?? 999999;
            return ai.compareTo(bi);
          });

          return listings;
        });
  }

  // Q&A Section
  Stream<List<QuestionModel>> watchQuestions(String listingId) {
    return _firestore
        .collection('listings')
        .doc(listingId)
        .collection('questions')
        .snapshots()
        .map((snapshot) {
          final questions = snapshot.docs
              .map((doc) => QuestionModel.fromMap(doc.data(), doc.id))
              .toList();
          questions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return questions;
        });
  }

  Future<void> askQuestion({
    required String listingId,
    required String sellerId,
    required String userId,
    required String userName,
    required String questionText,
  }) async {
    final question = QuestionModel(
      id: '',
      listingId: listingId,
      sellerId: sellerId,
      userId: userId,
      userName: userName,
      questionText: questionText,
      timestamp: DateTime.now(),
    );

    await _firestore
        .collection('listings')
        .doc(listingId)
        .collection('questions')
        .add(question.toMap());

    if (sellerId != userId) {
      await AppNotificationService().sendNotification(
        recipientId: sellerId,
        title: 'New Question',
        body: '$userName asked a question about your listing.',
        type: 'question',
        relatedId: listingId,
      );
    }
  }

  Future<void> answerQuestion({
    required String listingId,
    required String questionId,
    required String answerText,
    required String askerId,
    required String carTitle,
  }) async {
    await _firestore
        .collection('listings')
        .doc(listingId)
        .collection('questions')
        .doc(questionId)
        .update({'answerText': answerText});

    final user = _auth.currentUser;
    if (user != null && askerId != user.uid) {
      await AppNotificationService().sendNotification(
        recipientId: askerId,
        title: 'Answer to your question',
        body: 'The seller answered your question about "$carTitle".',
        type: 'answer',
        relatedId: listingId,
      );
    }
  }

  Stream<List<QuestionModel>> watchUserQuestions(String userId) {
    // No .orderBy() here — avoids needing a composite Firestore index.
    // We sort in-memory after fetching, which is fine for typical user inquiry volumes.
    return _firestore
        .collectionGroup('questions')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .handleError((error) {
          debugPrint('watchUserQuestions error: $error');
        })
        .map((snapshot) {
      final questions = snapshot.docs
          .map((doc) {
            try {
              return QuestionModel.fromMap(doc.data(), doc.id);
            } catch (e) {
              debugPrint('Error parsing question: $e');
              return null;
            }
          })
          .whereType<QuestionModel>()
          .toList();
      questions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return questions;
    });
  }

  Future<CarListingModel?> getListingByIdFallback(String id) async {
    try {
      final doc = await _firestore.collection('listings').doc(id).get();
      if (doc.exists && doc.data() != null) {
        return CarListingModel.fromMap(doc.data()!, doc.id);
      }
    } catch (e) {
      debugPrint('Error getting listing by ID fallback: $e');
    }
    return null;
  }
}

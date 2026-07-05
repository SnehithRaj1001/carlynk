import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/review_model.dart';

class ReviewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> submitReview(ReviewModel review) async {
    final reviewRef = _firestore.collection('reviews').doc();
    final userRef = _firestore.collection('users').doc(review.revieweeId);

    await _firestore.runTransaction((transaction) async {
      // 1. Get the current user data to calculate new average
      final userDoc = await transaction.get(userRef);
      
      double currentRating = 0.0;
      int currentReviewCount = 0;

      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;
        currentRating = (userData['rating'] ?? 0.0).toDouble();
        currentReviewCount = (userData['reviewCount'] ?? 0).toInt();
      }

      final newReviewCount = currentReviewCount + 1;
      final newRating = ((currentRating * currentReviewCount) + review.rating) / newReviewCount;

      // 2. Add the review
      transaction.set(reviewRef, review.toMap());

      // 3. Update the user rating
      transaction.set(userRef, {
        'rating': newRating,
        'reviewCount': newReviewCount,
      }, SetOptions(merge: true));
    });
  }

  Stream<List<ReviewModel>> watchUserReviews(String userId) {
    return _firestore
        .collection('reviews')
        .where('revieweeId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ReviewModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }
}

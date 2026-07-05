import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification_model.dart';
import 'package:flutter/foundation.dart';

class AppNotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<AppNotificationModel>> watchNotifications(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .handleError((error) {
          debugPrint('watchNotifications error: $error');
        })
        .map((snapshot) {
      final notifications = snapshot.docs
          .map((doc) => AppNotificationModel.fromMap(doc.data(), doc.id))
          .toList();
      
      // Manual sort to handle the transition from String timestamps to Timestamp objects
      // and ensure consistent behavior across all data versions.
      notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      
      return notifications;
    });
  }

  Future<void> sendNotification({
    required String recipientId,
    required String title,
    required String body,
    required String type,
    required String relatedId,
  }) async {
    try {
      final notif = AppNotificationModel(
        id: '',
        userId: recipientId,
        title: title,
        body: body,
        type: type,
        relatedId: relatedId,
        timestamp: DateTime.now(),
        isRead: false,
      );

      await _firestore
          .collection('users')
          .doc(recipientId)
          .collection('notifications')
          .add(notif.toMap());
    } catch (e) {
      debugPrint('Error sending notification: $e');
    }
  }

  Future<void> markAsRead(String userId, String notificationId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  Future<void> markAllAsRead(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .get();
      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
    }
  }
}

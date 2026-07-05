import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';
import '../services/app_notification_service.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get or create a chat room between buyer and seller for a specific listing
  Future<String> getOrCreateChatRoom({
    required String listingId,
    required String buyerId,
    required String sellerId,
  }) async {
    final roomId = '${listingId}_$buyerId';
    final roomDoc = await _firestore.collection('chat_rooms').doc(roomId).get();

    if (!roomDoc.exists) {
      final newRoom = ChatRoomModel(
        id: roomId,
        listingId: listingId,
        sellerId: sellerId,
        buyerId: buyerId,
        lastMessage: '',
        lastMessageTime: DateTime.now(),
        lastMessageSenderId: '',
        participants: [buyerId, sellerId],
        readBy: [buyerId], // Initializing with the person who creates it
      );
      await _firestore.collection('chat_rooms').doc(roomId).set(newRoom.toMap());
    }

    return roomId;
  }

  // Send a message in a specific chat room
  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String receiverId,
    required String listingId,
    required String text,
    String type = 'text',
    String? imageUrl,
    String? videoUrl,
    double? offerPrice,
    String? offerStatus,
  }) async {
    final messageDoc = _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc();

    final message = MessageModel(
      id: messageDoc.id,
      senderId: senderId,
      receiverId: receiverId,
      listingId: listingId,
      text: text,
      timestamp: DateTime.now(),
      isRead: false,
      type: type,
      imageUrl: imageUrl,
      videoUrl: videoUrl,
      offerPrice: offerPrice,
      offerStatus: offerStatus,
      offerPaymentStatus: type == 'offer' ? 'unpaid' : null,
      paymentGateway: type == 'offer' ? 'dummy' : null,
    );

    final batch = _firestore.batch();
    
    // 1. Add the message to the subcollection
    batch.set(messageDoc, message.toMap());

    // 2. Update the chat room metadata for the inbox
    String lastMsgSnippet = text;
    if (type == 'image') lastMsgSnippet = '📷 Image';
    if (type == 'video') lastMsgSnippet = '🎥 Video';
    if (type == 'offer') lastMsgSnippet = '💰 Offer: INR ${offerPrice?.toStringAsFixed(0)}';

    batch.update(_firestore.collection('chat_rooms').doc(roomId), {
      'lastMessage': lastMsgSnippet,
      'lastMessageTime': DateTime.now().toIso8601String(),
      'lastMessageSenderId': senderId,
      'readBy': [senderId], // Reset read status to ONLY the sender
    });

    await batch.commit();
  }

  Future<void> markOfferCheckoutOpened({
    required String roomId,
    required String messageId,
    required String checkoutUrl,
  }) async {
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
          'offerPaymentStatus': 'checkout_opened',
          'offerPaymentCheckoutUrl': checkoutUrl,
          'paymentGateway': 'dummy',
          'offerPaymentUpdatedAt': DateTime.now().toIso8601String(),
        });
  }

  Future<void> markOfferPaymentProcessing({
    required String roomId,
    required String messageId,
    required String paymentIntentId,
  }) async {
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
          'offerPaymentStatus': 'processing',
          'offerPaymentIntentId': paymentIntentId,
          'paymentGateway': 'dummy',
          'offerPaymentUpdatedAt': DateTime.now().toIso8601String(),
        });
  }

  Future<void> updateOfferPaymentStatus({
    required String roomId,
    required String messageId,
    required String paymentStatus,
  }) async {
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
          'offerPaymentStatus': paymentStatus,
          'offerPaymentUpdatedAt': DateTime.now().toIso8601String(),
        });
  }

  Future<void> finalizeOfferPaymentAndMarkSold({
    required String roomId,
    required String messageId,
    required String listingId,
    required String sellerId,
    required String buyerId,
    required double paidAmount,
  }) async {
    final nowIso = DateTime.now().toIso8601String();
    final roomRef = _firestore.collection('chat_rooms').doc(roomId);
    final messageRef = roomRef.collection('messages').doc(messageId);
    final listingRef = _firestore.collection('listings').doc(listingId);
    final sellerListingRef = _firestore
        .collection('users')
        .doc(sellerId)
        .collection('listings')
        .doc(listingId);

    final batch = _firestore.batch();

    batch.update(messageRef, {
      'offerPaymentStatus': 'paid',
      'paymentGateway': 'dummy',
      'offerPaymentUpdatedAt': nowIso,
    });

    batch.set(listingRef, {
      'status': 'sold',
      'soldAt': nowIso,
      'soldToUserId': buyerId,
      'soldPrice': paidAmount,
    }, SetOptions(merge: true));

    batch.set(sellerListingRef, {
      'status': 'sold',
      'soldAt': nowIso,
      'soldToUserId': buyerId,
      'soldPrice': paidAmount,
    }, SetOptions(merge: true));

    batch.set(roomRef, {
      'isLocked': true,
      'lockReason': 'sale_completed',
      'lockedAt': nowIso,
      'lastMessage': '✅ Payment successful. Listing marked as SOLD.',
      'lastMessageTime': nowIso,
      'lastMessageSenderId': buyerId,
      'readBy': [buyerId],
    }, SetOptions(merge: true));

    await batch.commit();
  }

  // Update offer status (accept/reject)
  Future<void> updateOfferStatus({
    required String roomId,
    required String messageId,
    required String status,
    required String offerSenderId,
  }) async {
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({'offerStatus': status});

    final user = FirebaseAuth.instance.currentUser;
    if (user != null && offerSenderId != user.uid) {
      await AppNotificationService().sendNotification(
        recipientId: offerSenderId,
        title: 'Offer Updated',
        body: 'Your offer was $status.',
        type: 'offer_$status',
        relatedId: roomId,
      );
    }
  }

  // Watch messages in a specific chat room
  Stream<List<MessageModel>> watchMessages(String roomId) {
    return _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => MessageModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  // Watch all chat rooms for a specific user (as buyer or seller)
  Stream<List<ChatRoomModel>> watchChatRooms(String userId) {
    return _firestore
        .collection('chat_rooms')
        .where(
          Filter.or(
            Filter('participants', arrayContains: userId),
            Filter('buyerId', isEqualTo: userId),
            Filter('sellerId', isEqualTo: userId),
          ),
        )
        .snapshots()
        .map((snapshot) {
      final rooms = snapshot.docs
          .map((doc) => ChatRoomModel.fromMap(doc.data(), doc.id))
          .toList();
      
      rooms.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
      return rooms;
    });
  }

  // Watch chat rooms where user is specifically the buyer
  Stream<List<ChatRoomModel>> watchBuyingRooms(String userId) {
    return _firestore
        .collection('chat_rooms')
        .where('buyerId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      try {
        final rooms = snapshot.docs
            .map((doc) {
              try {
                return ChatRoomModel.fromMap(doc.data(), doc.id);
              } catch (e) {
                debugPrint('Error parsing chat room ${doc.id}: $e');
                return null;
              }
            })
            .whereType<ChatRoomModel>()
            .toList();
        rooms.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
        return rooms;
      } catch (e) {
        debugPrint('Error in watchBuyingRooms map: $e');
        rethrow;
      }
    });
  }

  // Mark all messages as read in a chat room for the current user
  Future<void> markAsRead(String roomId, String userId) async {
    // 1. Update individual messages
    final unreadMessages = await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .where('receiverId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    if (unreadMessages.docs.isNotEmpty) {
      final batch = _firestore.batch();
      for (var doc in unreadMessages.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    }

    // 2. Update the room-level readBy status
    await _firestore.collection('chat_rooms').doc(roomId).update({
      'readBy': FieldValue.arrayUnion([userId]),
    });
  }
}

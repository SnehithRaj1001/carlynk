import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../providers/notification_providers.dart';
import '../../providers/listing_providers.dart';
import '../../models/notification_model.dart';
import '../listings/car_details_screen.dart';
import '../chat/chat_room_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(userNotificationsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(color: Theme.of(context).dividerColor, height: 1)),
        actions: [
          TextButton(
            onPressed: () {
              final user = FirebaseAuth.instance.currentUser;
              if (user != null) ref.read(appNotificationServiceProvider).markAllAsRead(user.uid);
            },
            child: const Text('Mark all read', style: TextStyle(color: Color(0xFF6C63FF), fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF6C63FF).withValues(alpha: 0.08)),
                    child: const Icon(Icons.notifications_off_outlined, size: 38, color: Color(0xFF6C63FF)),
                  ),
                  const SizedBox(height: 20),
                  Text('No records to display', style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600, fontSize: 17)),
                  const SizedBox(height: 6),
                  Text('No new notifications', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: notifications.length,
            itemBuilder: (context, index) => _NotificationTile(notification: notifications[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF))),
        error: (err, stack) => Center(child: Text('Error: $err', style: const TextStyle(color: Color(0xFFFF4D6D)))),
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  final AppNotificationModel notification;
  const _NotificationTile({required this.notification});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = _notifConfig(notification.type);

    void handleTap() async {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && !notification.isRead) {
        ref.read(appNotificationServiceProvider).markAsRead(user.uid, notification.id);
      }

      if (notification.type == 'question' || notification.type == 'answer') {
        try {
          if (!context.mounted) return;
          showDialog(context: context, barrierDismissible: false,
              builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF))));
          final listing = await ref.read(listingServiceProvider).getListingByIdFallback(notification.relatedId);
          if (context.mounted) {
            Navigator.pop(context);
            if (listing != null) {
              Navigator.push(context, MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: listing)));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Listing no longer exists.')));
            }
          }
        } catch (e) {
          if (context.mounted) Navigator.pop(context);
        }
      } else if (notification.type.startsWith('offer_')) {
        try {
          if (!context.mounted) return;
          showDialog(context: context, barrierDismissible: false,
              builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF))));
          final roomId = notification.relatedId;
          final roomDoc = await FirebaseFirestore.instance.collection('chat_rooms').doc(roomId).get();
          if (context.mounted) {
            Navigator.pop(context);
            if (roomDoc.exists) {
              final roomData = roomDoc.data()!;
              final buyerId = roomData['buyerId'] as String;
              final sellerId = roomData['sellerId'] as String;
              final otherUserId = user!.uid == buyerId ? sellerId : buyerId;
              Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoomScreen(roomId: roomId, currentUser: user, listingId: roomData['listingId'] as String, otherUserId: otherUserId)));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chat room not found.')));
            }
          }
        } catch (e) {
          if (context.mounted) Navigator.pop(context);
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: handleTap,
          borderRadius: BorderRadius.circular(18),
          splashColor: config.color.withValues(alpha: 0.06),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: Theme.of(context).cardColor,
              border: Border.all(
                color: notification.isRead ? Theme.of(context).dividerColor : config.color.withValues(alpha: 0.25),
                width: 1,
              ),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.15 : (notification.isRead ? 0.03 : 0.06)), blurRadius: 10, offset: const Offset(0, 2))],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: config.color.withValues(alpha: 0.1),
                  ),
                  child: Icon(config.icon, color: config.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(notification.title,
                                style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: notification.isRead ? FontWeight.w500 : FontWeight.w700, fontSize: 14)),
                          ),
                          if (!notification.isRead)
                            Container(width: 7, height: 7, margin: const EdgeInsets.only(left: 8, top: 3),
                                decoration: BoxDecoration(shape: BoxShape.circle, color: config.color)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(notification.body, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13, height: 1.4)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: config.color.withValues(alpha: 0.09)),
                            child: Text(config.label, style: TextStyle(color: config.color, fontSize: 11, fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(width: 8),
                          Text(timeago.format(notification.timestamp), style: TextStyle(color: Theme.of(context).hintColor, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  _NotifConfig _notifConfig(String type) {
    switch (type) {
      case 'question': return _NotifConfig(icon: Icons.help_outline_rounded, color: const Color(0xFF6C63FF), label: 'Question');
      case 'answer': return _NotifConfig(icon: Icons.question_answer_rounded, color: const Color(0xFF00BFFF), label: 'Answer');
      case 'offer_accepted': return _NotifConfig(icon: Icons.check_circle_outline_rounded, color: const Color(0xFF00C97A), label: 'Offer Accepted');
      case 'offer_rejected': return _NotifConfig(icon: Icons.cancel_outlined, color: const Color(0xFFFF4D6D), label: 'Offer Declined');
      default: return _NotifConfig(icon: Icons.notifications_rounded, color: const Color(0xFF9999AA), label: 'Notification');
    }
  }
}

class _NotifConfig {
  final IconData icon;
  final Color color;
  final String label;
  const _NotifConfig({required this.icon, required this.color, required this.label});
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/chat_providers.dart';
import '../../providers/listing_providers.dart';
import '../../providers/auth_providers.dart';
import '../../models/chat_room_model.dart';
import 'chat_room_screen.dart';

class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key, required this.user});
  final User user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatRoomsAsync = ref.watch(chatRoomsProvider(user.uid));

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Messages', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Theme.of(context).dividerColor, height: 1),
        ),
      ),
      body: chatRoomsAsync.when(
        data: (rooms) {
          if (rooms.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF6C63FF).withValues(alpha: 0.08),
                    ),
                    child: const Icon(Icons.chat_bubble_outline_rounded, size: 36, color: Color(0xFF6C63FF)),
                  ),
                  const SizedBox(height: 20),
                  Text('No records to display', style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600, fontSize: 17)),
                  const SizedBox(height: 6),
                  Text('Start chatting by inquiring about a car.', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: rooms.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) => _ChatRoomTile(room: rooms[index], currentUserId: user.uid),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF))),
        error: (error, stack) => Center(child: Text('Error: $error', style: const TextStyle(color: Color(0xFFFF4D6D)))),
      ),
    );
  }
}

class _ChatRoomTile extends ConsumerWidget {
  const _ChatRoomTile({required this.room, required this.currentUserId});
  final ChatRoomModel room;
  final String currentUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingAsync = ref.watch(listingByIdProvider(room.listingId));
    final otherUserId = room.sellerId == currentUserId ? room.buyerId : room.sellerId;
    final otherUserAsync = ref.watch(userByIdProvider(otherUserId));

    final listing = listingAsync.value;
    final otherUser = otherUserAsync.value;

    if (listing != null && otherUser != null) {
      final time = room.lastMessageTime;
      final timeStr = '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
      final isUnread = !room.readBy.contains(currentUserId);

      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => ChatRoomScreen(
              roomId: room.id,
              currentUser: FirebaseAuth.instance.currentUser!,
              listingId: room.listingId,
              otherUserId: otherUserId,
            ),
          )),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isUnread ? const Color(0xFF6C63FF).withValues(alpha: 0.25) : Theme.of(context).dividerColor,
              ),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.04), blurRadius: 10, offset: const Offset(0, 2))],
            ),
            child: Row(
              children: [
                // Car thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: listing.images.isNotEmpty
                      ? Image.network(listing.images.first, width: 58, height: 58, fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(width: 58, height: 58, color: Theme.of(context).colorScheme.surface))
                      : Container(width: 58, height: 58, color: Theme.of(context).colorScheme.surface,
                          child: const Icon(Icons.directions_car_rounded, color: Color(0xFFCCCCDD), size: 28)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              otherUser.name,
                              style: TextStyle(
                                fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                                color: Theme.of(context).textTheme.titleMedium?.color,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Text(timeStr, style: TextStyle(fontSize: 11, color: isUnread ? const Color(0xFF6C63FF) : Theme.of(context).hintColor)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${listing.make} ${listing.model}',
                        style: const TextStyle(color: Color(0xFF6C63FF), fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              room.lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isUnread ? Theme.of(context).textTheme.titleMedium?.color : Theme.of(context).hintColor,
                                fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          if (isUnread)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(left: 8),
                              decoration: const BoxDecoration(color: Color(0xFF6C63FF), shape: BoxShape.circle),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Loading skeleton
    return Container(
      height: 86,
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.03), blurRadius: 8)]),
      child: const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6C63FF)))),
    );
  }
}

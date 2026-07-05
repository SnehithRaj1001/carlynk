import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/chat_service.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';

final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService();
});

final chatRoomsProvider = StreamProvider.family<List<ChatRoomModel>, String>((
  ref,
  userId,
) {
  return ref.read(chatServiceProvider).watchChatRooms(userId);
});

final chatMessagesProvider = StreamProvider.family<List<MessageModel>, String>((
  ref,
  roomId,
) {
  return ref.read(chatServiceProvider).watchMessages(roomId);
});

final buyingHistoryProvider =
    StreamProvider.family<List<ChatRoomModel>, String>((ref, userId) {
      return ref.read(chatServiceProvider).watchBuyingRooms(userId);
    });

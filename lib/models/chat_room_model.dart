class ChatRoomModel {
  final String id;
  final String listingId;
  final String sellerId;
  final String buyerId;
  final String lastMessage;
  final DateTime lastMessageTime;
  final String lastMessageSenderId;
  final List<String> participants;
  final List<String> readBy;

  ChatRoomModel({
    required this.id,
    required this.listingId,
    required this.sellerId,
    required this.buyerId,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.lastMessageSenderId,
    required this.participants,
    required this.readBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'listingId': listingId,
      'sellerId': sellerId,
      'buyerId': buyerId,
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime.toIso8601String(),
      'lastMessageSenderId': lastMessageSenderId,
      'participants': participants,
      'readBy': readBy,
    };
  }

  factory ChatRoomModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ChatRoomModel(
      id: documentId,
      listingId: map['listingId'] as String? ?? '',
      sellerId: map['sellerId'] as String? ?? '',
      buyerId: map['buyerId'] as String? ?? '',
      lastMessage: map['lastMessage'] as String? ?? '',
      lastMessageTime: map['lastMessageTime'] != null
          ? DateTime.parse(map['lastMessageTime'])
          : DateTime.now(),
      lastMessageSenderId: map['lastMessageSenderId'] as String? ?? '',
      participants: (map['participants'] as List?)?.map((e) => e.toString()).toList() ?? [],
      readBy: (map['readBy'] as List?)?.map((e) => e.toString()).toList() ?? [],
    );
  }
}

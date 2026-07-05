class MessageModel {
  final String id;
  final String senderId;
  final String receiverId;
  final String listingId;
  final String text;
  final bool isRead;
  final DateTime timestamp;
  final String type; // 'text', 'image', 'offer', 'video'
  final String? imageUrl;
  final String? videoUrl;
  final double? offerPrice;
  final String? offerStatus; // 'pending', 'accepted', 'rejected'
  final String? offerPaymentStatus; // 'unpaid', 'checkout_opened', 'paid'
  final String? paymentGateway;
  final String? offerPaymentCheckoutUrl;
  final String? offerPaymentIntentId;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.listingId,
    required this.text,
    this.isRead = false,
    required this.timestamp,
    this.type = 'text',
    this.imageUrl,
    this.videoUrl,
    this.offerPrice,
    this.offerStatus,
    this.offerPaymentStatus,
    this.paymentGateway,
    this.offerPaymentCheckoutUrl,
    this.offerPaymentIntentId,
  });

  MessageModel copyWith({
    String? id,
    String? senderId,
    String? receiverId,
    String? listingId,
    String? text,
    bool? isRead,
    DateTime? timestamp,
    String? type,
    String? imageUrl,
    String? videoUrl,
    double? offerPrice,
    String? offerStatus,
    String? offerPaymentStatus,
    String? paymentGateway,
    String? offerPaymentCheckoutUrl,
    String? offerPaymentIntentId,
  }) {
    return MessageModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      listingId: listingId ?? this.listingId,
      text: text ?? this.text,
      isRead: isRead ?? this.isRead,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      imageUrl: imageUrl ?? this.imageUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      offerPrice: offerPrice ?? this.offerPrice,
      offerStatus: offerStatus ?? this.offerStatus,
      offerPaymentStatus: offerPaymentStatus ?? this.offerPaymentStatus,
      paymentGateway: paymentGateway ?? this.paymentGateway,
      offerPaymentCheckoutUrl:
          offerPaymentCheckoutUrl ?? this.offerPaymentCheckoutUrl,
      offerPaymentIntentId: offerPaymentIntentId ?? this.offerPaymentIntentId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'listingId': listingId,
      'text': text,
      'isRead': isRead,
      'timestamp': timestamp.toIso8601String(),
      'type': type,
      'imageUrl': imageUrl,
      'videoUrl': videoUrl,
      'offerPrice': offerPrice,
      'offerStatus': offerStatus,
      'offerPaymentStatus': offerPaymentStatus,
      'paymentGateway': paymentGateway,
      'offerPaymentCheckoutUrl': offerPaymentCheckoutUrl,
      'offerPaymentIntentId': offerPaymentIntentId,
    };
  }

  factory MessageModel.fromMap(Map<String, dynamic> map, String documentId) {
    return MessageModel(
      id: documentId,
      senderId: map['senderId'] ?? '',
      receiverId: map['receiverId'] ?? '',
      listingId: map['listingId'] ?? '',
      text: map['text'] ?? '',
      isRead: map['isRead'] ?? false,
      timestamp: map['timestamp'] != null
          ? DateTime.parse(map['timestamp'])
          : DateTime.now(),
      type: map['type'] ?? 'text',
      imageUrl: map['imageUrl'],
      videoUrl: map['videoUrl'],
      offerPrice: map['offerPrice']?.toDouble(),
      offerStatus: map['offerStatus'],
      offerPaymentStatus: map['offerPaymentStatus'],
      paymentGateway: map['paymentGateway'],
      offerPaymentCheckoutUrl: map['offerPaymentCheckoutUrl'],
      offerPaymentIntentId: map['offerPaymentIntentId'],
    );
  }
}

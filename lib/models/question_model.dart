class QuestionModel {
  final String id;
  final String listingId;
  final String sellerId;
  final String userId;
  final String userName;
  final String questionText;
  final String? answerText;
  final DateTime timestamp;

  QuestionModel({
    required this.id,
    required this.listingId,
    required this.sellerId,
    required this.userId,
    required this.userName,
    required this.questionText,
    this.answerText,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'listingId': listingId,
      'sellerId': sellerId,
      'userId': userId,
      'userName': userName,
      'questionText': questionText,
      'answerText': answerText,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory QuestionModel.fromMap(Map<String, dynamic> map, String id) {
    return QuestionModel(
      id: id,
      listingId: map['listingId'] ?? '',
      sellerId: map['sellerId'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? 'Anonymous',
      questionText: map['questionText'] ?? '',
      answerText: map['answerText'],
      timestamp: map['timestamp'] != null 
          ? DateTime.parse(map['timestamp']) 
          : DateTime.now(),
    );
  }
}

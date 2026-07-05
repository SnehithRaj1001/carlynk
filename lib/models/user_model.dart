class UserModel {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? profilePicture;
  final double rating;
  final int reviewCount;
  final List<String> favorites;
  final String? fcmToken;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.profilePicture,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.favorites = const [],
    this.fcmToken,
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? profilePicture,
    double? rating,
    int? reviewCount,
    List<String>? favorites,
    String? fcmToken,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      profilePicture: profilePicture ?? this.profilePicture,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      favorites: favorites ?? this.favorites,
      fcmToken: fcmToken ?? this.fcmToken,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'profilePicture': profilePicture,
      'rating': rating,
      'reviewCount': reviewCount,
      'favorites': favorites,
      'fcmToken': fcmToken,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String documentId) {
    return UserModel(
      id: documentId,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'],
      profilePicture: map['profilePicture'],
      rating: (map['rating'] ?? 0.0).toDouble(),
      reviewCount: (map['reviewCount'] ?? 0).toInt(),
      favorites: List<String>.from(map['favorites'] ?? []),
      fcmToken: map['fcmToken'],
    );
  }
}

class CarListingModel {
  final String id;
  final String sellerId;
  final String make;
  final String model;
  final int year;
  final double price;
  final int mileage;
  final String description;
  final String? vin;
  final Map<String, String> vinDetails;
  final List<String> features;
  final List<String> images;
  final String status; // 'active', 'sold', 'hidden'
  final double locationLat;
  final double locationLng;
  final bool isPremium;
  final DateTime createdAt;

  // Sale related fields
  final String? soldToUserId;
  final DateTime? soldAt;
  final double? soldPrice;

  CarListingModel({
    required this.id,
    required this.sellerId,
    required this.make,
    required this.model,
    required this.year,
    required this.price,
    required this.mileage,
    required this.description,
    this.vin,
    this.vinDetails = const {},
    this.features = const [],
    this.images = const [],
    this.status = 'active',
    required this.locationLat,
    required this.locationLng,
    this.isPremium = false,
    required this.createdAt,
    this.soldToUserId,
    this.soldAt,
    this.soldPrice,
  });

  CarListingModel copyWith({
    String? id,
    String? sellerId,
    String? make,
    String? model,
    int? year,
    double? price,
    int? mileage,
    String? description,
    String? vin,
    Map<String, String>? vinDetails,
    List<String>? features,
    List<String>? images,
    String? status,
    double? locationLat,
    double? locationLng,
    bool? isPremium,
    DateTime? createdAt,
    String? soldToUserId,
    DateTime? soldAt,
    double? soldPrice,
  }) {
    return CarListingModel(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      make: make ?? this.make,
      model: model ?? this.model,
      year: year ?? this.year,
      price: price ?? this.price,
      mileage: mileage ?? this.mileage,
      description: description ?? this.description,
      vin: vin ?? this.vin,
      vinDetails: vinDetails ?? this.vinDetails,
      features: features ?? this.features,
      images: images ?? this.images,
      status: status ?? this.status,
      locationLat: locationLat ?? this.locationLat,
      locationLng: locationLng ?? this.locationLng,
      isPremium: isPremium ?? this.isPremium,
      createdAt: createdAt ?? this.createdAt,
      soldToUserId: soldToUserId ?? this.soldToUserId,
      soldAt: soldAt ?? this.soldAt,
      soldPrice: soldPrice ?? this.soldPrice,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sellerId': sellerId,
      'make': make,
      'model': model,
      'year': year,
      'price': price,
      'mileage': mileage,
      'description': description,
      'vin': vin,
      'vinDetails': vinDetails,
      'features': features,
      'images': images,
      'status': status,
      'locationLat': locationLat,
      'locationLng': locationLng,
      'isPremium': isPremium,
      'createdAt': createdAt.toIso8601String(),
      'soldToUserId': soldToUserId,
      'soldAt': soldAt?.toIso8601String(),
      'soldPrice': soldPrice,
    };
  }

  factory CarListingModel.fromMap(Map<String, dynamic> map, String documentId) {
    return CarListingModel(
      id: documentId,
      sellerId: map['sellerId'] ?? '',
      make: map['make'] ?? '',
      model: map['model'] ?? '',
      year: map['year']?.toInt() ?? 0,
      price: (map['price'] ?? 0.0).toDouble(),
      mileage: map['mileage']?.toInt() ?? 0,
      description: map['description'] ?? '',
      vin: map['vin'],
      vinDetails: Map<String, String>.from(
        (map['vinDetails'] as Map?)?.map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        ) ??
        const {},
      ),
      features: List<String>.from(map['features'] ?? []),
      images: List<String>.from(map['images'] ?? []),
      status: map['status'] ?? 'active',
      locationLat: ((map['locationLat'] ?? 0.0).toDouble() as double).isFinite 
          ? (map['locationLat'] ?? 0.0).toDouble() 
          : 0.0,
      locationLng: ((map['locationLng'] ?? 0.0).toDouble() as double).isFinite 
          ? (map['locationLng'] ?? 0.0).toDouble() 
          : 0.0,
      isPremium: map['isPremium'] ?? false,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
      soldToUserId: map['soldToUserId'],
      soldAt: map['soldAt'] != null ? DateTime.parse(map['soldAt']) : null,
      soldPrice: map['soldPrice']?.toDouble(),
    );
  }
}

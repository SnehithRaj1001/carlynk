class ListingFilter {
  final String? make;
  final String? model;
  final double? minPrice;
  final double? maxPrice;
  final int? minYear;
  final int? maxYear;
  final String? searchQuery;
  final double? radiusKm;
  final double? userLat;
  final double? userLng;

  ListingFilter({
    this.make,
    this.model,
    this.minPrice,
    this.maxPrice,
    this.minYear,
    this.maxYear,
    this.searchQuery,
    this.radiusKm,
    this.userLat,
    this.userLng,
  });

  ListingFilter copyWith({
    String? make,
    String? model,
    double? minPrice,
    double? maxPrice,
    int? minYear,
    int? maxYear,
    String? searchQuery,
    double? radiusKm,
    double? userLat,
    double? userLng,
  }) {
    return ListingFilter(
      make: make ?? this.make,
      model: model ?? this.model,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      minYear: minYear ?? this.minYear,
      maxYear: maxYear ?? this.maxYear,
      searchQuery: searchQuery ?? this.searchQuery,
      radiusKm: radiusKm ?? this.radiusKm,
      userLat: userLat ?? this.userLat,
      userLng: userLng ?? this.userLng,
    );
  }
}

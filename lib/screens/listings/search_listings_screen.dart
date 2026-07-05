import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../models/listing_filter.dart';
import '../../providers/listing_providers.dart';
import '../../widgets/shimmer_loading.dart';
import '../listings/car_details_screen.dart';
import 'map_listings_screen.dart';

class SearchListingsScreen extends ConsumerStatefulWidget {
  const SearchListingsScreen({super.key});

  @override
  ConsumerState<SearchListingsScreen> createState() =>
      _SearchListingsScreenState();
}

class _SearchListingsScreenState extends ConsumerState<SearchListingsScreen> {
  final _makeController = TextEditingController();
  final _modelController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();
  final _searchController = TextEditingController();
  double _radius = 150.0;
  bool _isDistanceFilterEnabled = false;
  bool _isFiltersVisible = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  void _initLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }
  }

  void _updateFilters() {
    final filter = ListingFilter(
      make: _makeController.text,
      model: _modelController.text,
      minPrice: double.tryParse(_minPriceController.text),
      maxPrice: double.tryParse(_maxPriceController.text),
      radiusKm: _isDistanceFilterEnabled ? _radius : null,
      userLat: ref.read(userLocationProvider).value?.latitude,
      userLng: ref.read(userLocationProvider).value?.longitude,
    );
    ref.read(searchFilterProvider.notifier).update(filter);
  }

  void _clearFilters() {
    _makeController.clear();
    _modelController.clear();
    _minPriceController.clear();
    _maxPriceController.clear();
    setState(() {
      _isDistanceFilterEnabled = false;
      _radius = 150.0;
    });
    _updateFilters();
  }

  @override
  void dispose() {
    _makeController.dispose();
    _modelController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _applySearchQuery() {
    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();
    });
  }

  bool _matchesSearchQuery(dynamic listing) {
    if (_searchQuery.isEmpty) return true;

    return listing.make.toString().toLowerCase().contains(_searchQuery) ||
        listing.model.toString().toLowerCase().contains(_searchQuery) ||
        listing.year.toString().contains(_searchQuery);
  }

  @override
  Widget build(BuildContext context) {
    final filteredListingsAsync = ref.watch(filteredListingsProvider);
    final userLocationAsync = ref.watch(userLocationProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'Search',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Theme.of(context).dividerColor, height: 1),
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MapListingsScreen()),
            ),
            icon: const Icon(Icons.map_rounded),
            tooltip: 'Map View',
          ),
          IconButton(
            onPressed: () =>
                setState(() => _isFiltersVisible = !_isFiltersVisible),
            icon: Icon(
              Icons.tune_rounded,
              color: _isFiltersVisible
                  ? const Color(0xFF6C63FF)
                  : Theme.of(context).textTheme.titleMedium?.color,
            ),
            tooltip: 'Toggle Filters',
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              color: Theme.of(context).cardColor,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => _applySearchQuery(),
                      onSubmitted: (_) => _applySearchQuery(),
                      decoration: InputDecoration(
                        hintText: 'Search make, model, or year',
                        hintStyle: TextStyle(
                          color: Theme.of(context).hintColor,
                          fontSize: 14,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Color(0xFF9999AA),
                          size: 20,
                        ),
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Theme.of(context).dividerColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Theme.of(context).dividerColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF6C63FF),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isFiltersVisible)
            SliverToBoxAdapter(
              child: Container(
                color: Theme.of(context).cardColor,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  children: [
                    // Clear filters row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: _clearFilters,
                          icon: const Icon(Icons.clear_all_rounded, size: 18),
                          label: const Text('Clear All'),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFFF4D6D),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Make & Model row
                    Row(
                      children: [
                        Expanded(
                          child: _SearchField(
                            controller: _makeController,
                            hint: 'Make',
                            icon: Icons.branding_watermark_outlined,
                            onChanged: (_) => _updateFilters(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SearchField(
                            controller: _modelController,
                            hint: 'Model',
                            icon: Icons.directions_car_outlined,
                            onChanged: (_) => _updateFilters(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Price row
                    Row(
                      children: [
                        Expanded(
                          child: _SearchField(
                            controller: _minPriceController,
                            hint: 'Min Price ₹',
                            icon: Icons.currency_rupee_rounded,
                            isNumber: true,
                            onChanged: (_) => _updateFilters(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SearchField(
                            controller: _maxPriceController,
                            hint: 'Max Price ₹',
                            icon: null,
                            isNumber: true,
                            onChanged: (_) => _updateFilters(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Nearby toggle
                    _buildNearbyToggle(userLocationAsync),
                  ],
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
          filteredListingsAsync.when(
            data: (listings) {
              final visibleListings = listings
                  .where(_matchesSearchQuery)
                  .toList();

              if (visibleListings.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 60,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No records to display',
                          style: TextStyle(
                            color: Theme.of(context).hintColor,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _SearchResultCard(listing: visibleListings[i]),
                    childCount: visibleListings.length,
                  ),
                ),
              );
            },
            loading: () => SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, _) => const ListingShimmer(),
                  childCount: 5,
                ),
              ),
            ),
            error: (err, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  'Error: $err',
                  style: const TextStyle(color: Color(0xFFFF4D6D)),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _buildNearbyToggle(AsyncValue<Position?> locationAsync) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: _isDistanceFilterEnabled
            ? const Color(0xFF6C63FF).withValues(alpha: 0.06)
            : Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: _isDistanceFilterEnabled
              ? const Color(0xFF6C63FF).withValues(alpha: 0.3)
              : Theme.of(context).dividerColor,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.my_location_rounded,
                size: 18,
                color: _isDistanceFilterEnabled
                    ? const Color(0xFF6C63FF)
                    : const Color(0xFF9999AA),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Nearby Cars',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _isDistanceFilterEnabled
                        ? const Color(0xFF6C63FF)
                        : Theme.of(context).textTheme.titleMedium?.color,
                  ),
                ),
              ),
              Switch.adaptive(
                value: _isDistanceFilterEnabled,
                onChanged: (val) {
                  setState(() => _isDistanceFilterEnabled = val);
                  _updateFilters();
                },
                activeTrackColor: const Color(0xFF6C63FF),
              ),
            ],
          ),
          if (_isDistanceFilterEnabled) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_radius.toInt()} km',
                  style: const TextStyle(
                    color: Color(0xFF6C63FF),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                if (locationAsync.isLoading)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF6C63FF),
                    ),
                  ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: const Color(0xFF6C63FF),
                thumbColor: const Color(0xFF6C63FF),
                inactiveTrackColor: const Color(0xFF6C63FF).withValues(alpha: 0.15),
              ),
              child: Slider(
                value: _radius,
                min: 5,
                max: 1000,
                divisions: 199,
                onChanged: (val) {
                  setState(() => _radius = val);
                  _updateFilters();
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final bool isNumber;
  final ValueChanged<String> onChanged;

  const _SearchField({
    required this.controller,
    required this.hint,
    this.icon,
    this.isNumber = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      onChanged: onChanged,
      style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Theme.of(context).hintColor, fontSize: 14),
        prefixIcon: icon != null
            ? Icon(icon, size: 18, color: const Color(0xFF9999AA))
            : null,
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Theme.of(context).dividerColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Theme.of(context).dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 1.5),
        ),
      ),
    );
  }
}

class _SearchResultCard extends ConsumerWidget {
  final dynamic listing;
  const _SearchResultCard({required this.listing});

  String _formatPrice(double price) {
    if (price >= 100000) return '${(price / 100000).toStringAsFixed(1)}L';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userPos = ref.watch(userLocationProvider).value;
    final imageUrl = listing.images.isEmpty ? null : listing.images.first;

    double? distKm;
    if (userPos != null) {
      distKm =
          Geolocator.distanceBetween(
            userPos.latitude,
            userPos.longitude,
            listing.locationLat,
            listing.locationLng,
          ) /
          1000;
    }

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: listing)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imageUrl == null
                  ? Container(
                      width: 72,
                      height: 72,
                      color: const Color(0xFFF0F0F8),
                      child: const Icon(
                        Icons.directions_car_rounded,
                        color: Color(0xFFCCCCDD),
                        size: 30,
                      ),
                    )
                  : Image.network(
                      imageUrl,
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 72,
                        height: 72,
                        color: const Color(0xFFF0F0F8),
                      ),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${listing.make} ${listing.model}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${listing.year} • ${listing.mileage.toStringAsFixed(0)} km',
                    style: const TextStyle(
                      color: Color(0xFF9999AA),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      ShaderMask(
                        shaderCallback: (b) => const LinearGradient(
                          colors: [Color(0xFF6C63FF), Color(0xFF00BFFF)],
                        ).createShader(b),
                        child: Text(
                          '₹${_formatPrice(listing.price.toDouble())}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      if (distKm != null) ...[
                        const Spacer(),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 12,
                              color: Color(0xFF9999AA),
                            ),
                            Text(
                              '${distKm.toStringAsFixed(1)} km',
                              style: const TextStyle(
                                color: Color(0xFF9999AA),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.surface,
              ),
              child: const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF9999AA),
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

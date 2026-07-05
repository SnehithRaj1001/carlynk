import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../providers/listing_providers.dart';
import '../../widgets/shimmer_loading.dart';
import '../listings/car_details_screen.dart';
import '../../services/notification_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.user});

  final User user;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final double _nearbyRadiusKm = 50.0;
  double? _nearbyLat;
  double? _nearbyLng;
  bool _isDetectingLocation = false;

  @override
  void initState() {
    super.initState();
    _useCurrentLocation();
    NotificationService().initialize(widget.user.uid);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isDetectingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _showMessage('Location permissions are permanently denied.');
        return;
      }

      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null && mounted) {
        setState(() {
          _nearbyLat = lastKnown.latitude;
          _nearbyLng = lastKnown.longitude;
        });
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );

      if (!mounted) return;
      setState(() {
        _nearbyLat = position.latitude;
        _nearbyLng = position.longitude;
      });
    } catch (_) {
      if (_nearbyLat == null || _nearbyLng == null) {
        _showMessage('Unable to fetch current location.');
      }
    } finally {
      if (mounted) setState(() => _isDetectingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final firstName = (widget.user.displayName ?? 'there').split(' ').first;
    final featuredListingsAsync = ref.watch(featuredListingsProvider);
    final recentListingsAsync = ref.watch(recentListingsProvider);
    final listingService = ref.read(listingServiceProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          // Hero App Bar
          SliverAppBar(
            pinned: true,
            backgroundColor: Theme.of(context).cardColor,
            expandedHeight: 140,
            automaticallyImplyLeading: false,
            elevation: 0,
            shadowColor: Colors.black12,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                color: Theme.of(context).cardColor,
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: 'Hello, ',
                                style: TextStyle(color: Theme.of(context).hintColor, fontSize: 14),
                              ),
                              TextSpan(
                                text: '$firstName 👋',
                                style: TextStyle(
                                  color: Theme.of(context).textTheme.titleMedium?.color,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFF6C63FF), Color(0xFF00BFFF)],
                          ).createShader(bounds),
                          child: const Text(
                            'Autonova',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Find your perfect drive.',
                      style: TextStyle(
                        color: Theme.of(context).textTheme.titleMedium?.color,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 24),

                // --- PREMIUM PICKS ---
                _SectionHeader(title: 'Premium Picks', emoji: '⭐'),
                const SizedBox(height: 14),
                featuredListingsAsync.when(
                  data: (listings) => listings.isEmpty
                      ? _emptyState('No premium picks yet.')
                      : SizedBox(
                          height: 220,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: listings.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 14),
                            itemBuilder: (ctx, i) => _FeaturedCard(listing: listings[i]),
                          ),
                        ),
                  loading: () => SizedBox(
                    height: 220,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: 3,
                      itemBuilder: (_, _) => const FeaturedShimmer(),
                    ),
                  ),
                  error: (err, _) => Text('Error: $err', style: const TextStyle(color: Color(0xFFFF4D6D))),
                ),

                const SizedBox(height: 32),

                // --- RECENTLY LISTED ---
                _SectionHeader(title: 'Recently Listed', emoji: '🔥'),
                const SizedBox(height: 14),
                recentListingsAsync.when(
                  data: (listings) => Column(
                    children: listings.take(5).map((l) => _ListingCard(listing: l)).toList(),
                  ),
                  loading: () => Column(children: List.generate(3, (_) => const ListingShimmer())),
                  error: (err, _) => Text('Error: $err', style: const TextStyle(color: Color(0xFFFF4D6D))),
                ),

                const SizedBox(height: 32),

                // --- CARS NEAR YOU ---
                _SectionHeader(title: 'Cars Near You', emoji: '📍'),
                const SizedBox(height: 14),
                if (_nearbyLat == null)
                  _LocationButton(loading: _isDetectingLocation, onTap: _useCurrentLocation)
                else
                  StreamBuilder(
                    stream: listingService.getNearbyListings(_nearbyLat!, _nearbyLng!, _nearbyRadiusKm),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Column(children: List.generate(2, (_) => const ListingShimmer()));
                      }
                      final listings = snapshot.data ?? [];
                      if (listings.isEmpty) return _emptyState('No cars found within 50km.');
                      return Column(children: listings.take(4).map((l) => _ListingCard(listing: l)).toList());
                    },
                  ),

                const SizedBox(height: 60),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(String msg) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(child: Text(msg, style: TextStyle(color: Theme.of(context).hintColor))),
      );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String emoji;
  const _SectionHeader({required this.title, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: Theme.of(context).textTheme.titleMedium?.color,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}

class _LocationButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;
  const _LocationButton({required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF6C63FF).withValues(alpha: 0.25)),
          color: const Color(0xFF6C63FF).withValues(alpha: 0.05),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              loading ? Icons.sync_rounded : Icons.location_on_rounded,
              color: const Color(0xFF6C63FF),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              loading ? 'Detecting location...' : 'Enable Nearby Cars',
              style: const TextStyle(
                color: Color(0xFF6C63FF),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final dynamic listing;
  const _FeaturedCard({required this.listing});

  String _formatPrice(double price) {
    if (price >= 100000) return '${(price / 100000).toStringAsFixed(1)}L';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final img = listing.images.isEmpty ? null : listing.images.first;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: listing)),
      ),
      child: Container(
        width: 260,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.07), blurRadius: 16, offset: const Offset(0, 4)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  img == null
                      ? Container(
                          color: Theme.of(context).colorScheme.surface,
                          child: const Icon(Icons.directions_car_rounded, color: Color(0xFFCCCCDD), size: 40),
                        )
                      : Image.network(img, fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(color: Theme.of(context).colorScheme.surface)),
                  // Gradient overlay at bottom
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black.withValues(alpha: 0.3), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                  // Premium badge
                  Positioned(
                    top: 10, left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFB547), Color(0xFFFF8C00)],
                        ),
                      ),
                      child: const Text(
                        '⭐ Premium',
                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${listing.make} ${listing.model}',
                    style: TextStyle(
                      color: Theme.of(context).textTheme.titleMedium?.color,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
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
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Theme.of(context).colorScheme.surface,
                        ),
                        child: Text(
                          '${listing.year}',
                          style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  final dynamic listing;
  const _ListingCard({required this.listing});

  String _formatPrice(double price) {
    if (price >= 100000) return '${(price / 100000).toStringAsFixed(1)}L';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final img = listing.images.isEmpty ? null : listing.images.first;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: listing)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.05), blurRadius: 12, offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: img == null
                  ? Container(
                      width: 72, height: 72, color: Theme.of(context).colorScheme.surface,
                      child: const Icon(Icons.directions_car_rounded, color: Color(0xFFCCCCDD), size: 30),
                    )
                  : Image.network(img, width: 72, height: 72, fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(width: 72, height: 72, color: Theme.of(context).colorScheme.surface)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${listing.make} ${listing.model}',
                    style: TextStyle(
                      color: Theme.of(context).textTheme.titleMedium?.color,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${listing.year} • ${listing.mileage.toStringAsFixed(0)} km',
                    style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  ShaderMask(
                    shaderCallback: (b) => const LinearGradient(
                      colors: [Color(0xFF6C63FF), Color(0xFF00BFFF)],
                    ).createShader(b),
                    child: Text(
                      '₹${_formatPrice(listing.price.toDouble())}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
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
              child: const Icon(Icons.chevron_right_rounded, color: Color(0xFF9999AA), size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

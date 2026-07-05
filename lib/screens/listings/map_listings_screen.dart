import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../providers/listing_providers.dart';
import '../../models/car_listing_model.dart';
import 'car_details_screen.dart';
import 'package:geolocator/geolocator.dart';

class MapListingsScreen extends ConsumerStatefulWidget {
  const MapListingsScreen({super.key});

  @override
  ConsumerState<MapListingsScreen> createState() => _MapListingsScreenState();
}

class _MapListingsScreenState extends ConsumerState<MapListingsScreen> {
  final MapController _mapController = MapController();
  bool _isLocating = false;

  void _onMarkerTap(CarListingModel listing) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: listing)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listingsAsync = ref.watch(allActiveListingsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'Car Map',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Theme.of(context).dividerColor, height: 1),
        ),
      ),
      body: listingsAsync.when(
        data: (listings) {
          if (listings.isEmpty) {
            return const Center(child: Text('No active listings found.'));
          }

          final markers = listings.map((listing) {
            final imageUrl = listing.images.isNotEmpty
                ? listing.images.first
                : null;

            return Marker(
              width: 50,
              height: 50,
              point: LatLng(listing.locationLat, listing.locationLng),
              child: GestureDetector(
                onTap: () => _onMarkerTap(listing),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF6C63FF),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: imageUrl == null
                        ? const Icon(
                            Icons.directions_car,
                            color: Colors.white,
                            size: 24,
                          )
                        : Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.directions_car,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                  ),
                ),
              ),
            );
          }).toList();

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: const LatLng(
                    20.5937,
                    78.9629,
                  ), // Center on India
                  initialZoom: 5.0,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.autonova',
                  ),
                  MarkerClusterLayerWidget(
                    options: MarkerClusterLayerOptions(
                      maxClusterRadius: 45,
                      size: const Size(40, 40),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(50),
                      markers: markers,
                      builder: (context, markers) {
                        return Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: const Color(0xFF00BFFF),
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00BFFF).withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              markers.length.toString(),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              Positioned(
                bottom: 16,
                right: 16,
                child: FloatingActionButton(
                  onPressed: _isLocating
                      ? null
                      : () async {
                          setState(() => _isLocating = true);
                          try {
                            LocationPermission permission =
                                await Geolocator.checkPermission();
                            if (permission == LocationPermission.denied) {
                              permission = await Geolocator.requestPermission();
                            }

                            if (permission ==
                                LocationPermission.deniedForever) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Location permissions are permanently denied. Please enable them in settings.',
                                    ),
                                  ),
                                );
                              }
                              return;
                            }

                            if (permission == LocationPermission.whileInUse ||
                                permission == LocationPermission.always) {
                              Position? pos;
                              try {
                                pos = await Geolocator.getCurrentPosition(
                                  locationSettings: const LocationSettings(
                                    accuracy: LocationAccuracy.high,
                                    timeLimit: Duration(seconds: 10),
                                  ),
                                );
                              } catch (e) {
                                // Fallback to last known position on timeout or error
                                pos = await Geolocator.getLastKnownPosition();
                              }

                              if (pos != null &&
                                  pos.latitude.isFinite &&
                                  pos.longitude.isFinite) {
                                _mapController.move(
                                  LatLng(pos.latitude, pos.longitude),
                                  14,
                                );
                              } else {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Could not determine a valid location.',
                                      ),
                                    ),
                                  );
                                }
                              }
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Positioning failed: $e'),
                                ),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isLocating = false);
                          }
                        },
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  child: _isLocating
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.my_location_rounded),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: Color(0xFF6C63FF)),
        ),
        error: (error, stack) => Center(
          child: Text(
            'Error: $error',
            style: const TextStyle(color: Color(0xFFFF4D6D)),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapPicker extends StatefulWidget {
  const MapPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.height = 260,
  });

  final LatLng selected;
  final ValueChanged<LatLng> onChanged;
  final double height;

  @override
  State<MapPicker> createState() => _MapPickerState();
}

class _MapPickerState extends State<MapPicker> {
  late final MapController _mapController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  void didUpdateWidget(covariant MapPicker oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Re-center only when the selected point changes externally.
    if (oldWidget.selected.latitude != widget.selected.latitude ||
        oldWidget.selected.longitude != widget.selected.longitude) {
      _mapController.move(widget.selected, _mapController.camera.zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: widget.selected,
          initialZoom: 13,
          onTap: (tapPosition, point) => widget.onChanged(point),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.autonova',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: widget.selected,
                width: 40,
                height: 40,
                child: const Icon(
                  Icons.location_on_rounded,
                  color: Color(0xFF6C63FF),
                  size: 44,
                  shadows: [Shadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))],
                ),
              ),
            ],
          ),
          const SimpleAttributionWidget(
            source: Text('OpenStreetMap contributors'),
          ),
        ],
      ),
    );
  }
}

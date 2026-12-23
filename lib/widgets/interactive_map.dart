import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/trip.dart';

class InteractiveMapWidget extends StatefulWidget {
  final List<LatLng> polylinePoints;
  final LatLng? currentLocation;
  final TripDestination? destination;
  final LatLng? originLocation;
  final bool showControls;
  final double controlsBottom;

  const InteractiveMapWidget({
    Key? key,
    this.polylinePoints = const [],
    this.currentLocation,
    this.destination,
    this.originLocation,
    this.showControls = true,
    this.controlsBottom = 24,
  }) : super(key: key);

  @override
  State<InteractiveMapWidget> createState() => _InteractiveMapWidgetState();
}

class _InteractiveMapWidgetState extends State<InteractiveMapWidget> with SingleTickerProviderStateMixin {
  late final MapController _mapController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _mapController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _centerCurrentLocation() {
    if (widget.currentLocation != null) {
      _mapController.move(widget.currentLocation!, 15.0);
    }
  }

  void _fitRoute() {
    if (widget.polylinePoints.isNotEmpty) {
      final bounds = LatLngBounds.fromPoints(widget.polylinePoints);
      _mapController.fitCamera(CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(40),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Initial center: current location or destination or default Seoul
    LatLng initialCenter = widget.currentLocation ??
        (widget.destination != null ? widget.destination!.toLatLng() : const LatLng(37.5665, 126.9780));

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: 14.0,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'dev.viram.eta_app',
            ),
            // Route polyline
            if (widget.polylinePoints.isNotEmpty)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: widget.polylinePoints,
                    strokeWidth: 5.5,
                    color: const Color(0xFF6C5CE7),
                  ),
                ],
              ),
            // Markers
            MarkerLayer(
              markers: [
                // Origin marker
                if (widget.originLocation != null)
                  Marker(
                    point: widget.originLocation!,
                    width: 32,
                    height: 32,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.grey,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.circle, color: Colors.white, size: 14),
                    ),
                  ),
                // Destination marker
                if (widget.destination != null)
                  Marker(
                    point: widget.destination!.toLatLng(),
                    width: 44,
                    height: 44,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF3D00),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF3D00).withOpacity(0.5),
                                blurRadius: 10,
                                spreadRadius: 2,
                              )
                            ],
                          ),
                          child: const Icon(Icons.flag_rounded, color: Colors.white, size: 20),
                        ),
                      ],
                    ),
                  ),
                // Current vehicle location with pulse effect
                if (widget.currentLocation != null)
                  Marker(
                    point: widget.currentLocation!,
                    width: 60,
                    height: 60,
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 30 + (20 * _pulseController.value),
                              height: 30 + (20 * _pulseController.value),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF00E5FF).withOpacity(1.0 - _pulseController.value),
                              ),
                            ),
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFF00E5FF),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black38,
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.navigation_rounded,
                                color: Colors.black,
                                size: 20,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
          ],
        ),
        // Map overlay controls
        if (widget.showControls)
          Positioned(
            right: 16,
            bottom: widget.controlsBottom,
            child: Column(
              children: [
                if (widget.polylinePoints.isNotEmpty)
                  FloatingActionButton.small(
                    heroTag: 'fit_route',
                    backgroundColor: const Color(0xCC1E1E2C),
                    tooltip: '전체 경로 보기',
                    child: const Icon(Icons.zoom_out_map_rounded, color: Color(0xFF00E5FF)),
                    onPressed: _fitRoute,
                  ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'center_location',
                  backgroundColor: const Color(0xCC1E1E2C),
                  tooltip: '내 위치로',
                  child: const Icon(Icons.my_location_rounded, color: Colors.white),
                  onPressed: _centerCurrentLocation,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

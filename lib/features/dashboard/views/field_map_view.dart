import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/salinity_thresholds.dart';
import '../../../data/models/location_reading.dart';
import '../../map/widgets/map_marker_widget.dart';
import '../widgets/blending_calculator_sheet.dart';

class FieldMapView extends StatefulWidget {
  final List<LocationReading> locations;
  final ValueChanged<LocationReading> onSelectLocation;

  const FieldMapView({
    super.key,
    required this.locations,
    required this.onSelectLocation,
  });

  @override
  State<FieldMapView> createState() => _FieldMapViewState();
}

class _FieldMapViewState extends State<FieldMapView>
    with AutomaticKeepAliveClientMixin {
  late final MapController _mapController;
  bool _showSalinityZones = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  void didUpdateWidget(FieldMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.locations.isNotEmpty &&
        (oldWidget.locations.isEmpty ||
            widget.locations.first.id != oldWidget.locations.first.id)) {
      // Newest location added or updated: center smoothly on it
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final first = widget.locations.first;
          _mapController.move(
            LatLng(first.latitude, first.longitude),
            11.5,
          );
        }
      });
    }
  }

  void _fitAllLocations() {
    if (widget.locations.isEmpty) return;
    if (widget.locations.length == 1) {
      final first = widget.locations.first;
      _mapController.move(LatLng(first.latitude, first.longitude), 12.0);
      return;
    }
    final points = widget.locations
        .map((e) => LatLng(e.latitude, e.longitude))
        .toList();
    final bounds = LatLngBounds.fromPoints(points);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 80),
        maxZoom: 14.0,
      ),
    );
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final initialCenter = widget.locations.isNotEmpty
        ? LatLng(widget.locations.first.latitude, widget.locations.first.longitude)
        : const LatLng(26.5, 68.5);

    return Stack(
      children: [
        // Full Interactive OpenStreetMap
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: widget.locations.isNotEmpty ? 9.5 : 7.5,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.antigravity.groundsense',
              maxZoom: 19,
              keepBuffer: 4,
              panBuffer: 2,
            ),

            // Level 2 GIS: Translucent Salinity Dispersion Heat Zones (Chat 4)
            if (_showSalinityZones)
              CircleLayer(
                circles: widget.locations.map((loc) {
                  final Color fillColor;
                  final Color borderColor;
                  switch (loc.status) {
                    case SalinityStatus.suitable:
                      fillColor = const Color(0x2210B981);
                      borderColor = const Color(0x5510B981);
                      break;
                    case SalinityStatus.marginal:
                      fillColor = const Color(0x28F59E0B);
                      borderColor = const Color(0x66F59E0B);
                      break;
                    case SalinityStatus.unsuitable:
                      fillColor = const Color(0x32EF4444);
                      borderColor = const Color(0x77EF4444);
                      break;
                  }
                  return CircleMarker(
                    point: LatLng(loc.latitude, loc.longitude),
                    color: fillColor,
                    borderColor: borderColor,
                    borderStrokeWidth: 1.2,
                    radius: SalinityThresholds.gisSalinityZoneRadiusMeters,
                    useRadiusInMeter: true,
                  );
                }).toList(growable: false),
              ),

            // Level 1: Color-coded site markers
            MarkerLayer(
              markers: widget.locations
                  .map(
                    (loc) => Marker(
                      point: LatLng(loc.latitude, loc.longitude),
                      width: 42,
                      height: 42,
                      child: GestureDetector(
                        onTap: () => widget.onSelectLocation(loc),
                        child: MapMarkerWidget(status: loc.status),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ),

        // Floating Header Banner
        Positioned(
          top: 16,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cardBorderLight),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.map_rounded,
                  color: AppColors.brandTeal,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Live Sensor Map',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                      Text(
                        '${widget.locations.length} water monitoring sites',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppColors.brandMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                // Toggle Salinity Zones button
                InkWell(
                  onTap: () {
                    setState(() => _showSalinityZones = !_showSalinityZones);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _showSalinityZones
                          ? const Color(0xFFECFDF5)
                          : AppColors.brandSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _showSalinityZones
                            ? AppColors.brandTeal.withAlpha(100)
                            : AppColors.brandBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.blur_on_rounded,
                          size: 14,
                          color: _showSalinityZones
                              ? AppColors.brandTeal
                              : AppColors.brandMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'GIS Zones',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _showSalinityZones
                                ? AppColors.brandTeal
                                : AppColors.brandMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // FAB Actions on left: Recenter & Blending Tool
        Positioned(
          bottom: 96,
          left: 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.locations.isNotEmpty) ...[
                FloatingActionButton.small(
                  heroTag: 'map_recenter_fab',
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.brandTeal,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.cardBorderLight),
                  ),
                  onPressed: _fitAllLocations,
                  tooltip: 'Center on all sites',
                  child: const Icon(Icons.my_location_rounded, size: 20),
                ),
                const SizedBox(height: 8),
              ],
              FloatingActionButton.small(
                heroTag: 'map_blending_fab',
                backgroundColor: Colors.white,
                foregroundColor: AppColors.brandTeal,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: AppColors.cardBorderLight),
                ),
                onPressed: () => BlendingCalculatorSheet.show(context),
                tooltip: 'Open Blending Calculator',
                child: const Icon(Icons.blender_rounded, size: 20),
              ),
            ],
          ),
        ),

        // Floating Map Legend in bottom-right
        Positioned(
          bottom: 96,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorderLight),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _MapLegendDot(
                  color: AppColors.suitable,
                  label: AppStrings.statusSuitable,
                ),
                SizedBox(height: 6),
                _MapLegendDot(
                  color: AppColors.marginal,
                  label: AppStrings.statusMarginal,
                ),
                SizedBox(height: 6),
                _MapLegendDot(
                  color: AppColors.unsuitable,
                  label: AppStrings.statusUnsuitable,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MapLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _MapLegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.brandDark,
          ),
        ),
      ],
    );
  }
}

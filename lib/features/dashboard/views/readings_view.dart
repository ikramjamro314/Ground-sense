import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/filter_chip_button.dart';
import '../../../data/models/location_reading.dart';
import '../../samples/widgets/pending_upload_indicator.dart';
import '../widgets/location_list_tile.dart';

class ReadingsView extends StatefulWidget {
  final List<LocationReading> locations;
  final ValueChanged<LocationReading> onSelectLocation;

  const ReadingsView({
    super.key,
    required this.locations,
    required this.onSelectLocation,
  });

  @override
  State<ReadingsView> createState() => _ReadingsViewState();
}

class _ReadingsViewState extends State<ReadingsView> {
  String _searchQuery = '';
  SalinityStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final filteredLocations = widget.locations.where((loc) {
      final matchesSearch =
          loc.name.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesStatus =
          _statusFilter == null || loc.status == _statusFilter;
      return matchesSearch && matchesStatus;
    }).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title and Pending Upload Indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tested Water Sites',
                        style: GoogleFonts.inter(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.locations.length} total monitored groundwater locations',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.brandMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4, left: 8),
                  child: PendingUploadIndicator(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Search Bar
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorderLight),
              ),
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Search sites or regions...',
                  hintStyle: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.brandLightMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.brandMuted,
                    size: 20,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Status Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChipButton(
                    label: 'All (${widget.locations.length})',
                    isSelected: _statusFilter == null,
                    onTap: () => setState(() => _statusFilter = null),
                  ),
                  const SizedBox(width: 8),
                  FilterChipButton(
                    label:
                        'Suitable (${widget.locations.where((l) => l.status == SalinityStatus.suitable).length})',
                    isSelected: _statusFilter == SalinityStatus.suitable,
                    selectedColor: AppColors.suitable,
                    onTap: () => setState(
                      () => _statusFilter = SalinityStatus.suitable,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilterChipButton(
                    label:
                        'Marginal (${widget.locations.where((l) => l.status == SalinityStatus.marginal).length})',
                    isSelected: _statusFilter == SalinityStatus.marginal,
                    selectedColor: AppColors.marginal,
                    onTap: () => setState(
                      () => _statusFilter = SalinityStatus.marginal,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilterChipButton(
                    label:
                        'Unsuitable (${widget.locations.where((l) => l.status == SalinityStatus.unsuitable).length})',
                    isSelected: _statusFilter == SalinityStatus.unsuitable,
                    selectedColor: AppColors.unsuitable,
                    onTap: () => setState(
                      () => _statusFilter = SalinityStatus.unsuitable,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // List of Locations
            Expanded(
              child: filteredLocations.isEmpty
                  ? Center(
                      child: Text(
                        'No water sites match your criteria.',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppColors.brandLightMuted,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: filteredLocations.length,
                      itemBuilder: (context, index) {
                        final loc = filteredLocations[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            onTap: () => widget.onSelectLocation(loc),
                            borderRadius: BorderRadius.circular(16),
                            child: LocationListTile(location: loc),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

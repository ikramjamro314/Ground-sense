import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/providers/connectivity_provider.dart';
import '../../../data/models/location_reading.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../auth/providers/auth_providers.dart';

import '../viewmodels/dashboard_viewmodel.dart';
import '../views/criteria_view.dart';
import '../views/field_map_view.dart';
import '../views/operator_profile_view.dart';
import '../views/overview_view.dart';
import '../views/readings_view.dart';
import '../widgets/ground_sense_bottom_bar.dart';
import '../widgets/location_detail_sheet.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const DashboardScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  late int _currentTabIndex;
  late final Set<int> _activatedTabs;

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTab;
    _activatedTabs = {widget.initialTab};
  }

  void _handleTabSelected(int index, bool isOperator) {
    final maxTab = isOperator ? 4 : 3;
    final clampedIndex = index > maxTab ? 0 : index;
    if (_currentTabIndex != clampedIndex || !_activatedTabs.contains(clampedIndex)) {
      setState(() {
        _currentTabIndex = clampedIndex;
        _activatedTabs.add(clampedIndex);
      });
    }
  }

  void _showLocationDetails(LocationReading loc) {
    LocationDetailSheet.show(
      context,
      location: loc,
      onViewOnMap: () {
        _handleTabSelected(1, ref.read(isOperatorProvider));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(dashboardViewModelProvider);
    final vm = ref.read(dashboardViewModelProvider.notifier);
    final isOperator = ref.watch(isOperatorProvider);
    final isOnline = ref.watch(isOnlineStreamProvider).value ?? true;

    // Safeguard index if switching from operator to viewer
    final maxTab = isOperator ? 4 : 3;
    final activeTab = _currentTabIndex > maxTab ? 0 : _currentTabIndex;

    // Retain mounted dashboard once loaded to avoid flickering loading spinner
    final Widget bodyContent;
    if (asyncState.hasValue) {
      final state = asyncState.value!;
      bodyContent = Column(
        children: [
          if (!isOnline)
            _OfflineStatusBanner(
              hasCachedData: state.locations.isNotEmpty,
              onRetry: vm.refresh,
            ),
          Expanded(
            child: Stack(
              children: [
                // Persistent indexed stack with lazy tab loading for smooth 60fps start
                IndexedStack(
                  index: activeTab,
                  children: [
                    // Tab 0: Home / Overview (always loaded)
                    OverviewView(
                      state: state,
                      onRefresh: vm.refresh,
                      onNavigateToTab: (i) => _handleTabSelected(i, isOperator),
                      onSelectLocation: _showLocationDetails,
                      isOperator: isOperator,
                    ),

                    // Tab 1: Live Interactive Field Map (loaded when activated)
                    _activatedTabs.contains(1)
                        ? FieldMapView(
                            locations: state.locations,
                            onSelectLocation: _showLocationDetails,
                          )
                        : const SizedBox.shrink(),

                    // Tab 2: Readings & Search (loaded when activated)
                    _activatedTabs.contains(2)
                        ? ReadingsView(
                            locations: state.locations,
                            onSelectLocation: _showLocationDetails,
                          )
                        : const SizedBox.shrink(),

                    // Tab 3: Salinity Standards & Criteria (loaded when activated)
                    _activatedTabs.contains(3)
                        ? const CriteriaView()
                        : const SizedBox.shrink(),

                    // Tab 4: Operator Account & Tools (Only for Operator)
                    if (isOperator)
                      _activatedTabs.contains(4)
                          ? OperatorProfileView(
                              onSyncCache: vm.refresh,
                            )
                          : const SizedBox.shrink(),
                  ],
                ),

                // Single Persistent Floating Bottom Navigation Bar
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: GroundSenseBottomBar(
                    currentIndex: activeTab,
                    items: isOperator
                        ? GroundSenseBottomBar.operatorItems
                        : GroundSenseBottomBar.viewerItems,
                    onTap: (i) => _handleTabSelected(i, isOperator),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (asyncState.hasError) {
      bodyContent = _ErrorBody(onRetry: vm.refresh);
    } else {
      bodyContent = const LoadingIndicator();
    }

    return AppScaffold(
      body: bodyContent,
    );
  }
}

class _ErrorBody extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorBody({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Failed to load sensor telemetry.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandTeal,
            ),
            onPressed: onRetry,
            child: const Text(AppStrings.retry),
          ),
        ],
      ),
    );
  }
}

class _OfflineStatusBanner extends StatelessWidget {
  final bool hasCachedData;
  final VoidCallback onRetry;

  const _OfflineStatusBanner({
    required this.hasCachedData,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFFEF3C7),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SafeArea(
        top: true,
        bottom: false,
        child: Row(
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 16,
              color: Color(0xFFD97706),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasCachedData
                    ? 'Offline Mode • Showing cached field data'
                    : 'Offline • Connect to internet to load initial data',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF92400E),
                ),
              ),
            ),
            InkWell(
              onTap: onRetry,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 14,
                      color: Color(0xFF92400E),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Retry',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF92400E),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

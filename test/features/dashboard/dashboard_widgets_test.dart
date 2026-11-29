import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groundsense/app/theme.dart';
import 'package:groundsense/data/models/location_reading.dart';
import 'package:groundsense/features/dashboard/views/criteria_view.dart';
import 'package:groundsense/features/dashboard/views/operator_profile_view.dart';
import 'package:groundsense/features/dashboard/views/readings_view.dart';
import 'package:groundsense/features/dashboard/widgets/field_weather_telemetry_card.dart';
import 'package:groundsense/features/dashboard/widgets/ground_sense_bottom_bar.dart';
import 'package:groundsense/features/dashboard/widgets/location_detail_sheet.dart';
import 'package:groundsense/features/dashboard/widgets/location_list_tile.dart';
import 'package:groundsense/features/dashboard/widgets/top_home_header.dart';
import 'package:groundsense/features/dashboard/widgets/tubewell_field_card.dart';
import 'package:groundsense/features/dashboard/widgets/water_health_gauge_card.dart';
import 'package:groundsense/features/dashboard/viewmodels/dashboard_viewmodel.dart';

void main() {
  final sampleLocations = [
    LocationReading(
      id: '1',
      name: 'Tube-Well — Kotri North',
      latitude: 25.37,
      longitude: 68.31,
      ecValue: 0.92,
      phValue: 7.1,
      temperature: 26.0,
      testedAt: DateTime(2025, 6, 1),
      status: SalinityStatus.suitable,
    ),
    LocationReading(
      id: '2',
      name: 'Tube-Well — Jamshoro',
      latitude: 25.43,
      longitude: 68.28,
      ecValue: 3.42,
      phValue: 8.9,
      temperature: 29.0,
      testedAt: DateTime(2025, 6, 3),
      status: SalinityStatus.unsuitable,
    ),
  ];

  Widget buildTestable(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: child),
      ),
    );
  }

  group('GroundSenseBottomBar Tests', () {
    testWidgets('renders all items and handles tap', (tester) async {
      int tappedIndex = -1;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: GroundSenseBottomBar(
              currentIndex: 0,
              onTap: (i) => tappedIndex = i,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GroundSenseBottomBar), findsOneWidget);
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
      expect(find.byIcon(Icons.location_on_outlined), findsOneWidget);
      expect(find.byIcon(Icons.water_drop_outlined), findsOneWidget);
      expect(find.byIcon(Icons.tune_outlined), findsOneWidget);
      expect(find.byIcon(Icons.menu_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.location_on_outlined));
      expect(tappedIndex, 1);
    });
  });

  group('FieldWeatherTelemetryCard Tests', () {
    testWidgets('renders computed averages and metrics', (tester) async {
      await tester.pumpWidget(
        buildTestable(
          FieldWeatherTelemetryCard(locations: sampleLocations),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Current Region'), findsOneWidget);
      expect(find.text('Avg TDS'), findsOneWidget);
      expect(find.text('Avg pH'), findsOneWidget);
      expect(find.text('Suitable'), findsOneWidget);
      expect(find.text('2 Sites'), findsOneWidget);
    });
  });

  group('TubewellFieldCard Tests', () {
    testWidgets('renders tubewell info and status', (tester) async {
      await tester.pumpWidget(
        buildTestable(
          TubewellFieldCard(location: sampleLocations.first),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kotri North'), findsOneWidget);
      expect(find.text('Suitable'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    });
  });

  group('WaterHealthGaugeCard Tests', () {
    testWidgets('renders gauge breakdown stats', (tester) async {
      final state = DashboardState(
        locations: sampleLocations,
        totalCount: 2,
        suitableCount: 1,
        marginalCount: 0,
        unsuitableCount: 1,
      );

      await tester.pumpWidget(
        buildTestable(WaterHealthGaugeCard(state: state)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Salinity Health Index'), findsOneWidget);
      expect(find.text('50% Safe'), findsOneWidget);
      expect(find.text('1 Suitable'), findsOneWidget);
      expect(find.text('1 Unsuitable'), findsOneWidget);
    });
  });

  group('TopHomeHeader Tests', () {
    testWidgets('renders viewer header (without OP avatar)', (tester) async {
      await tester.pumpWidget(
        buildTestable(const TopHomeHeader(isOperator: false)),
      );
      await tester.pumpAndSettle();

      expect(find.text('GroundSense'), findsOneWidget);
      expect(find.text('Groundwater Quality Monitor'), findsOneWidget);
      expect(find.text('OP'), findsNothing);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
    });

    testWidgets('renders operator header (with OP avatar)', (tester) async {
      await tester.pumpWidget(
        buildTestable(const TopHomeHeader(isOperator: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('GroundSense'), findsOneWidget);
      expect(find.text('Groundwater Quality Monitor'), findsOneWidget);
      expect(find.text('OP'), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
    });
  });

  group('LocationListTile Tests', () {
    testWidgets('renders tile with Pending badge when isPendingSync is true',
        (tester) async {
      final pendingLocation = LocationReading(
        id: 'pending-1',
        name: 'Field Site Alpha',
        latitude: 25.37,
        longitude: 68.31,
        ecValue: 1.25,
        phValue: 7.2,
        temperature: 24.0,
        testedAt: DateTime.now(),
        status: SalinityStatus.suitable,
        isPendingSync: true,
      );

      await tester.pumpWidget(
        buildTestable(LocationListTile(location: pendingLocation)),
      );

      expect(find.text('Field Site Alpha'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
    });

    testWidgets('does not render Pending badge when isPendingSync is false',
        (tester) async {
      final syncedLocation = LocationReading(
        id: 'synced-1',
        name: 'Field Site Beta',
        latitude: 25.37,
        longitude: 68.31,
        ecValue: 1.25,
        phValue: 7.2,
        temperature: 24.0,
        testedAt: DateTime.now(),
        status: SalinityStatus.suitable,
        isPendingSync: false,
      );

      await tester.pumpWidget(
        buildTestable(LocationListTile(location: syncedLocation)),
      );

      expect(find.text('Field Site Beta'), findsOneWidget);
      expect(find.text('Pending'), findsNothing);
    });
  });

  group('LocationDetailSheet Tests', () {
    testWidgets('renders location details correctly', (tester) async {
      await tester.pumpWidget(
        buildTestable(
          LocationDetailSheet(
            location: sampleLocations.first,
            onViewOnMap: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tube-Well — Kotri North'), findsOneWidget);
      expect(find.text('460 ppm'), findsOneWidget);
      expect(find.text('7.1'), findsOneWidget);
      expect(find.text('26.0°C'), findsOneWidget);
      expect(find.text('View on Interactive Map'), findsOneWidget);
    });
  });

  group('ReadingsView Tests', () {
    testWidgets('renders list and filter chips', (tester) async {
      await tester.pumpWidget(
        buildTestable(
          ReadingsView(
            locations: sampleLocations,
            onSelectLocation: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tested Water Sites'), findsOneWidget);
      expect(find.text('All (2)'), findsOneWidget);
      expect(find.text('Suitable (1)'), findsOneWidget);
      expect(find.text('Unsuitable (1)'), findsOneWidget);
    });
  });

  group('CriteriaView Tests', () {
    testWidgets('renders criteria guidelines', (tester) async {
      await tester.pumpWidget(buildTestable(const CriteriaView()));
      await tester.pumpAndSettle();

      expect(find.text('Water Quality Standards'), findsOneWidget);
      expect(find.text('Suitable Water'), findsOneWidget);
      expect(find.text('Marginal Water'), findsOneWidget);
    });
  });

  group('OperatorProfileView Tests', () {
    testWidgets('renders operator info and tools', (tester) async {
      await tester.pumpWidget(
        buildTestable(OperatorProfileView(onSyncCache: () {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('Operator Account'), findsOneWidget);
      expect(find.text('Project Field Operator'), findsOneWidget);
      expect(find.text('Sync IoT Sensor Cache'), findsOneWidget);
      expect(find.text('Log out as operator'), findsOneWidget);
    });
  });
}

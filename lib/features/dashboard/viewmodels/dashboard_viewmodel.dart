import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/utils/salinity_classifier.dart';
import '../../../data/models/location_reading.dart';
import '../../../data/repositories/water_quality_repository.dart';
import '../../samples/models/ground_sample.dart';
import '../../samples/providers/sample_providers.dart';

part 'dashboard_viewmodel.g.dart';

class DashboardState {
  final List<LocationReading> locations;
  final int totalCount;
  final int suitableCount;
  final int marginalCount;
  final int unsuitableCount;

  const DashboardState({
    required this.locations,
    required this.totalCount,
    required this.suitableCount,
    required this.marginalCount,
    required this.unsuitableCount,
  });
}

@riverpod
class DashboardViewModel extends _$DashboardViewModel {
  @override
  FutureOr<DashboardState> build() async {
    final repo = ref.read(waterQualityRepositoryProvider);
    // On dashboard startup, query latest cloud telemetry if online,
    // gracefully falling back to SQLite cache if offline
    final baseLocations = await repo.getAllLocations(forceRefresh: true);

    // 1. ESP32 Outgoing Upload Queue (Strictly pending/failed/syncing local samples)
    // Pending samples taken on hardware in the field are kept distinct from verified Firebase data.
    final sampleQueue = ref.watch(sampleQueueStreamProvider).value ?? [];
    final pendingQueue = sampleQueue.where((s) =>
        s.status == SampleSyncStatus.pending ||
        s.status == SampleSyncStatus.syncing ||
        s.status == SampleSyncStatus.failed).toList();

    final pendingSiteReadings = pendingQueue.map((s) {
      final ec = s.tds != null ? (s.tds! / 500.0) : 1.35;
      return LocationReading(
        id: s.id,
        name: '${s.siteName ?? "Field Node"} (${s.deviceId})',
        latitude: s.lat,
        longitude: s.lng,
        ecValue: ec,
        phValue: s.ph,
        temperature: s.temp ?? 25.0,
        tdsValue: s.tds,
        testedAt: s.createdAt,
        status: classifyReading(ec, s.ph, tds: s.tds, temp: s.temp),
        isPendingSync: true, // Distinctly marked as local pending sample waiting to upload
      );
    }).toList();

    // 2. Combine Pending Queue with Verified Remote/Cached Telemetry
    // Newly recorded un-synced readings appear right at the top with a Pending Sync badge.
    // Authoritative readings fetched from Firebase (or loaded from SQLite cache) follow.
    final seenIds = <String>{};
    final allLocations = <LocationReading>[];

    for (final r in pendingSiteReadings) {
      if (seenIds.add(r.id)) {
        allLocations.add(r);
      }
    }
    for (final r in baseLocations) {
      if (seenIds.add(r.id)) {
        allLocations.add(r);
      }
    }

    // Always sort descending by testedAt: latest samples stay at the very top
    allLocations.sort((a, b) => b.testedAt.compareTo(a.testedAt));

    return DashboardState(
      locations: allLocations,
      totalCount: allLocations.length,
      suitableCount: allLocations
          .where((l) => l.status == SalinityStatus.suitable)
          .length,
      marginalCount: allLocations
          .where((l) => l.status == SalinityStatus.marginal)
          .length,
      unsuitableCount: allLocations
          .where((l) => l.status == SalinityStatus.unsuitable)
          .length,
    );
  }

  Future<void> refresh() async {
    await ref.read(waterQualityRepositoryProvider).refreshCache();
    ref.invalidateSelf();
  }
}

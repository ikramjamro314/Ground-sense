import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/samples/data/sources/firebase_sample_data_source.dart';
import '../../features/samples/data/sources/local_sample_db.dart';
import '../../features/samples/providers/sample_providers.dart';
import '../models/location_reading.dart';

abstract class IWaterQualityRepository {
  Future<List<LocationReading>> getAllLocations({bool forceRefresh = false});
  Future<LocationReading?> getLocationById(String id);
  Future<void> refreshCache();
}

class WaterQualityRepository implements IWaterQualityRepository {
  final LocalSampleDatabase _localDb;
  final FirebaseSampleDataSource _remoteSource;
  final Connectivity _connectivity;

  WaterQualityRepository({
    required LocalSampleDatabase localDb,
    required FirebaseSampleDataSource remoteSource,
    Connectivity? connectivity,
  })  : _localDb = localDb,
        _remoteSource = remoteSource,
        _connectivity = connectivity ?? Connectivity();

  bool _isLegacyMock(LocationReading loc) {
    final idNum = int.tryParse(loc.id);
    if (idNum != null && idNum >= 1 && idNum <= 11) return true;
    if (loc.name.startsWith('Water Site — Kotri') ||
        loc.name.startsWith('Water Site — Hyderabad') ||
        loc.name.startsWith('Water Site — Jamshoro')) {
      return true;
    }
    return false;
  }

  @override
  Future<List<LocationReading>> getAllLocations({bool forceRefresh = false}) async {
    // 1. Check local SQLite cache first (super-fast, zero network delay)
    if (!forceRefresh) {
      final cached = await _localDb.getCachedLocations();
      final realCached = cached.where((e) => !_isLegacyMock(e)).toList();
      // Purge any legacy mock locations left in SQLite cache
      if (cached.length != realCached.length) {
        await _localDb.saveCachedLocations(realCached);
      }
      if (realCached.isNotEmpty) {
        // Trigger a background cloud sync so new database records are pulled seamlessly
        _syncRemoteInBackground();
        return realCached.map((e) => e.recomputeStatus()).toList(growable: false);
      }
    }

    // 2. Check connectivity
    bool isOnline = false;
    try {
      final results = await _connectivity.checkConnectivity();
      isOnline = results.any((r) =>
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet);
    } catch (_) {}

    // 3. When online, fetch real telemetry from Firebase Realtime Database
    if (isOnline) {
      try {
        final remote = await _remoteSource.fetchRemoteSamples();
        final realRemote = remote.where((e) => !_isLegacyMock(e)).toList();
        if (realRemote.isNotEmpty) {
          final recomputed = realRemote.map((e) => e.recomputeStatus()).toList();
          await _localDb.saveCachedLocations(recomputed);
          // ignore: avoid_print
          print('✅ [WaterQualityRepository] Refreshed ${recomputed.length} remote locations from cloud.');
          return recomputed;
        }
      } catch (e) {
        // ignore: avoid_print
        print('❌ [WaterQualityRepository] Remote fetch failed: $e');
      }
    }

    // 4. Return whatever real cached data exists in SQLite (zero hardcoded mock data)
    final cached = await _localDb.getCachedLocations();
    final realCached = cached.where((e) => !_isLegacyMock(e)).toList();
    if (realCached.isNotEmpty) {
      return realCached.map((e) => e.recomputeStatus()).toList(growable: false);
    }

    return const [];
  }

  @override
  Future<LocationReading?> getLocationById(String id) async {
    final all = await getAllLocations();
    for (final loc in all) {
      if (loc.id == id) return loc;
    }
    return null;
  }

  @override
  Future<void> refreshCache() async {
    await getAllLocations(forceRefresh: true);
  }

  void _syncRemoteInBackground() {
    _connectivity.checkConnectivity().then((results) {
      final isOnline = results.any((r) =>
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet);
      if (isOnline) {
        _remoteSource.fetchRemoteSamples().then((remote) {
          final realRemote = remote.where((e) => !_isLegacyMock(e)).toList();
          if (realRemote.isNotEmpty) {
            final recomputed = realRemote.map((e) => e.recomputeStatus()).toList();
            _localDb.saveCachedLocations(recomputed);
          }
        }).catchError((_) {});
      }
    }).catchError((_) {});
  }
}

final waterQualityRepositoryProvider = Provider<IWaterQualityRepository>(
  (ref) => WaterQualityRepository(
    localDb: ref.watch(localSampleDbProvider),
    remoteSource: ref.watch(firebaseSampleDataSourceProvider),
  ),
);

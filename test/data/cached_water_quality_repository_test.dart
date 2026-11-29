import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groundsense/data/models/location_reading.dart';
import 'package:groundsense/data/repositories/water_quality_repository.dart';
import 'package:groundsense/features/samples/data/sources/firebase_sample_data_source.dart';
import 'package:groundsense/features/samples/data/sources/local_sample_db.dart';

class FakeConnectivity implements Connectivity {
  bool isOnline;
  final _controller = StreamController<List<ConnectivityResult>>.broadcast();

  FakeConnectivity({this.isOnline = true});

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async {
    return isOnline ? [ConnectivityResult.wifi] : [ConnectivityResult.none];
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _controller.stream;
}

void main() {
  group('Local Sample DB Caching Tests', () {
    late InMemorySampleDatabase localDb;

    setUp(() {
      localDb = InMemorySampleDatabase();
    });

    test('saveCachedLocations and getCachedLocations roundtrip', () async {
      final loc = LocationReading(
        id: 'LOC-001',
        name: 'Indus Basin Field Node',
        latitude: 25.37,
        longitude: 68.31,
        ecValue: 1.2,
        phValue: 7.2,
        temperature: 24.5,
        tdsValue: 600,
        testedAt: DateTime.now(),
        status: SalinityStatus.suitable,
      );

      await localDb.saveCachedLocations([loc]);
      final cached = await localDb.getCachedLocations();

      expect(cached.length, 1);
      expect(cached.first.id, 'LOC-001');
      expect(cached.first.name, 'Indus Basin Field Node');
      expect(cached.first.ecValue, 1.2);
    });

    test('clearCachedLocations wipes local cache', () async {
      final loc = LocationReading(
        id: 'LOC-001',
        name: 'Node 1',
        latitude: 25.0,
        longitude: 68.0,
        ecValue: 1.0,
        phValue: 7.0,
        temperature: 25.0,
        testedAt: DateTime.now(),
        status: SalinityStatus.suitable,
      );

      await localDb.saveCachedLocations([loc]);
      expect((await localDb.getCachedLocations()).length, 1);

      await localDb.clearCachedLocations();
      expect((await localDb.getCachedLocations()).length, 0);
    });
  });

  group('WaterQualityRepository Cache & Remote Sync Tests', () {
    late InMemorySampleDatabase localDb;
    late FakeFirebaseSampleDataSource fakeRemote;
    late FakeConnectivity fakeConnectivity;
    late WaterQualityRepository repository;

    setUp(() {
      localDb = InMemorySampleDatabase();
      fakeRemote = FakeFirebaseSampleDataSource();
      fakeConnectivity = FakeConnectivity(isOnline: true);

      repository = WaterQualityRepository(
        localDb: localDb,
        remoteSource: fakeRemote,
        connectivity: fakeConnectivity,
      );
    });

    test('first launch with remote data saves remote locations to cache', () async {
      final remoteLoc = LocationReading(
        id: 'REMOTE-01',
        name: 'Firebase Live Tube-Well',
        latitude: 26.1,
        longitude: 68.4,
        ecValue: 1.4,
        phValue: 7.1,
        temperature: 26.0,
        tdsValue: 700,
        testedAt: DateTime.now(),
        status: SalinityStatus.suitable,
      );
      fakeRemote.remoteLocations.add(remoteLoc);

      // Cache starts empty
      expect((await localDb.getCachedLocations()).isEmpty, true);

      // Call repository
      final result = await repository.getAllLocations();

      expect(result.any((r) => r.id == 'REMOTE-01'), true);

      // Verify it was saved to SQLite cache
      final cached = await localDb.getCachedLocations();
      expect(cached.any((r) => r.id == 'REMOTE-01'), true);
    });

    test('subsequent launches read directly from cache without hitting remote', () async {
      final cachedLoc = LocationReading(
        id: 'CACHED-01',
        name: 'Locally Cached Tube-Well',
        latitude: 25.5,
        longitude: 68.2,
        ecValue: 1.1,
        phValue: 7.3,
        temperature: 24.0,
        testedAt: DateTime.now(),
        status: SalinityStatus.suitable,
      );
      await localDb.saveCachedLocations([cachedLoc]);

      // Make remote throw to prove network is NOT hit
      fakeRemote.shouldThrow = true;

      final result = await repository.getAllLocations();

      expect(result.length, 1);
      expect(result.first.id, 'CACHED-01');
      expect(result.first.name, 'Locally Cached Tube-Well');
    });

    test('offline launch returns cached data seamlessly', () async {
      final cachedLoc = LocationReading(
        id: 'OFFLINE-01',
        name: 'Offline Cached Station',
        latitude: 25.5,
        longitude: 68.2,
        ecValue: 1.1,
        phValue: 7.3,
        temperature: 24.0,
        testedAt: DateTime.now(),
        status: SalinityStatus.suitable,
      );
      await localDb.saveCachedLocations([cachedLoc]);
      fakeConnectivity.isOnline = false;

      final result = await repository.getAllLocations();
      expect(result.length, 1);
      expect(result.first.id, 'OFFLINE-01');
    });

    test('forceRefresh fetches fresh remote and updates cache', () async {
      final oldCached = LocationReading(
        id: 'OLD-01',
        name: 'Old Cached Station',
        latitude: 25.0,
        longitude: 68.0,
        ecValue: 1.0,
        phValue: 7.0,
        temperature: 25.0,
        testedAt: DateTime.now().subtract(const Duration(days: 1)),
        status: SalinityStatus.suitable,
      );
      await localDb.saveCachedLocations([oldCached]);

      final newRemote = LocationReading(
        id: 'NEW-01',
        name: 'New Remote Station',
        latitude: 25.1,
        longitude: 68.1,
        ecValue: 1.5,
        phValue: 7.5,
        temperature: 25.5,
        testedAt: DateTime.now(),
        status: SalinityStatus.suitable,
      );
      fakeRemote.remoteLocations.add(newRemote);

      // Force refresh
      final result = await repository.getAllLocations(forceRefresh: true);

      expect(result.any((r) => r.id == 'NEW-01'), true);
      expect((await localDb.getCachedLocations()).any((r) => r.id == 'NEW-01'), true);
    });
  });
}

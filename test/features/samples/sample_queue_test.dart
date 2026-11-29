import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groundsense/app/theme.dart';
import 'package:groundsense/features/ble/models/esp32_sensor_data.dart';
import 'package:groundsense/features/samples/data/repositories/sample_sync_repository.dart';
import 'package:groundsense/features/samples/data/sources/firebase_sample_data_source.dart';
import 'package:groundsense/features/samples/data/sources/local_sample_db.dart';
import 'package:groundsense/features/samples/models/ground_sample.dart';
import 'package:groundsense/features/samples/providers/sample_providers.dart';
import 'package:groundsense/features/samples/screens/sample_preview_screen.dart';
import 'package:groundsense/features/samples/widgets/pending_upload_indicator.dart';
import 'package:groundsense/features/samples/widgets/reusable_sample_field.dart';
import 'package:groundsense/features/samples/widgets/sample_queue_card.dart';
import 'package:groundsense/features/samples/widgets/sample_queue_sheet.dart';

class FakeConnectivity implements Connectivity {
  final _controller = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async {
    return [ConnectivityResult.wifi];
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _controller.stream;
}

void main() {
  group('GroundSample Model & Firebase Schema Tests', () {
    test('creates GroundSample from ESP32 data with valid Pakistan bounds', () {
      final sensorData = Esp32SensorData.fromRawString(
        '{"deviceId":"GS-042", "ph": 7.45, "lat": 25.37, "lng": 68.31, "temp": 24.2, "siteName": "Kotri Well 1"}',
      );

      final sample = GroundSample.fromEsp32Data(sensorData);

      expect(sample.deviceId, 'GS-042');
      expect(sample.ph, 7.45);
      expect(sample.lat, 25.37);
      expect(sample.lng, 68.31);
      expect(sample.temp, 24.2);
      expect(sample.siteName, 'Kotri Well 1');
      expect(sample.ts, greaterThan(1700000000));
      expect(sample.status, SampleSyncStatus.pending);
    });

    test('strictly validates Firebase Realtime Database schema rules', () {
      final sample = GroundSample(
        deviceId: 'GS-007',
        ph: 7.20,
        lat: 25.40,
        lng: 68.25,
        ts: 1720000000,
        siteName: 'Jamshoro Site #3',
        temp: 26.5,
      );

      const dummyTimestamp = 1720000005000;
      final fbJson = sample.toFirebaseJson(dummyTimestamp);

      // 1. Required keys matching Firebase RTDB rules:
      // newData.hasChildren(['sampleId', 'deviceId', 'ph', 'tds', 'temp', 'lat', 'lng', 'status'])
      expect(fbJson['sampleId'], sample.sampleId);
      expect(fbJson['deviceId'], 'GS-007');
      expect(fbJson.containsKey('ph'), isTrue);
      expect(fbJson.containsKey('tds'), isTrue);
      expect(fbJson.containsKey('temp'), isTrue);
      expect(fbJson.containsKey('lat'), isTrue);
      expect(fbJson.containsKey('lng'), isTrue);
      expect(fbJson.containsKey('status'), isTrue);
      expect(fbJson.containsKey('ts'), isTrue);
      expect(fbJson.containsKey('receivedAt'), isTrue);

      // 2. Strict regex and value checks matching RTDB validation rules
      expect(RegExp(r'^GS-[0-9]{3}$').hasMatch(fbJson['deviceId'] as String), isTrue);
      expect(fbJson['ph'], inInclusiveRange(0.0, 14.0));
      expect(fbJson['tds'], greaterThanOrEqualTo(0.0));
      expect(fbJson['temp'], inInclusiveRange(-10.0, 60.0));
      expect(fbJson['lat'], inInclusiveRange(23.5, 37.1));
      expect(fbJson['lng'], inInclusiveRange(60.8, 77.9));
      expect(['suitable', 'marginal', 'unsuitable'].contains(fbJson['status']), isTrue);
      expect(fbJson['ts'], greaterThan(1700000000));
      expect((fbJson['siteName'] as String).length, lessThanOrEqualTo(60));

      expect(fbJson['createdBy'], 'operator@groundsense.pk');
    });

    test('device sequential counter generates anti-replay sampleId (<deviceId>-<counter>)', () async {
      final db = InMemorySampleDatabase();
      expect(await db.getNextSequence('GS-001'), 1);

      final sample1 = GroundSample(
        deviceId: 'GS-001',
        counter: 1,
        ph: 7.2,
        lat: 25.37,
        lng: 68.31,
        ts: 1720000000,
        createdBy: 'op1@groundsense.pk',
      );
      expect(sample1.sampleId, 'GS-001-00001');
      await db.insertSample(sample1);

      // Next sequence for GS-001 increments to 2
      expect(await db.getNextSequence('GS-001'), 2);

      // Different device GS-002 starts at 1
      expect(await db.getNextSequence('GS-002'), 1);

      final sample2 = GroundSample(
        deviceId: 'GS-001',
        counter: 2,
        ph: 7.4,
        lat: 25.37,
        lng: 68.31,
        ts: 1720000100,
        createdBy: 'op1@groundsense.pk',
      );
      expect(sample2.sampleId, 'GS-001-00002');
      await db.insertSample(sample2);

      expect(await db.getNextSequence('GS-001'), 3);
    });

    test('sample coordinates strictly originate from ESP32 hardware GPS, not phone', () {
      const hardwarePayload =
          '{"deviceId":"GS-005","lat":26.12345,"lng":68.54321,"ph":7.1,"temp":25.0}';
      final sensorData = Esp32SensorData.fromRawString(hardwarePayload);

      final sample = GroundSample.fromEsp32Data(sensorData);

      expect(sample.lat, 26.12345);
      expect(sample.lng, 68.54321);
      expect(sample.deviceId, 'GS-005');
    });

    test('SQLite map serialization roundtrip', () {
      final original = GroundSample(
        id: 'test-uuid-123',
        deviceId: 'GS-099',
        ph: 8.1,
        lat: 25.8,
        lng: 68.5,
        ts: 1725000000,
        siteName: 'Hala Substation',
        temp: 28.0,
        tds: 850.0,
        ec: 1.7,
        note: 'High salinity reading detected',
        status: SampleSyncStatus.pending,
      );

      final map = original.toSqliteMap();
      final recovered = GroundSample.fromSqliteMap(map);

      expect(recovered.id, original.id);
      expect(recovered.deviceId, original.deviceId);
      expect(recovered.ph, original.ph);
      expect(recovered.lat, original.lat);
      expect(recovered.lng, original.lng);
      expect(recovered.ts, original.ts);
      expect(recovered.siteName, original.siteName);
      expect(recovered.temp, original.temp);
      expect(recovered.tds, original.tds);
      expect(recovered.ec, original.ec);
      expect(recovered.note, original.note);
      expect(recovered.status, original.status);
    });
  });

  group('Local Queue Database & Repository Tests', () {
    test('inserts, syncs, and deletes sample in queue', () async {
      final inMemoryDb = InMemorySampleDatabase();
      final fakeFirebase = FakeFirebaseSampleDataSource();

      final repo = SampleSyncRepositoryImpl(
        localDb: inMemoryDb,
        firebaseDataSource: fakeFirebase,
        connectivity: FakeConnectivity(),
      );

      final sample = GroundSample(
        id: 'sample-001',
        deviceId: 'GS-001',
        ph: 7.3,
        lat: 25.37,
        lng: 68.31,
        ts: 1720000000,
        siteName: 'Kotri Well',
      );

      // Queue sample (auto-syncs since FakeConnectivity is online)
      await repo.queueSample(sample);
      // Wait for async auto-sync to complete
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(fakeFirebase.uploadedSamples.length, 1);
      expect(fakeFirebase.uploadedSamples.first.id, 'sample-001');

      var all = await repo.getAllSamples();
      expect(all.length, 1);
      expect(all.first.status, SampleSyncStatus.uploaded);

      // Delete sample
      await repo.deleteSample('sample-001');
      all = await repo.getAllSamples();
      expect(all.isEmpty, isTrue);

      repo.dispose();
    });
  });

  group('ReusableSampleField Tests', () {
    testWidgets('renders view-only field correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: ReusableSampleField(
              label: 'Device ID',
              initialValue: 'GS-001',
              isEditable: false,
              icon: Icons.memory_rounded,
            ),
          ),
        ),
      );

      expect(find.text('Device ID'), findsOneWidget);
      expect(find.text('GS-001'), findsOneWidget);
      expect(find.text('View Only'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    });

    testWidgets('renders editable field correctly with text input',
        (tester) async {
      final controller = TextEditingController(text: '7.35');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ReusableSampleField(
              label: 'pH Level',
              initialValue: '7.35',
              isEditable: true,
              controller: controller,
              icon: Icons.water_drop_rounded,
            ),
          ),
        ),
      );

      expect(find.text('pH Level'), findsOneWidget);
      expect(find.text('Editable'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);
      expect(find.text('7.35'), findsOneWidget);
    });
  });

  group('SamplePreviewScreen Tests', () {
    Widget buildTestable(Widget child, {List<Override> overrides = const []}) {
      return ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: child),
        ),
      );
    }

    testWidgets('renders preview fields and allows saving record to queue',
        (tester) async {
      final sensorData = Esp32SensorData.fromRawString(
        '{"deviceId":"GS-002", "ph": 7.10, "lat": 25.37, "lng": 68.31, "temp": 24.5, "siteName": "Jamshoro Well"}',
      );

      final inMemoryDb = InMemorySampleDatabase();
      final fakeFirebase = FakeFirebaseSampleDataSource();
      final repo = SampleSyncRepositoryImpl(
        localDb: inMemoryDb,
        firebaseDataSource: fakeFirebase,
        connectivity: FakeConnectivity(),
      );

      await tester.pumpWidget(
        buildTestable(
          SamplePreviewScreen(sensorData: sensorData),
          overrides: [
            sampleSyncRepositoryProvider.overrideWithValue(repo),
          ],
        ),
      );

      expect(find.text('Sample Preview'), findsOneWidget);
      expect(find.text('GS-002'), findsOneWidget);
      expect(find.text('7.10', skipOffstage: false), findsOneWidget);
      expect(find.text('Take Sample'), findsOneWidget);

      // Tap Take Sample button
      await tester.tap(find.text('Take Sample'));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify sample was queued in local db
      final samples = await inMemoryDb.getAllSamples();
      expect(samples.length, 1);
      expect(samples.first.deviceId, 'GS-002');
      expect(samples.first.ph, 7.10);

      repo.dispose();
    });
  });

  group('SampleQueueSheet Tests', () {
    Widget buildTestable(Widget child, {List<Override> overrides = const []}) {
      return ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: child),
        ),
      );
    }

    testWidgets(
        'renders queue list without delete functionality (records preserved in queue)',
        (tester) async {
      final inMemoryDb = InMemorySampleDatabase();
      final fakeFirebase = FakeFirebaseSampleDataSource();
      final repo = SampleSyncRepositoryImpl(
        localDb: inMemoryDb,
        firebaseDataSource: fakeFirebase,
        connectivity: FakeConnectivity(),
      );

      await repo.queueSample(
        GroundSample(
          id: 'test-sample-1',
          deviceId: 'GS-001',
          ph: 7.2,
          lat: 25.37,
          lng: 68.31,
          ts: 1720000000,
          siteName: 'Hyderabad Field',
        ),
      );

      await tester.pumpWidget(
        buildTestable(
          const SampleQueueSheet(),
          overrides: [
            sampleSyncRepositoryProvider.overrideWithValue(repo),
          ],
        ),
      );

      // Allow async initial yield to populate
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Sample Upload Queue'), findsOneWidget);
      expect(find.text('Hyderabad Field'), findsOneWidget);
      expect(find.text('Synced to Cloud'), findsOneWidget);

      // Verify delete button is completely removed
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      expect(find.byIcon(Icons.delete_rounded), findsNothing);

      // Sample remains securely in queue
      final remaining = await inMemoryDb.getAllSamples();
      expect(remaining.length, 1);

      repo.dispose();
    });

    testWidgets('SampleQueueCard renders queue status', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: ProviderScope(
              child: SampleQueueCard(),
            ),
          ),
        ),
      );

      expect(find.text('Sample Upload Queue'), findsOneWidget);
      expect(find.text('Manage'), findsOneWidget);
    });
  });

  group('PendingUploadIndicator Tests', () {
    testWidgets('renders nothing when pending count is 0', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pendingQueueCountStreamProvider
                .overrideWith((ref) => Stream.value(0)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: PendingUploadIndicator(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('Pending upload'), findsNothing);
    });

    testWidgets('renders "Pending upload (3)" when pending count is 3',
        (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pendingQueueCountStreamProvider
                .overrideWith((ref) => Stream.value(3)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: PendingUploadIndicator(
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Pending upload (3)'), findsOneWidget);

      await tester.tap(find.text('Pending upload (3)'));
      expect(tapped, isTrue);
    });
  });
}

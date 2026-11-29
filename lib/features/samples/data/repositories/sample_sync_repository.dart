import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../../../core/utils/salinity_classifier.dart';
import '../../../../data/models/location_reading.dart';
import '../../models/ground_sample.dart';
import '../sources/firebase_sample_data_source.dart';
import '../sources/local_sample_db.dart';

abstract class SampleSyncRepository {
  Stream<List<GroundSample>> get samplesStream;
  Stream<int> get pendingCountStream;

  Future<void> queueSample(GroundSample sample);
  Future<void> syncPendingSamples();
  Future<void> deleteSample(String id);
  Future<List<GroundSample>> getAllSamples();
  Future<int> getNextSequence(String deviceId);
  void dispose();
}

class SampleSyncRepositoryImpl implements SampleSyncRepository {
  final LocalSampleDatabase _localDb;
  final FirebaseSampleDataSource _firebaseDataSource;
  final Connectivity _connectivity;

  final _samplesController = StreamController<List<GroundSample>>.broadcast();
  final _pendingCountController = StreamController<int>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _isSyncing = false;

  SampleSyncRepositoryImpl({
    required LocalSampleDatabase localDb,
    required FirebaseSampleDataSource firebaseDataSource,
    Connectivity? connectivity,
  })  : _localDb = localDb,
        _firebaseDataSource = firebaseDataSource,
        _connectivity = connectivity ?? Connectivity() {
    _initConnectivityListener();
    _refreshStreams();
  }

  void _initConnectivityListener() {
    try {
      _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
        final isConnected = results.any((r) =>
            r == ConnectivityResult.mobile ||
            r == ConnectivityResult.wifi ||
            r == ConnectivityResult.ethernet);

        if (isConnected) {
          // Automatically sync queued samples when data connection becomes available
          syncPendingSamples();
        }
      });
    } catch (_) {}
  }

  @override
  Stream<List<GroundSample>> get samplesStream => _samplesController.stream;

  @override
  Stream<int> get pendingCountStream => _pendingCountController.stream;

  Future<void> _refreshStreams() async {
    try {
      final list = await _localDb.getAllSamples();
      _samplesController.add(list);

      final count = await _localDb.getPendingCount();
      _pendingCountController.add(count);
    } catch (_) {}
  }

  @override
  Future<List<GroundSample>> getAllSamples() async {
    return await _localDb.getAllSamples();
  }

  @override
  Future<int> getNextSequence(String deviceId) async {
    final localSeq = await _localDb.getNextSequence(deviceId);
    try {
      final remoteMax = await _firebaseDataSource.getHighestRemoteCounter(deviceId);
      if (remoteMax >= localSeq) {
        return remoteMax + 1;
      }
    } catch (_) {}
    return localSeq;
  }

  @override
  Future<void> queueSample(GroundSample sample) async {
    // 1. Save strictly into local database queue
    await _localDb.insertSample(sample);
    await _refreshStreams();

    // 2. Check if online, if so trigger auto-upload
    bool isOnline = false;
    try {
      final connectivityResults = await _connectivity.checkConnectivity();
      isOnline = connectivityResults.any((r) =>
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet);
    } catch (_) {}

    if (isOnline) {
      unawaited(syncPendingSamples());
    }
  }

  @override
  Future<void> syncPendingSamples() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      final pendingList = await _localDb.getPendingSamples();
      if (pendingList.isEmpty) return;

      for (final sample in pendingList) {
        try {
          await _localDb.updateSampleStatus(
            sample.id,
            SampleSyncStatus.syncing,
          );
          await _refreshStreams();

          // Upload to Firebase Realtime Database
          await _firebaseDataSource.uploadSample(sample);

          // Mark as uploaded
          await _localDb.updateSampleStatus(
            sample.id,
            SampleSyncStatus.uploaded,
            uploadedAt: DateTime.now(),
            errorMessage: null,
          );

          // Also persist directly into local cached_locations so app state updates instantly
          try {
            final effectiveEc = sample.ec ??
                (sample.tds != null ? (sample.tds! / 500.0) : 1.35);
            final reading = LocationReading(
              id: sample.sampleId,
              name: '${sample.siteName ?? "Field Node"} (${sample.deviceId})',
              latitude: sample.lat,
              longitude: sample.lng,
              ecValue: effectiveEc,
              phValue: sample.ph,
              temperature: sample.temp ?? 25.0,
              tdsValue: sample.tds,
              testedAt: sample.createdAt,
              status: classifyReading(
                effectiveEc,
                sample.ph,
                tds: sample.tds,
                temp: sample.temp,
              ),
            );
            final cached = await _localDb.getCachedLocations();
            final updated = [
              reading,
              ...cached.where((c) => c.id != reading.id && c.id != sample.id),
            ];
            await _localDb.saveCachedLocations(updated);
          } catch (_) {}
        } catch (e) {
          final errorStr = e.toString();
          // ignore: avoid_print
          print('❌ [SampleSync] Failed to upload sample ${sample.sampleId}: $errorStr');
          // Mark as failed in queue for retry
          await _localDb.updateSampleStatus(
            sample.id,
            SampleSyncStatus.failed,
            errorMessage: errorStr,
          );
        }
      }
    } finally {
      _isSyncing = false;
      await _refreshStreams();
    }
  }

  @override
  Future<void> deleteSample(String id) async {
    await _localDb.deleteSample(id);
    await _refreshStreams();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _samplesController.close();
    _pendingCountController.close();
  }
}

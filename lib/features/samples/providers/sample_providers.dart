import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/sample_sync_repository.dart';
import '../data/sources/firebase_sample_data_source.dart';
import '../data/sources/local_sample_db.dart';
import '../models/ground_sample.dart';

/// Provider for raw FirebaseDatabase instance with offline persistence enabled
final firebaseDatabaseProvider = Provider<FirebaseDatabase?>((ref) {
  try {
    if (Firebase.apps.isNotEmpty) {
      final db = FirebaseDatabase.instance;
      // Enable offline persistence so writes made offline are kept on disk
      // and sent automatically by the Firebase SDK when the connection returns
      try {
        db.setPersistenceEnabled(true);
        db.setPersistenceCacheSizeBytes(10000000); // 10MB cache
      } catch (_) {}
      return db;
    }
  } catch (_) {}
  return null;
});

/// Local SQLite Database Provider
final localSampleDbProvider = Provider<LocalSampleDatabase>((ref) {
  return SqfliteSampleDatabase();
});

/// Firebase RTDB data source provider
final firebaseSampleDataSourceProvider =
    Provider<FirebaseSampleDataSource>((ref) {
  final db = ref.watch(firebaseDatabaseProvider);
  return FirebaseSampleDataSourceImpl(db);
});

/// Sample synchronization repository provider
final sampleSyncRepositoryProvider = Provider<SampleSyncRepository>((ref) {
  final localDb = ref.watch(localSampleDbProvider);
  final remoteSource = ref.watch(firebaseSampleDataSourceProvider);

  final repo = SampleSyncRepositoryImpl(
    localDb: localDb,
    firebaseDataSource: remoteSource,
  );
  ref.onDispose(repo.dispose);
  return repo;
});

/// Reactive stream of all samples in local queue
final sampleQueueStreamProvider = StreamProvider<List<GroundSample>>((ref) async* {
  final repo = ref.watch(sampleSyncRepositoryProvider);
  yield await repo.getAllSamples();
  yield* repo.samplesStream;
});

/// Reactive stream of pending sample count
final pendingQueueCountStreamProvider = StreamProvider<int>((ref) async* {
  final repo = ref.watch(sampleSyncRepositoryProvider);
  final all = await repo.getAllSamples();
  yield all
      .where((s) =>
          s.status == SampleSyncStatus.pending ||
          s.status == SampleSyncStatus.failed)
      .length;
  yield* repo.pendingCountStream;
});

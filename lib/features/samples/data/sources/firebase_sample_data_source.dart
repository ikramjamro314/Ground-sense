import 'package:firebase_database/firebase_database.dart';
import '../../../../data/models/location_reading.dart';
import '../../models/ground_sample.dart';

abstract class FirebaseSampleDataSource {
  Future<void> uploadSample(GroundSample sample);
  Future<List<LocationReading>> fetchRemoteSamples();
  Future<int> getHighestRemoteCounter(String deviceId);
}

class FirebaseSampleDataSourceImpl implements FirebaseSampleDataSource {
  final FirebaseDatabase? _database;

  FirebaseSampleDataSourceImpl(this._database);

  @override
  Future<int> getHighestRemoteCounter(String deviceId) async {
    if (_database == null) return 0;
    try {
      final snapshot = await _database.ref('samples').get();
      if (snapshot.exists && snapshot.value is Map) {
        int max = 0;
        final data = snapshot.value as Map<dynamic, dynamic>;
        data.forEach((key, val) {
          final k = key.toString();
          if (k.startsWith('$deviceId-')) {
            final part = k.substring('$deviceId-'.length);
            final c = int.tryParse(part);
            if (c != null && c > max) {
              max = c;
            }
          }
        });
        return max;
      }
    } catch (_) {}
    return 0;
  }

  @override
  Future<void> uploadSample(GroundSample sample) async {
    if (_database == null) {
      throw Exception('Firebase Realtime Database is not initialized.');
    }

    final payload = sample.toFirebaseJson(ServerValue.timestamp);

    // Save strictly to /samples/${sample.sampleId}
    // This honors rule:
    // "samples": { "$id": { ".write": "!data.exists()", ... } }
    // Uploads with a duplicated sampleId (<deviceId>-<counter>) are caught and rejected
    final ref = _database.ref('samples/${sample.sampleId}');
    await ref.set(payload);
  }

  @override
  Future<List<LocationReading>> fetchRemoteSamples() async {
    if (_database == null) return [];

    final List<LocationReading> list = [];

    // Helper to safely extract readings whether Firebase returned a Map or List
    void extractFromSnapshot(dynamic rawValue) {
      if (rawValue == null) return;

      // Handle JSON array / numeric indexed list: [ {...}, {...} ]
      if (rawValue is List) {
        for (var i = 0; i < rawValue.length; i++) {
          final item = rawValue[i];
          if (item is Map) {
            try {
              final jsonMap = Map<String, dynamic>.from(item);
              jsonMap['id'] ??= jsonMap['sampleId'] ?? i.toString();
              list.add(LocationReading.fromJson(jsonMap));
            } catch (e) {
              // ignore: avoid_print
              print('⚠️ [FirebaseData] Failed to parse list item $i: $e');
            }
          }
        }
        return;
      }

      // Handle Map
      if (rawValue is Map) {
        final map = rawValue;

        // Case 1: The node itself is a single flat sample record
        final hasDirectFields = map.containsKey('sampleId') ||
            map.containsKey('ph') ||
            map.containsKey('siteName') ||
            map.containsKey('tds');
        final hasChildMaps = map.values.any((v) => v is Map);

        if (hasDirectFields && !hasChildMaps) {
          try {
            final jsonMap = <String, dynamic>{};
            map.forEach((k, v) => jsonMap[k.toString()] = v);
            list.add(LocationReading.fromJson(jsonMap));
          } catch (e) {
            // ignore: avoid_print
            print('⚠️ [FirebaseData] Failed to parse flat sample node: $e');
          }
          return;
        }

        // Case 2: Collection of keyed records (e.g. /samples/GS-001-00001: { ... })
        map.forEach((key, val) {
          if (val is Map) {
            try {
              final jsonMap = <String, dynamic>{};
              val.forEach((k, v) => jsonMap[k.toString()] = v);
              jsonMap['id'] ??= jsonMap['sampleId'] ?? key.toString();
              list.add(LocationReading.fromJson(jsonMap));
            } catch (e) {
              // ignore: avoid_print
              print('⚠️ [FirebaseData] Failed to parse child $key: $e');
            }
          } else if (val is List) {
            for (var i = 0; i < val.length; i++) {
              final item = val[i];
              if (item is Map) {
                try {
                  final jsonMap = <String, dynamic>{};
                  item.forEach((k, v) => jsonMap[k.toString()] = v);
                  jsonMap['id'] ??= jsonMap['sampleId'] ?? '$key-$i';
                  list.add(LocationReading.fromJson(jsonMap));
                } catch (_) {}
              }
            }
          }
        });
      }
    }

    // 1. First attempt: fetch from '/samples' path with generous timeout for mobile latency
    try {
      final snapshot = await _database
          .ref('samples')
          .get()
          .timeout(const Duration(seconds: 12));
      if (snapshot.exists) {
        extractFromSnapshot(snapshot.value);
      }
    } catch (e) {
      // ignore: avoid_print
      print('ℹ️ [FirebaseData] Note fetching /samples: $e');
    }

    // 2. Second attempt: if '/samples' empty, fetch from '/locations'
    if (list.isEmpty) {
      try {
        final snapshot = await _database
            .ref('locations')
            .get()
            .timeout(const Duration(seconds: 8));
        if (snapshot.exists) {
          extractFromSnapshot(snapshot.value);
        }
      } catch (e) {
        // ignore: avoid_print
        print('ℹ️ [FirebaseData] Note fetching /locations: $e');
      }
    }

    // ignore: avoid_print
    print('🔄 [FirebaseData] Successfully retrieved ${list.length} locations from cloud: ${list.map((l) => "${l.name} (${l.id})").toList()}');

    // Sort descending by test timestamp (most recent first)
    list.sort((a, b) => b.testedAt.compareTo(a.testedAt));
    return list;
  }
}

/// Fake implementation for tests
class FakeFirebaseSampleDataSource implements FirebaseSampleDataSource {
  final List<GroundSample> uploadedSamples = [];
  final List<LocationReading> remoteLocations = [];
  bool shouldThrow = false;

  @override
  Future<void> uploadSample(GroundSample sample) async {
    if (shouldThrow) {
      throw Exception('Network error during upload');
    }
    uploadedSamples.add(sample);
  }

  @override
  Future<List<LocationReading>> fetchRemoteSamples() async {
    if (shouldThrow) {
      throw Exception('Network error during fetch');
    }
    return List<LocationReading>.from(remoteLocations);
  }

  @override
  Future<int> getHighestRemoteCounter(String deviceId) async => 0;
}

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../../../../core/models/water_source.dart';
import '../../../../core/utils/salinity_classifier.dart';
import '../../../../data/models/location_reading.dart';
import '../../models/ground_sample.dart';

abstract class LocalSampleDatabase {
  Future<void> insertSample(GroundSample sample);
  Future<List<GroundSample>> getAllSamples();
  Future<List<GroundSample>> getPendingSamples();
  Future<void> updateSampleStatus(
    String id,
    SampleSyncStatus status, {
    DateTime? uploadedAt,
    String? errorMessage,
  });
  Future<void> deleteSample(String id);
  Future<int> getPendingCount();
  Future<int> getNextSequence(String deviceId);
  Future<void> clearAll();

  // Cached remote locations for offline instant loading
  Future<void> saveCachedLocations(List<LocationReading> locations);
  Future<List<LocationReading>> getCachedLocations();
  Future<void> clearCachedLocations();
}

class SqfliteSampleDatabase implements LocalSampleDatabase {
  Database? _db;
  final LocalSampleDatabase _fallback = InMemorySampleDatabase();
  bool _useFallback = false;

  Future<Database?> _getDb() async {
    if (_useFallback) return null;
    if (_db != null) return _db;
    try {
      _db = await _initDb();
      return _db;
    } catch (_) {
      _useFallback = true;
      return null;
    }
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'groundsense_samples.db');

    return await openDatabase(
      path,
      version: 4,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE ground_samples (
            id TEXT PRIMARY KEY,
            sampleId TEXT,
            counter INTEGER DEFAULT 1,
            createdBy TEXT,
            deviceId TEXT NOT NULL,
            ph REAL NOT NULL,
            lat REAL NOT NULL,
            lng REAL NOT NULL,
            ts INTEGER NOT NULL,
            siteName TEXT,
            temp REAL,
            tds REAL,
            ec REAL,
            note TEXT,
            status TEXT NOT NULL,
            createdAt INTEGER NOT NULL,
            uploadedAt INTEGER,
            errorMessage TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE cached_locations (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            ecValue REAL NOT NULL,
            phValue REAL NOT NULL,
            temperature REAL NOT NULL,
            tdsValue REAL,
            testedAt TEXT NOT NULL,
            status TEXT NOT NULL,
            source TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          try {
            await db.execute(
              'ALTER TABLE ground_samples ADD COLUMN sampleId TEXT;',
            );
          } catch (_) {}
          try {
            await db.execute(
              'ALTER TABLE ground_samples ADD COLUMN counter INTEGER DEFAULT 1;',
            );
          } catch (_) {}
          try {
            await db.execute(
              'ALTER TABLE ground_samples ADD COLUMN createdBy TEXT;',
            );
          } catch (_) {}
        }
        if (oldVersion < 3) {
          try {
            await db.execute('ALTER TABLE ground_samples ADD COLUMN tds REAL;');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE ground_samples ADD COLUMN ec REAL;');
          } catch (_) {}
        }
        if (oldVersion < 4) {
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS cached_locations (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                latitude REAL NOT NULL,
                longitude REAL NOT NULL,
                ecValue REAL NOT NULL,
                phValue REAL NOT NULL,
                temperature REAL NOT NULL,
                tdsValue REAL,
                testedAt TEXT NOT NULL,
                status TEXT NOT NULL,
                source TEXT
              )
            ''');
          } catch (_) {}
        }
        if (oldVersion < 5) {
          try {
            await db.execute(
              'ALTER TABLE cached_locations ADD COLUMN source TEXT;',
            );
          } catch (_) {}
        }
      },
    );
  }

  @override
  Future<int> getNextSequence(String deviceId) async {
    final db = await _getDb();
    if (db == null) return _fallback.getNextSequence(deviceId);
    try {
      final result = await db.rawQuery(
        'SELECT MAX(counter) as maxCounter FROM ground_samples WHERE deviceId = ?',
        [deviceId],
      );
      if (result.isNotEmpty && result.first['maxCounter'] != null) {
        final max = result.first['maxCounter'] as int;
        return max + 1;
      }
    } catch (_) {}
    return 1;
  }

  @override
  Future<void> insertSample(GroundSample sample) async {
    final db = await _getDb();
    if (db == null) return _fallback.insertSample(sample);
    await db.insert(
      'ground_samples',
      sample.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<GroundSample>> getAllSamples() async {
    final db = await _getDb();
    if (db == null) return _fallback.getAllSamples();
    final maps = await db.query('ground_samples', orderBy: 'createdAt DESC');
    return maps.map(GroundSample.fromSqliteMap).toList();
  }

  @override
  Future<List<GroundSample>> getPendingSamples() async {
    final db = await _getDb();
    if (db == null) return _fallback.getPendingSamples();
    final maps = await db.query(
      'ground_samples',
      where: 'status = ? OR status = ?',
      whereArgs: [SampleSyncStatus.pending.name, SampleSyncStatus.failed.name],
      orderBy: 'createdAt ASC',
    );
    return maps.map(GroundSample.fromSqliteMap).toList();
  }

  @override
  Future<void> updateSampleStatus(
    String id,
    SampleSyncStatus status, {
    DateTime? uploadedAt,
    String? errorMessage,
  }) async {
    final db = await _getDb();
    if (db == null) {
      return _fallback.updateSampleStatus(
        id,
        status,
        uploadedAt: uploadedAt,
        errorMessage: errorMessage,
      );
    }
    final values = <String, dynamic>{
      'status': status.name,
      'errorMessage': errorMessage,
    };
    if (uploadedAt != null) {
      values['uploadedAt'] = uploadedAt.millisecondsSinceEpoch;
    }

    await db.update('ground_samples', values, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteSample(String id) async {
    final db = await _getDb();
    if (db == null) return _fallback.deleteSample(id);
    await db.delete('ground_samples', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<int> getPendingCount() async {
    final db = await _getDb();
    if (db == null) return _fallback.getPendingCount();
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM ground_samples WHERE status = ? OR status = ?',
        [SampleSyncStatus.pending.name, SampleSyncStatus.failed.name],
      ),
    );
    return count ?? 0;
  }

  @override
  Future<void> clearAll() async {
    final db = await _getDb();
    if (db == null) return _fallback.clearAll();
    await db.delete('ground_samples');
  }

  @override
  Future<void> saveCachedLocations(List<LocationReading> locations) async {
    final db = await _getDb();
    if (db == null) return _fallback.saveCachedLocations(locations);
    await db.transaction((txn) async {
      await txn.delete('cached_locations');
      final batch = txn.batch();
      for (final loc in locations) {
        batch.insert('cached_locations', {
          'id': loc.id,
          'name': loc.name,
          'latitude': loc.latitude,
          'longitude': loc.longitude,
          'ecValue': loc.ecValue,
          'phValue': loc.phValue,
          'temperature': loc.temperature,
          'tdsValue': loc.tdsValue,
          'testedAt': loc.testedAt.toIso8601String(),
          'status': loc.status.name,
          'source': loc.waterSource.code,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<List<LocationReading>> getCachedLocations() async {
    final db = await _getDb();
    if (db == null) return _fallback.getCachedLocations();
    try {
      final maps = await db.query('cached_locations', orderBy: 'testedAt DESC');
      return maps.map((m) {
        final ec = (m['ecValue'] as num).toDouble();
        final ph = (m['phValue'] as num).toDouble();
        final temp = (m['temperature'] as num).toDouble();
        final tds = (m['tdsValue'] as num?)?.toDouble();
        final source = WaterSource.fromCode(m['source'] as String?);
        return LocationReading(
          id: m['id'] as String,
          name: m['name'] as String,
          latitude: (m['latitude'] as num).toDouble(),
          longitude: (m['longitude'] as num).toDouble(),
          ecValue: ec,
          phValue: ph,
          temperature: temp,
          tdsValue: tds,
          testedAt:
              DateTime.tryParse(m['testedAt'] as String) ?? DateTime.now(),
          status: SalinityStatus.values.firstWhere(
            (s) => s.name == m['status'],
            orElse: () => classifyReading(ec, ph, tds: tds, temp: temp),
          ),
          waterSource: source,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> clearCachedLocations() async {
    final db = await _getDb();
    if (db == null) return _fallback.clearCachedLocations();
    await db.delete('cached_locations');
  }
}

/// In-memory implementation for testing & mock environments
class InMemorySampleDatabase implements LocalSampleDatabase {
  final Map<String, GroundSample> _storage = {};
  final List<LocationReading> _cachedLocations = [];

  @override
  Future<void> saveCachedLocations(List<LocationReading> locations) async {
    _cachedLocations.clear();
    _cachedLocations.addAll(locations);
  }

  @override
  Future<List<LocationReading>> getCachedLocations() async {
    return List<LocationReading>.from(_cachedLocations);
  }

  @override
  Future<void> clearCachedLocations() async {
    _cachedLocations.clear();
  }

  @override
  Future<void> insertSample(GroundSample sample) async {
    _storage[sample.id] = sample;
  }

  @override
  Future<List<GroundSample>> getAllSamples() async {
    final list = _storage.values.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<List<GroundSample>> getPendingSamples() async {
    return _storage.values
        .where(
          (s) =>
              s.status == SampleSyncStatus.pending ||
              s.status == SampleSyncStatus.failed,
        )
        .toList();
  }

  @override
  Future<void> updateSampleStatus(
    String id,
    SampleSyncStatus status, {
    DateTime? uploadedAt,
    String? errorMessage,
  }) async {
    if (_storage.containsKey(id)) {
      _storage[id] = _storage[id]!.copyWith(
        status: status,
        uploadedAt: uploadedAt,
        errorMessage: errorMessage,
      );
    }
  }

  @override
  Future<void> deleteSample(String id) async {
    _storage.remove(id);
  }

  @override
  Future<int> getPendingCount() async {
    return _storage.values
        .where(
          (s) =>
              s.status == SampleSyncStatus.pending ||
              s.status == SampleSyncStatus.failed,
        )
        .length;
  }

  @override
  Future<int> getNextSequence(String deviceId) async {
    final deviceSamples = _storage.values.where((s) => s.deviceId == deviceId);
    if (deviceSamples.isEmpty) return 1;
    int max = 0;
    for (final s in deviceSamples) {
      if (s.counter > max) max = s.counter;
    }
    return max + 1;
  }

  @override
  Future<void> clearAll() async {
    _storage.clear();
  }
}

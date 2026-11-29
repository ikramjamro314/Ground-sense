import '../../data/models/location_reading.dart';

class WaterLocation {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final LocationReading latestReading;

  const WaterLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.latestReading,
  });
}

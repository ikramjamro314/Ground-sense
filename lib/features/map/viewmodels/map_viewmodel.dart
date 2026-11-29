import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/models/location_reading.dart';
import '../../../data/repositories/water_quality_repository.dart';

part 'map_viewmodel.g.dart';

@riverpod
class MapViewModel extends _$MapViewModel {
  @override
  FutureOr<List<LocationReading>> build() async {
    final repo = ref.read(waterQualityRepositoryProvider);
    return repo.getAllLocations();
  }
}

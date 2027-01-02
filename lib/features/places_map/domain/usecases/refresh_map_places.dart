import '../entities/map_place.dart';
import '../repositories/places_map_repository.dart';

class RefreshMapPlaces {
  const RefreshMapPlaces(this._repository);

  final PlacesMapRepository _repository;

  Future<List<MapPlace>> call() => _repository.refreshPlaces();
}

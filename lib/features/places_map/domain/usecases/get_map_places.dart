import '../entities/map_place.dart';
import '../repositories/places_map_repository.dart';

class GetMapPlaces {
  const GetMapPlaces(this._repository);

  final PlacesMapRepository _repository;

  Future<List<MapPlace>> call() => _repository.getAllPlaces();
}

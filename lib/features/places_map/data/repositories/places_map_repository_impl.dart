import '../../../../data/places_service.dart';
import '../../domain/entities/map_place.dart';
import '../../domain/repositories/places_map_repository.dart';
import '../mappers/map_place_mapper.dart';

class PlacesMapRepositoryImpl implements PlacesMapRepository {
  PlacesMapRepositoryImpl({SupabasePlacesService? service})
      : _service = service ?? SupabasePlacesService();

  final SupabasePlacesService _service;

  @override
  Future<List<MapPlace>> getAllPlaces() async {
    final places = await _service.getAllPlaces();
    return places
        .map(MapPlaceMapper.fromLegacy)
        .toList(growable: false);
  }

  @override
  Future<List<MapPlace>> refreshPlaces() async {
    final places = await _service.refreshAllPlaces();
    return places
        .map(MapPlaceMapper.fromLegacy)
        .toList(growable: false);
  }
}

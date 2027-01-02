import '../entities/map_place.dart';

abstract class PlacesMapRepository {
  Future<List<MapPlace>> getAllPlaces();
  Future<List<MapPlace>> refreshPlaces();
}

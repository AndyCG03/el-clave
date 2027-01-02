import 'data/repositories/places_map_repository_impl.dart';
import 'domain/repositories/places_map_repository.dart';
import 'domain/usecases/get_map_places.dart';
import 'domain/usecases/refresh_map_places.dart';
import 'presentation/controllers/places_map_controller.dart';

/// Composition root de la feature: conecta data, domain y presentation.
PlacesMapController createPlacesMapController({
  PlacesMapRepository? repository,
}) {
  final repo = repository ?? PlacesMapRepositoryImpl();
  return PlacesMapController(
    getMapPlaces: GetMapPlaces(repo),
    refreshMapPlaces: RefreshMapPlaces(repo),
  );
}

import 'package:flutter_test/flutter_test.dart';

import 'package:el_clave/features/places_map/domain/entities/map_place.dart';
import 'package:el_clave/features/places_map/domain/repositories/places_map_repository.dart';
import 'package:el_clave/features/places_map/domain/usecases/get_map_places.dart';
import 'package:el_clave/features/places_map/domain/usecases/refresh_map_places.dart';
import 'package:el_clave/features/places_map/presentation/controllers/places_map_controller.dart';

MapPlace _place(
  String id, {
  required String name,
  List<MapPlaceActivity> goodFor = const [MapPlaceActivity.trabajo],
  String priceLabel = r'$',
}) {
  return MapPlace(
    id: id,
    name: name,
    lat: 23.13,
    lng: -82.38,
    rating: 4.5,
    distanceMeters: 1200,
    availability: MapPlaceAvailability.available,
    hasWifi: true,
    hasPower: true,
    hasAc: false,
    noiseLevel: MapPlaceNoiseLevel.low,
    hasSeating: true,
    hasRestroom: false,
    capacity: 20,
    isPrivate: false,
    hasPrinter: false,
    hasProjector: false,
    priceLabel: priceLabel,
    goodFor: goodFor,
    updatedLabel: 'actualizado recientemente',
    placeholderColorValue: 0xFFE7DEFF,
  );
}

class _FakePlacesMapRepository implements PlacesMapRepository {
  _FakePlacesMapRepository({
    List<MapPlace>? places,
    this.loadError,
    this.refreshError,
  }) : places = places ?? const [];

  List<MapPlace> places;
  Object? loadError;
  Object? refreshError;

  @override
  Future<List<MapPlace>> getAllPlaces() async {
    final error = loadError;
    if (error != null) throw error;
    return places;
  }

  @override
  Future<List<MapPlace>> refreshPlaces() async {
    final error = refreshError;
    if (error != null) throw error;
    return places;
  }
}

PlacesMapController _controller(_FakePlacesMapRepository repository) =>
    PlacesMapController(
      getMapPlaces: GetMapPlaces(repository),
      refreshMapPlaces: RefreshMapPlaces(repository),
    );

void main() {
  final places = [
    _place('1', name: 'Café Central', goodFor: const [MapPlaceActivity.trabajo]),
    _place(
      '2',
      name: 'Estudio Norte',
      goodFor: const [MapPlaceActivity.estudio, MapPlaceActivity.grabar],
      priceLabel: r'$$',
    ),
  ];

  group('PlacesMapController', () {
    test('carga los lugares y los expone filtrados', () async {
      final controller = _controller(_FakePlacesMapRepository(places: places));

      await controller.load();

      expect(controller.isLoading, isFalse);
      expect(controller.error, isNull);
      expect(controller.totalCount, 2);
      expect(controller.filteredPlaces.length, 2);
    });

    test('guarda el error de carga sin romper', () async {
      final controller = _controller(
        _FakePlacesMapRepository(loadError: StateError('sin red')),
      );

      await controller.load();

      expect(controller.error, isA<StateError>());
      expect(controller.places, isEmpty);
    });

    test('filtra por búsqueda sin distinguir tildes', () async {
      final controller = _controller(_FakePlacesMapRepository(places: places));
      await controller.load();

      controller.setQuery('grabacion');

      expect(controller.filteredPlaces.map((place) => place.id), ['2']);
    });

    test('filtra por actividad seleccionada', () async {
      final controller = _controller(_FakePlacesMapRepository(places: places));
      await controller.load();

      controller.toggleActivity(MapPlaceActivity.trabajo);

      expect(controller.filteredPlaces.map((place) => place.id), ['1']);
      expect(controller.hasActiveFilters, isTrue);
    });

    test('limpia la selección si el lugar deja de estar visible', () async {
      final controller = _controller(_FakePlacesMapRepository(places: places));
      await controller.load();

      controller.selectPlace('1');
      expect(controller.selectedPlace?.id, '1');

      controller.setQuery('estudio');

      expect(controller.selectedPlaceId, isNull);
      expect(controller.selectedPlace, isNull);
    });

    test('refresh actualiza los lugares y devuelve true', () async {
      final repository = _FakePlacesMapRepository(places: places);
      final controller = _controller(repository);
      await controller.load();

      repository.places = [places.first];
      final ok = await controller.refresh();

      expect(ok, isTrue);
      expect(controller.totalCount, 1);
    });

    test('si falla refresh mantiene los lugares previos y devuelve false',
        () async {
      final repository = _FakePlacesMapRepository(
        places: places,
        refreshError: StateError('sin red'),
      );
      final controller = _controller(repository);
      await controller.load();

      final ok = await controller.refresh();

      expect(ok, isFalse);
      expect(controller.totalCount, 2);
      expect(controller.isRefreshing, isFalse);
    });
  });
}

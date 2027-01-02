import 'package:flutter_test/flutter_test.dart';

import 'package:el_clave/features/places_map/domain/entities/map_place.dart';
import 'package:el_clave/features/places_map/presentation/mappers/map_place_ui.dart';
import 'package:el_clave/models/place.dart' as legacy;

void main() {
  const domainPlace = MapPlace(
    id: 'place-1',
    categoryId: 'cat-1',
    name: 'Café Central',
    lat: 23.13,
    lng: -82.38,
    rating: 4.5,
    distanceMeters: 850,
    availability: MapPlaceAvailability.partial,
    hasWifi: true,
    hasPower: true,
    hasAc: false,
    noiseLevel: MapPlaceNoiseLevel.low,
    hasSeating: true,
    hasRestroom: true,
    capacity: 30,
    isPrivate: false,
    hasPrinter: false,
    hasProjector: true,
    priceLabel: r'$$',
    goodFor: [MapPlaceActivity.trabajo, MapPlaceActivity.reunion],
    updatedLabel: 'actualizado recientemente',
    placeholderColorValue: 0xFFE7DEFF,
  );

  test('MapPlace expone etiquetas y distancia', () {
    expect(domainPlace.distanceLabel, '850 m');
    expect(domainPlace.availability.label, 'Parcialmente disponible');
    expect(domainPlace.noiseLevel.label, 'Tranquilo');
    expect(MapPlaceActivity.reunion.label, 'Reuniones');
  });

  test('toPlaceModel conserva los datos para la pantalla de detalle', () {
    final legacyPlace = domainPlace.toPlaceModel();

    expect(legacyPlace.id, 'place-1');
    expect(legacyPlace.name, 'Café Central');
    expect(legacyPlace.availability, legacy.Availability.partial);
    expect(legacyPlace.noise, legacy.NoiseLevel.low);
    expect(
      legacyPlace.goodFor,
      [legacy.ActivityTag.trabajo, legacy.ActivityTag.reunion],
    );
    expect(legacyPlace.hasProjector, isTrue);
    expect(legacyPlace.priceLabel, r'$$');
  });
}

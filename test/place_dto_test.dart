import 'package:flutter_test/flutter_test.dart';

import 'package:el_clave/data/place_dto.dart';
import 'package:el_clave/models/place.dart';

void main() {
  group('PlaceDto.fromJson', () {
    test('lee condiciones y actividades de una fila de Supabase', () {
      final place = PlaceDto.fromJson({
        'id': 'abc',
        'name': 'Café de prueba',
        'rating_avg': 4.5,
        'has_wifi': true,
        'has_power': true,
        'noise_level': 'low',
        'capacity': 12,
        'place_activities': [
          {'activity': 'trabajo'},
          {'activity': 'estudio'},
        ],
      }).toModel();

      expect(place.name, 'Café de prueba');
      expect(place.rating, 4.5);
      expect(place.hasWifi, isTrue);
      expect(place.hasAc, isFalse);
      expect(place.noise, NoiseLevel.low);
      expect(place.capacity, 12);
      expect(place.goodFor, [ActivityTag.trabajo, ActivityTag.estudio]);
    });

    test('usa valores seguros cuando faltan datos o no se reconocen', () {
      final dto = PlaceDto.fromJson({
        'noise_level': 'desconocido',
        'activities': ['no-existe'],
      });

      expect(dto.availability, Availability.unknown);
      expect(dto.noise, NoiseLevel.moderate);
      expect(dto.activities, [ActivityTag.otras]);
      expect((dto.lat, dto.lng), (0, 0));
    });

    // PostGIS guarda longitud primero; el modelo expone latitud y longitud.
    const formatos = <String, Object>{
      'GeoJSON': {
        'type': 'Point',
        'coordinates': [-82.5, 23.25],
      },
      'WKT': 'POINT(-82.5 23.25)',
      'EWKB hexadecimal':
          '0101000020E61000000000000000A054C00000000000403740',
    };
    formatos.forEach((nombre, location) {
      test('interpreta coordenadas en $nombre', () {
        final dto = PlaceDto.fromJson({'location': location});
        expect(dto.lat, 23.25);
        expect(dto.lng, -82.5);
      });
    });
  });

  test('distanceLabel cambia de metros a kilómetros', () {
    Place at(double meters) =>
        PlaceDto.fromJson({'distance_m': meters}).toModel();

    expect(at(450).distanceLabel, '450 m');
    expect(at(1500).distanceLabel, '1.5 km');
  });
}

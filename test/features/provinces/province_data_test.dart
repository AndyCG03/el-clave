import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:el_clave/features/provinces/data/datasources/province_asset_datasource.dart';
import 'package:el_clave/features/provinces/data/datasources/province_preference_datasource.dart';
import 'package:el_clave/features/provinces/data/models/province_dto.dart';
import 'package:el_clave/features/provinces/data/repositories/province_repository_impl.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProvinceDto', () {
    test('parsea nombre, coordenadas, ciudades y genera slug si falta id', () {
      final dto = ProvinceDto.fromJson({
        'name': 'Pinar del Río',
        'lat': 22.4125,
        'lng': -83.688,
        'cities': [
          {'name': 'Viñales'},
          {'name': 'Consolación del Sur'},
        ],
      });

      expect(dto.id, 'pinar-del-rio');
      expect(dto.name, 'Pinar del Río');
      expect(dto.lat, 22.4125);
      expect(dto.lng, -83.688);
      expect(dto.cities, ['Viñales', 'Consolación del Sur']);

      final entity = dto.toEntity();
      expect(entity.id, 'pinar-del-rio');
      expect(entity.cities.length, 2);
    });

    test('respeta el id explícito del JSON', () {
      final dto = ProvinceDto.fromJson({
        'id': 'la-habana',
        'name': 'La Habana',
        'lat': 23.1367,
        'lng': -82.3589,
      });

      expect(dto.id, 'la-habana');
    });

    test('rechaza provincias sin nombre o con coordenadas inválidas', () {
      expect(
        () => ProvinceDto.fromJson({'name': '', 'lat': 1, 'lng': 2}),
        throwsFormatException,
      );
      expect(
        () => ProvinceDto.fromJson({'name': 'Artemisa', 'lat': 'x', 'lng': 2}),
        throwsFormatException,
      );
    });
  });

  group('ProvinceAssetDatasource', () {
    test('carga las 16 provincias del asset con ids únicos', () async {
      final dtos = await ProvinceAssetDatasource().loadProvinces();

      expect(dtos.length, 16);
      expect(dtos.map((dto) => dto.id).toSet().length, 16);

      final laHabana = dtos.firstWhere((dto) => dto.id == 'la-habana');
      expect(laHabana.lat, 23.1367);
      expect(laHabana.lng, -82.3589);
      expect(laHabana.cities, isNotEmpty);

      final santiago = dtos.firstWhere((dto) => dto.id == 'santiago-de-cuba');
      expect(santiago.lat, 20.0208);
      expect(santiago.lng, -75.8296);
    });
  });

  group('ProvinceRepositoryImpl y preferencias', () {
    test('lee y persiste la provincia preferida', () async {
      SharedPreferences.setMockInitialValues({
        ProvincePreferenceDatasource.preferenceKey: 'artemisa',
      });
      final prefs = await SharedPreferences.getInstance();
      final repository = ProvinceRepositoryImpl(
        assetDatasource: ProvinceAssetDatasource(),
        preferenceDatasource: ProvincePreferenceDatasource(prefs),
      );

      final provinces = await repository.loadProvinces();
      expect(provinces.length, 16);
      expect(await repository.readPreferredProvinceId(), 'artemisa');

      await repository.savePreferredProvinceId('matanzas');
      expect(await repository.readPreferredProvinceId(), 'matanzas');
      expect(
        prefs.getString(ProvincePreferenceDatasource.preferenceKey),
        'matanzas',
      );
    });
  });
}

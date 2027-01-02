import 'package:flutter_test/flutter_test.dart';

import 'package:el_clave/features/provinces/domain/entities/province.dart';
import 'package:el_clave/features/provinces/domain/entities/province_defaults.dart';
import 'package:el_clave/features/provinces/domain/repositories/province_repository.dart';
import 'package:el_clave/features/provinces/domain/usecases/get_preferred_province.dart';
import 'package:el_clave/features/provinces/domain/usecases/get_provinces.dart';
import 'package:el_clave/features/provinces/domain/usecases/save_preferred_province.dart';
import 'package:el_clave/features/provinces/presentation/controllers/province_controller.dart';

const _laHabana = Province(
  id: 'la-habana',
  name: 'La Habana',
  lat: 23.1367,
  lng: -82.3589,
);
const _artemisa = Province(
  id: 'artemisa',
  name: 'Artemisa',
  lat: 22.8169,
  lng: -82.7603,
);
const _matanzas = Province(
  id: 'matanzas',
  name: 'Matanzas',
  lat: 23.0511,
  lng: -81.5753,
);

class _FakeProvinceRepository implements ProvinceRepository {
  _FakeProvinceRepository({
    this.preferredId,
    this.loadError,
  });

  final List<Province> provinces = const [
    _laHabana,
    _artemisa,
    _matanzas,
  ];
  String? preferredId;
  Object? loadError;
  final List<String> savedIds = [];

  @override
  Future<List<Province>> loadProvinces() async {
    final error = loadError;
    if (error != null) throw error;
    return provinces;
  }

  @override
  Future<String?> readPreferredProvinceId() async => preferredId;

  @override
  Future<void> savePreferredProvinceId(String id) async {
    savedIds.add(id);
    preferredId = id;
  }
}

ProvinceController _controller(_FakeProvinceRepository repository) =>
    ProvinceController(
      getProvinces: GetProvinces(repository),
      getPreferredProvince: GetPreferredProvince(repository),
      savePreferredProvince: SavePreferredProvince(repository),
    );

void main() {
  group('ProvinceController', () {
    test('carga provincias y resuelve la preferencia guardada', () async {
      final repository = _FakeProvinceRepository(preferredId: 'artemisa');
      final controller = _controller(repository);

      await controller.load();

      expect(controller.isLoading, isFalse);
      expect(controller.error, isNull);
      expect(controller.provinces.length, 3);
      expect(controller.preferredProvince?.id, 'artemisa');
      expect(controller.effectiveProvince.id, 'artemisa');
    });

    test('sin preferencia o con id inválido usa La Habana', () async {
      final repository = _FakeProvinceRepository(preferredId: 'no-existe');
      final controller = _controller(repository);

      await controller.load();

      expect(controller.preferredProvince, isNull);
      expect(controller.effectiveProvince.id, defaultProvinceId);
      expect(controller.effectiveProvince.name, 'La Habana');
    });

    test('si falla la carga aplica el fallback sin romper la app', () async {
      final repository = _FakeProvinceRepository(
        loadError: StateError('asset roto'),
      );
      final controller = _controller(repository);

      await controller.load();

      expect(controller.error, isA<StateError>());
      expect(controller.provinces, isEmpty);
      expect(controller.effectiveProvince.id, defaultProvinceId);
      expect(controller.effectiveProvince.lat, defaultProvince.lat);
    });

    test('selectProvince persiste y notifica el cambio', () async {
      final repository = _FakeProvinceRepository();
      final controller = _controller(repository);
      await controller.load();
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.selectProvince(_matanzas);

      expect(repository.savedIds, ['matanzas']);
      expect(controller.preferredProvince?.id, 'matanzas');
      expect(controller.effectiveProvince.id, 'matanzas');
      expect(notifications, 1);
    });

    test('rechaza seleccionar una provincia fuera del catálogo', () async {
      final repository = _FakeProvinceRepository();
      final controller = _controller(repository);
      await controller.load();

      await expectLater(
        controller.selectProvince(
          const Province(id: 'inexistente', name: 'Nada', lat: 0, lng: 0),
        ),
        throwsArgumentError,
      );
      expect(repository.savedIds, isEmpty);
      expect(controller.preferredProvince, isNull);
    });
  });
}

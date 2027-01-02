import '../entities/province.dart';
import '../repositories/province_repository.dart';

class GetPreferredProvince {
  const GetPreferredProvince(this._repository);

  final ProvinceRepository _repository;

  /// Devuelve la provincia guardada si existe en [provinces]; en caso
  /// contrario devuelve `null` para que la capa superior aplique el fallback.
  Future<Province?> call(List<Province> provinces) async {
    final preferredId = await _repository.readPreferredProvinceId();
    if (preferredId == null) return null;
    for (final province in provinces) {
      if (province.id == preferredId) return province;
    }
    return null;
  }
}

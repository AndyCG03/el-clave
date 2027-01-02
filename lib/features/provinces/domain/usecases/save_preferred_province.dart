import '../entities/province.dart';
import '../repositories/province_repository.dart';

class SavePreferredProvince {
  const SavePreferredProvince(this._repository);

  final ProvinceRepository _repository;

  Future<void> call(Province province) async {
    final provinces = await _repository.loadProvinces();
    final exists = provinces.any((item) => item.id == province.id);
    if (!exists) {
      throw ArgumentError.value(
        province.id,
        'province',
        'La provincia no existe en el catálogo.',
      );
    }
    await _repository.savePreferredProvinceId(province.id);
  }
}

import '../entities/province.dart';
import '../repositories/province_repository.dart';

class GetProvinces {
  const GetProvinces(this._repository);

  final ProvinceRepository _repository;

  Future<List<Province>> call() => _repository.loadProvinces();
}

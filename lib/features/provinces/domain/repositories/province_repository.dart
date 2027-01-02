import '../entities/province.dart';

abstract class ProvinceRepository {
  Future<List<Province>> loadProvinces();

  Future<String?> readPreferredProvinceId();

  Future<void> savePreferredProvinceId(String id);
}

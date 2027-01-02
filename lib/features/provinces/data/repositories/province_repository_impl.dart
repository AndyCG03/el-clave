import 'dart:developer' as developer;

import '../../domain/entities/province.dart';
import '../../domain/repositories/province_repository.dart';
import '../datasources/province_asset_datasource.dart';
import '../datasources/province_preference_datasource.dart';

class ProvinceRepositoryImpl implements ProvinceRepository {
  ProvinceRepositoryImpl({
    required ProvinceAssetDatasource assetDatasource,
    required ProvincePreferenceDatasource preferenceDatasource,
  })  : _assetDatasource = assetDatasource,
        _preferenceDatasource = preferenceDatasource;

  final ProvinceAssetDatasource _assetDatasource;
  final ProvincePreferenceDatasource _preferenceDatasource;

  @override
  Future<List<Province>> loadProvinces() async {
    final dtos = await _assetDatasource.loadProvinces();
    return dtos.map((dto) => dto.toEntity()).toList(growable: false);
  }

  @override
  Future<String?> readPreferredProvinceId() async =>
      _preferenceDatasource.readPreferredProvinceId();

  @override
  Future<void> savePreferredProvinceId(String id) async {
    try {
      await _preferenceDatasource.savePreferredProvinceId(id);
    } catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar la provincia preferida: $error',
        name: 'ElClave.Provinces',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

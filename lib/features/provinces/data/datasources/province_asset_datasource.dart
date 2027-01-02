import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/province_dto.dart';

/// Lee el catálogo de provincias empaquetado en la app.
class ProvinceAssetDatasource {
  ProvinceAssetDatasource({AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  static const String assetPath = 'assets/provincias/provinces.json';

  final AssetBundle _bundle;

  Future<List<ProvinceDto>> loadProvinces() async {
    final raw = await _bundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('El catálogo de provincias no es una lista.');
    }
    return decoded
        .whereType<Map>()
        .map((item) => ProvinceDto.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }
}

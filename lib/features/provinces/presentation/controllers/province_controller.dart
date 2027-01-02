import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../../domain/entities/province.dart';
import '../../domain/entities/province_defaults.dart';
import '../../domain/usecases/get_preferred_province.dart';
import '../../domain/usecases/get_provinces.dart';
import '../../domain/usecases/save_preferred_province.dart';

/// Estado de la provincia preferida del usuario.
class ProvinceController extends ChangeNotifier {
  ProvinceController({
    required GetProvinces getProvinces,
    required GetPreferredProvince getPreferredProvince,
    required SavePreferredProvince savePreferredProvince,
  })  : _getProvinces = getProvinces,
        _getPreferredProvince = getPreferredProvince,
        _savePreferredProvince = savePreferredProvince;

  final GetProvinces _getProvinces;
  final GetPreferredProvince _getPreferredProvince;
  final SavePreferredProvince _savePreferredProvince;

  List<Province> _provinces = const [];
  Province? _preferredProvince;
  bool _isLoading = false;
  Object? _error;

  List<Province> get provinces => _provinces;
  Province? get preferredProvince => _preferredProvince;
  bool get isLoading => _isLoading;
  Object? get error => _error;

  /// Provincia efectiva para centrar el mapa: la preferida o el fallback.
  Province get effectiveProvince {
    final preferred = _preferredProvince;
    if (preferred != null) return preferred;
    for (final province in _provinces) {
      if (province.id == defaultProvinceId) return province;
    }
    return defaultProvince;
  }

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final provinces = await _getProvinces();
      final preferred = await _getPreferredProvince(provinces);
      _provinces = List.unmodifiable(provinces);
      _preferredProvince = preferred;
    } catch (error, stackTrace) {
      _provinces = const [];
      _preferredProvince = null;
      _error = error;
      developer.log(
        'No se pudieron cargar las provincias: $error',
        name: 'ElClave.Provinces',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retry() => load();

  Future<void> selectProvince(Province province) async {
    await _savePreferredProvince(province);
    _preferredProvince = province;
    notifyListeners();
  }
}

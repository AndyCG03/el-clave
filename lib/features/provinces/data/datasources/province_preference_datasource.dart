import 'package:shared_preferences/shared_preferences.dart';

class ProvincePreferenceDatasource {
  const ProvincePreferenceDatasource(this._preferences);

  static const String preferenceKey = 'preferred_province_id';

  final SharedPreferences _preferences;

  String? readPreferredProvinceId() =>
      _preferences.getString(preferenceKey);

  Future<void> savePreferredProvinceId(String id) async {
    await _preferences.setString(preferenceKey, id);
  }
}

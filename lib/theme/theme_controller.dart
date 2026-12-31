import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gestiona el modo claro/oscuro de la app y lo persiste en las
/// preferencias locales del dispositivo.
class ThemeController extends ValueNotifier<ThemeMode> {
  static const String preferenceKey = 'theme_mode';
  static const String _lightValue = 'light';
  static const String _darkValue = 'dark';

  final SharedPreferences _preferences;

  ThemeController(this._preferences) : super(_readMode(_preferences));

  static ThemeMode _readMode(SharedPreferences preferences) {
    final saved = preferences.getString(preferenceKey);
    return saved == _darkValue ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> setMode(ThemeMode mode) async {
    final normalized = mode == ThemeMode.dark ? ThemeMode.dark : ThemeMode.light;
    if (value != normalized) {
      value = normalized;
    }
    final encoded = normalized == ThemeMode.dark ? _darkValue : _lightValue;
    try {
      await _preferences.setString(preferenceKey, encoded);
    } catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar la preferencia de tema: $error',
        name: 'theme',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

/// Expone el [ThemeController] a través del árbol de widgets.
class ThemeControllerScope extends InheritedNotifier<ThemeController> {
  const ThemeControllerScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<ThemeControllerScope>();
    assert(scope != null, 'No se encontró ThemeControllerScope en el contexto.');
    return scope!.notifier!;
  }
}

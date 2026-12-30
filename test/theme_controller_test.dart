import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:el_clave/theme/theme_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeController', () {
    test('sin preferencia guardada usa ThemeMode.light', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = ThemeController(prefs);

      expect(controller.value, ThemeMode.light);
    });

    test('carga ThemeMode.dark si está guardado', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
      final prefs = await SharedPreferences.getInstance();
      final controller = ThemeController(prefs);

      expect(controller.value, ThemeMode.dark);
    });

    test('un valor inválido cae a ThemeMode.light', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'desconocido'});
      final prefs = await SharedPreferences.getInstance();
      final controller = ThemeController(prefs);

      expect(controller.value, ThemeMode.light);
    });

    test('setMode actualiza el valor y persiste en preferencias', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = ThemeController(prefs);

      await controller.setMode(ThemeMode.dark);
      expect(controller.value, ThemeMode.dark);
      expect(prefs.getString(ThemeController.preferenceKey), 'dark');

      await controller.setMode(ThemeMode.light);
      expect(controller.value, ThemeMode.light);
      expect(prefs.getString(ThemeController.preferenceKey), 'light');
    });
  });
}

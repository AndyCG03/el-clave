import 'package:flutter_test/flutter_test.dart';

import 'package:el_clave/features/home/domain/entities/home_section.dart';
import 'package:el_clave/features/home/presentation/controllers/home_controller.dart';

void main() {
  group('HomeController', () {
    test('inicia en la sección indicada', () {
      final controller = HomeController(initialSection: HomeSection.map);
      expect(controller.current, HomeSection.map);
    });

    test('cambia de sección y notifica solo cuando cambia', () {
      final controller = HomeController();
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.select(HomeSection.profile);
      controller.select(HomeSection.profile);

      expect(controller.current, HomeSection.profile);
      expect(notifications, 1);
    });
  });
}

import 'package:flutter/foundation.dart';

import '../../domain/entities/home_section.dart';

/// Controla la sección activa del shell de la app.
class HomeController extends ChangeNotifier {
  HomeController({HomeSection initialSection = HomeSection.explore})
      : _current = initialSection;

  HomeSection _current;

  HomeSection get current => _current;

  void select(HomeSection section) {
    if (_current == section) return;
    _current = section;
    notifyListeners();
  }
}

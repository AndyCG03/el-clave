import 'package:flutter/material.dart';

import '../../domain/entities/home_section.dart';

extension HomeSectionUi on HomeSection {
  String get label {
    switch (this) {
      case HomeSection.map:
        return 'Mapa';
      case HomeSection.explore:
        return 'Explorar';
      case HomeSection.saved:
        return 'Guardados';
      case HomeSection.profile:
        return 'Perfil';
    }
  }

  IconData get icon {
    switch (this) {
      case HomeSection.map:
        return Icons.map_outlined;
      case HomeSection.explore:
        return Icons.explore_outlined;
      case HomeSection.saved:
        return Icons.favorite_border_rounded;
      case HomeSection.profile:
        return Icons.person_outline_rounded;
    }
  }

  IconData get activeIcon {
    switch (this) {
      case HomeSection.map:
        return Icons.map_rounded;
      case HomeSection.explore:
        return Icons.explore_rounded;
      case HomeSection.saved:
        return Icons.favorite_rounded;
      case HomeSection.profile:
        return Icons.person_rounded;
    }
  }
}

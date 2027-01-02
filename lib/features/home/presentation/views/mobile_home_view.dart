import 'package:flutter/material.dart';

import '../../../../screens/explore_screen.dart';
import '../../../../screens/map_screen.dart';
import '../../../../screens/profile_screen.dart';
import '../../../../screens/saved_screen.dart';
import '../../domain/entities/home_section.dart';
import '../controllers/home_controller.dart';
import '../widgets/home_section_ui.dart';

/// Vista de navegación móvil: barra inferior con 4 secciones.
class MobileHomeView extends StatelessWidget {
  const MobileHomeView({super.key, required this.controller});

  final HomeController controller;

  static const List<HomeSection> _sections = [
    HomeSection.explore,
    HomeSection.map,
    HomeSection.saved,
    HomeSection.profile,
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final index = _sections.indexOf(controller.current);
        return Scaffold(
          body: IndexedStack(
            index: index < 0 ? 0 : index,
            children: const [
              ExploreScreen(),
              MapScreen(),
              SavedScreen(),
              ProfileScreen(),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: index < 0 ? 0 : index,
            onTap: (i) => controller.select(_sections[i]),
            items: [
              for (final section in _sections)
                BottomNavigationBarItem(
                  icon: Icon(section.icon),
                  activeIcon: Icon(section.activeIcon),
                  label: section.label,
                ),
            ],
          ),
        );
      },
    );
  }
}

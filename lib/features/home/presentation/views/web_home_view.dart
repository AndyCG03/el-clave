import 'package:flutter/material.dart';

import '../../../../screens/explore_screen.dart';
import '../../../../screens/profile_screen.dart';
import '../../../../screens/saved_screen.dart';
import '../../../places_map/presentation/controllers/places_map_controller.dart';
import '../../../places_map/presentation/views/web_places_map_view.dart';
import '../../../places_map/places_map_module.dart';
import '../../domain/entities/home_section.dart';
import '../controllers/home_controller.dart';
import '../widgets/web_sidebar.dart';

/// Vista web: barra lateral fija + contenido de la sección activa.
///
/// La sección inicial es el mapa con la lista de lugares integrada.
class WebHomeView extends StatefulWidget {
  const WebHomeView({super.key, required this.controller});

  final HomeController controller;

  @override
  State<WebHomeView> createState() => _WebHomeViewState();
}

class _WebHomeViewState extends State<WebHomeView> {
  late final PlacesMapController _placesMapController;
  final Map<HomeSection, Widget> _views = {};

  @override
  void initState() {
    super.initState();
    _placesMapController = createPlacesMapController();
  }

  @override
  void dispose() {
    _placesMapController.dispose();
    super.dispose();
  }

  Widget _viewFor(HomeSection section) {
    return _views.putIfAbsent(section, () {
      switch (section) {
        case HomeSection.map:
          return WebPlacesMapView(controller: _placesMapController);
        case HomeSection.explore:
          return const ExploreScreen();
        case HomeSection.saved:
          return const SavedScreen();
        case HomeSection.profile:
          return const ProfileScreen();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final current = widget.controller.current;
        final currentIndex = HomeSection.values.indexOf(current);
        return Scaffold(
          body: Row(
            children: [
              WebSidebar(
                current: current,
                onSelected: widget.controller.select,
              ),
              Expanded(
                child: IndexedStack(
                  index: currentIndex,
                  children: [
                    for (final section in HomeSection.values)
                      if (section == current)
                        _viewFor(section)
                      else
                        _views[section] ?? const SizedBox.shrink(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

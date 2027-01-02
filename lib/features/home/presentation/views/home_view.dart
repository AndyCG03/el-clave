import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../domain/entities/home_section.dart';
import '../controllers/home_controller.dart';
import 'mobile_home_view.dart';
import 'web_home_view.dart';

/// Punto de entrada del shell: elige la vista según la plataforma.
class HomeView extends StatefulWidget {
  const HomeView({super.key, this.isWeb});

  /// Permite forzar la plataforma en pruebas; por defecto usa [kIsWeb].
  final bool? isWeb;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final bool _isWeb;
  late final HomeController _controller;

  @override
  void initState() {
    super.initState();
    _isWeb = widget.isWeb ?? kIsWeb;
    _controller = HomeController(
      initialSection: _isWeb ? HomeSection.map : HomeSection.explore,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isWeb) return WebHomeView(controller: _controller);
    return MobileHomeView(controller: _controller);
  }
}

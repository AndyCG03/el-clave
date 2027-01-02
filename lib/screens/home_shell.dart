import 'package:flutter/material.dart';

import '../features/home/presentation/views/home_view.dart';

/// Contenedor principal de la app.
///
/// Delega en [HomeView], que selecciona la vista móvil (barra inferior) o
/// web (barra lateral + mapa con lugares) según la plataforma.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) => const HomeView();
}

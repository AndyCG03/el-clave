import 'package:flutter/material.dart';

/// Estado global y compartido del modo claro/oscuro.
///
/// Tanto `main.dart` (el MaterialApp) como el interruptor de la
/// pantalla de Perfil escuchan/escriben este mismo notifier. Sin esto,
/// el switch de Perfil cambia una variable local que nadie más ve, y
/// ni la UI general ni el mapa (`Theme.of(context).brightness`)
/// se enteran del cambio.
final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.light);

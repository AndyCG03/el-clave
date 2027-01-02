import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:el_clave/features/home/domain/entities/home_section.dart';
import 'package:el_clave/features/home/presentation/widgets/web_sidebar.dart';
import 'package:el_clave/theme/theme_controller.dart';

void main() {
  testWidgets('la barra lateral web muestra secciones y notifica selección',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final theme = ThemeController(prefs);
    HomeSection? selected;

    await tester.pumpWidget(
      ThemeControllerScope(
        controller: theme,
        child: MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          home: Scaffold(
            body: Row(
              children: [
                WebSidebar(
                  current: HomeSection.map,
                  onSelected: (section) => selected = section,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Mapa'), findsOneWidget);
    expect(find.text('Explorar'), findsOneWidget);
    expect(find.text('Guardados'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);

    await tester.tap(find.text('Guardados'));
    expect(selected, HomeSection.saved);
  });
}

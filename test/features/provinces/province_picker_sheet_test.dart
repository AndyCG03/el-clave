import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:el_clave/features/provinces/domain/entities/province.dart';
import 'package:el_clave/features/provinces/presentation/widgets/province_picker_sheet.dart';

const _provinces = [
  Province(id: 'la-habana', name: 'La Habana', lat: 23.1367, lng: -82.3589),
  Province(id: 'artemisa', name: 'Artemisa', lat: 22.8169, lng: -82.7603),
  Province(
    id: 'santiago-de-cuba',
    name: 'Santiago de Cuba',
    lat: 20.0208,
    lng: -75.8296,
  ),
];

void main() {
  testWidgets('muestra provincias, filtra, marca la seleccionada y devuelve la elegida',
      (tester) async {
    Province? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                selected = await showModalBottomSheet<Province>(
                  context: context,
                  builder: (_) => const ProvincePickerSheet(
                    provinces: _provinces,
                    selectedProvinceId: 'la-habana',
                  ),
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Elige tu provincia'), findsOneWidget);
    expect(find.text('La Habana'), findsOneWidget);
    expect(find.text('Artemisa'), findsOneWidget);
    expect(find.text('Santiago de Cuba'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'artem');
    await tester.pump();

    expect(find.text('Artemisa'), findsOneWidget);
    expect(find.text('La Habana'), findsNothing);
    expect(find.text('Santiago de Cuba'), findsNothing);

    await tester.tap(find.text('Artemisa'));
    await tester.pumpAndSettle();

    expect(selected?.id, 'artemisa');
  });

  testWidgets('muestra mensaje cuando no hay provincias disponibles',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProvincePickerSheet(
            provinces: [],
            selectedProvinceId: 'la-habana',
          ),
        ),
      ),
    );

    expect(find.text('No hay provincias disponibles.'), findsOneWidget);
  });
}

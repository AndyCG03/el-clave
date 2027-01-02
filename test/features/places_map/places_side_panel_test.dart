import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:el_clave/features/places_map/domain/entities/map_place.dart';
import 'package:el_clave/features/places_map/presentation/widgets/places_side_panel.dart';

MapPlace _place(String id, String name) => MapPlace(
      id: id,
      name: name,
      lat: 23.13,
      lng: -82.38,
      rating: 4.5,
      distanceMeters: 900,
      availability: MapPlaceAvailability.available,
      hasWifi: true,
      hasPower: true,
      hasAc: false,
      noiseLevel: MapPlaceNoiseLevel.moderate,
      hasSeating: true,
      hasRestroom: false,
      capacity: 15,
      isPrivate: false,
      hasPrinter: false,
      hasProjector: false,
      priceLabel: r'$',
      goodFor: const [MapPlaceActivity.trabajo],
      updatedLabel: 'actualizado recientemente',
      placeholderColorValue: 0xFFE7DEFF,
    );

void main() {
  Widget app(Widget body) => MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: Scaffold(body: body),
      );

  testWidgets('muestra lugares, búsqueda, selección y acciones del lugar',
      (tester) async {
    final places = [_place('1', 'Café Central'), _place('2', 'Estudio Norte')];
    String? query;
    MapPlace? selected;
    MapPlace? detailed;
    MapPlace? directions;

    await tester.pumpWidget(
      app(
        SizedBox(
            width: 380,
            height: 700,
            child: PlacesSidePanel(
              places: places,
              totalCount: places.length,
              loading: false,
              error: null,
              refreshing: false,
              query: '',
              selectedActivities: const {},
              selectedPlace: places.first,
              onQueryChanged: (value) => query = value,
              onToggleActivity: (_) {},
              onSelectPlace: (place) => selected = place,
              onOpenDetail: (place) => detailed = place,
              onDirections: (place) => directions = place,
              onReload: () {},
              onRefresh: () {},
            ),
        ),
      ),
    );

    expect(find.text('Lugares'), findsOneWidget);
    expect(find.text('2 lugares'), findsOneWidget);
    expect(find.text('Café Central'), findsWidgets);
    expect(find.text('Estudio Norte'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'estudio');
    expect(query, 'estudio');

    await tester.tap(find.text('Estudio Norte'));
    expect(selected?.id, '2');

    await tester.tap(find.text('Cómo llegar'));
    expect(directions?.id, '1');

    await tester.tap(find.text('Ver detalle'));
    expect(detailed?.id, '1');
  });

  testWidgets('muestra estado vacío con filtros', (tester) async {
    await tester.pumpWidget(
      app(
        PlacesSidePanel(
          places: const [],
          totalCount: 3,
          loading: false,
          error: null,
          refreshing: false,
          query: 'xyz',
          selectedActivities: const {},
          selectedPlace: null,
          onQueryChanged: (_) {},
          onToggleActivity: (_) {},
          onSelectPlace: (_) {},
          onOpenDetail: (_) {},
          onDirections: (_) {},
          onReload: () {},
          onRefresh: () {},
        ),
      ),
    );

    expect(
      find.text('No hay lugares que coincidan con tu búsqueda.'),
      findsOneWidget,
    );
  });
}

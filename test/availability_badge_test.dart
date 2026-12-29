import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:el_clave/models/place.dart';
import 'package:el_clave/widgets/availability_badge.dart';

void main() {
  for (final availability in Availability.values) {
    testWidgets('muestra la etiqueta de ${availability.name}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AvailabilityBadge(availability: availability)),
        ),
      );

      expect(find.text(availability.label), findsOneWidget);
    });
  }
}

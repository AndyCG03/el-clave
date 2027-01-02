import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/entities/map_place.dart';
import '../mappers/map_place_ui.dart';

class MapPlacePin extends StatelessWidget {
  const MapPlacePin({
    super.key,
    required this.place,
    required this.selected,
  });

  final MapPlace place;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.electricPurple
                : Theme.of(context).colorScheme.surface,
            shape: BoxShape.circle,
            border: Border.all(color: place.availability.color, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            Icons.place_rounded,
            size: 16,
            color: selected ? AppColors.limeGreen : AppColors.electricPurple,
          ),
        ),
      ],
    );
  }
}

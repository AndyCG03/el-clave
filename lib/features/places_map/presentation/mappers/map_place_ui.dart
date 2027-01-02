import 'package:flutter/material.dart';

import '../../../../models/place.dart' as legacy;
import '../../../../theme/app_theme.dart';
import '../../domain/entities/map_place.dart';

extension MapPlaceAvailabilityUi on MapPlaceAvailability {
  Color get color {
    switch (this) {
      case MapPlaceAvailability.available:
        return AppColors.available;
      case MapPlaceAvailability.partial:
        return AppColors.partial;
      case MapPlaceAvailability.unavailable:
        return AppColors.unavailable;
      case MapPlaceAvailability.unknown:
        return AppColors.unknown;
    }
  }

  String get label {
    switch (this) {
      case MapPlaceAvailability.available:
        return 'Disponible';
      case MapPlaceAvailability.partial:
        return 'Parcialmente disponible';
      case MapPlaceAvailability.unavailable:
        return 'No disponible';
      case MapPlaceAvailability.unknown:
        return 'Sin información';
    }
  }

  legacy.Availability get legacyValue {
    switch (this) {
      case MapPlaceAvailability.available:
        return legacy.Availability.available;
      case MapPlaceAvailability.partial:
        return legacy.Availability.partial;
      case MapPlaceAvailability.unavailable:
        return legacy.Availability.unavailable;
      case MapPlaceAvailability.unknown:
        return legacy.Availability.unknown;
    }
  }
}

extension MapPlaceNoiseUi on MapPlaceNoiseLevel {
  String get label {
    switch (this) {
      case MapPlaceNoiseLevel.silent:
        return 'Silencioso';
      case MapPlaceNoiseLevel.low:
        return 'Tranquilo';
      case MapPlaceNoiseLevel.moderate:
        return 'Moderado';
      case MapPlaceNoiseLevel.music:
        return 'Con música';
    }
  }

  legacy.NoiseLevel get legacyValue {
    switch (this) {
      case MapPlaceNoiseLevel.silent:
        return legacy.NoiseLevel.silent;
      case MapPlaceNoiseLevel.low:
        return legacy.NoiseLevel.low;
      case MapPlaceNoiseLevel.moderate:
        return legacy.NoiseLevel.moderate;
      case MapPlaceNoiseLevel.music:
        return legacy.NoiseLevel.music;
    }
  }
}

extension MapPlaceActivityUi on MapPlaceActivity {
  String get label {
    switch (this) {
      case MapPlaceActivity.trabajo:
        return 'Trabajo';
      case MapPlaceActivity.futbol:
        return 'Ver futbol';
      case MapPlaceActivity.estudio:
        return 'Estudio';
      case MapPlaceActivity.reunion:
        return 'Reuniones';
      case MapPlaceActivity.crear:
        return 'Creatividad';
      case MapPlaceActivity.grabar:
        return 'Grabación';
      case MapPlaceActivity.relajarte:
        return 'Relajarte';
      case MapPlaceActivity.otras:
        return 'Otras';
    }
  }

  IconData get icon {
    switch (this) {
      case MapPlaceActivity.trabajo:
        return Icons.laptop_mac_rounded;
      case MapPlaceActivity.futbol:
        return Icons.sports_soccer_rounded;
      case MapPlaceActivity.estudio:
        return Icons.menu_book_rounded;
      case MapPlaceActivity.reunion:
        return Icons.groups_rounded;
      case MapPlaceActivity.crear:
        return Icons.palette_rounded;
      case MapPlaceActivity.grabar:
        return Icons.mic_rounded;
      case MapPlaceActivity.relajarte:
        return Icons.local_cafe_rounded;
      case MapPlaceActivity.otras:
        return Icons.more_horiz_rounded;
    }
  }

  legacy.ActivityTag get legacyValue {
    switch (this) {
      case MapPlaceActivity.trabajo:
        return legacy.ActivityTag.trabajo;
      case MapPlaceActivity.futbol:
        return legacy.ActivityTag.futbol;
      case MapPlaceActivity.estudio:
        return legacy.ActivityTag.estudio;
      case MapPlaceActivity.reunion:
        return legacy.ActivityTag.reunion;
      case MapPlaceActivity.crear:
        return legacy.ActivityTag.crear;
      case MapPlaceActivity.grabar:
        return legacy.ActivityTag.grabar;
      case MapPlaceActivity.relajarte:
        return legacy.ActivityTag.relajarte;
      case MapPlaceActivity.otras:
        return legacy.ActivityTag.otras;
    }
  }
}

extension MapPlaceUi on MapPlace {
  /// Adapta la entidad de dominio al modelo que consume la pantalla de detalle.
  legacy.Place toPlaceModel() {
    return legacy.Place(
      id: id,
      categoryId: categoryId,
      name: name,
      distanceMeters: distanceMeters,
      rating: rating,
      availability: availability.legacyValue,
      hasWifi: hasWifi,
      hasPower: hasPower,
      hasAc: hasAc,
      noise: noiseLevel.legacyValue,
      hasSeating: hasSeating,
      hasRestroom: hasRestroom,
      capacity: capacity,
      isPrivate: isPrivate,
      hasPrinter: hasPrinter,
      hasProjector: hasProjector,
      priceLabel: priceLabel,
      goodFor: goodFor
          .map((activity) => activity.legacyValue)
          .toList(growable: false),
      updatedLabel: updatedLabel,
      lat: lat,
      lng: lng,
      placeholderColor: Color(placeholderColorValue),
    );
  }
}

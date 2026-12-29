import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum Availability { available, partial, unavailable, unknown }

extension AvailabilityX on Availability {
  Color get color {
    switch (this) {
      case Availability.available:
        return AppColors.available;
      case Availability.partial:
        return AppColors.partial;
      case Availability.unavailable:
        return AppColors.unavailable;
      case Availability.unknown:
        return AppColors.unknown;
    }
  }

  String get label {
    switch (this) {
      case Availability.available:
        return 'Disponible';
      case Availability.partial:
        return 'Parcialmente disponible';
      case Availability.unavailable:
        return 'No disponible';
      case Availability.unknown:
        return 'Sin información';
    }
  }
}

enum NoiseLevel { silent, low, moderate, music }

extension NoiseLevelX on NoiseLevel {
  String get label {
    switch (this) {
      case NoiseLevel.silent:
        return 'Silencioso';
      case NoiseLevel.low:
        return 'Tranquilo';
      case NoiseLevel.moderate:
        return 'Moderado';
      case NoiseLevel.music:
        return 'Con música';
    }
  }
}

/// Actividades para las que un lugar puede ser adecuado.
enum ActivityTag { trabajo, futbol, estudio, reunion, crear, grabar, relajarte, otras }

extension ActivityTagX on ActivityTag {
  String get label {
    switch (this) {
      case ActivityTag.trabajo:
        return 'Trabajo';
      case ActivityTag.futbol:
        return 'Ver futbol';
      case ActivityTag.estudio:
        return 'Estudio';
      case ActivityTag.reunion:
        return 'Reuniones';
      case ActivityTag.crear:
        return 'Creatividad';
      case ActivityTag.grabar:
        return 'Grabación';
      case ActivityTag.relajarte:
        return 'Relajarte';
      case ActivityTag.otras:
        return 'Otras';
    }
  }

  IconData get icon {
    switch (this) {
      case ActivityTag.trabajo:
        return Icons.laptop_mac_rounded;
      case ActivityTag.futbol:
        return Icons.sports_soccer_rounded;
      case ActivityTag.estudio:
        return Icons.menu_book_rounded;
      case ActivityTag.reunion:
        return Icons.groups_rounded;
      case ActivityTag.crear:
        return Icons.palette_rounded;
      case ActivityTag.grabar:
        return Icons.mic_rounded;
      case ActivityTag.relajarte:
        return Icons.local_cafe_rounded;
      case ActivityTag.otras:
        return Icons.more_horiz_rounded;
    }
  }
}

class Place {
  final String id;
  final String? categoryId;
  final String name;
  final double distanceMeters;
  final double rating;
  final Availability availability;
  final bool hasWifi;
  final bool hasPower;
  final bool hasAc;
  final NoiseLevel noise;
  final bool hasSeating;
  final bool hasRestroom;
  final int capacity;
  final bool isPrivate;
  final bool hasPrinter;
  final bool hasProjector;
  final String priceLabel;
  final List<ActivityTag> goodFor;
  final String updatedLabel;
  final double lat;
  final double lng;
  final Color placeholderColor;

  const Place({
    required this.id,
    this.categoryId,
    required this.name,
    required this.distanceMeters,
    required this.rating,
    required this.availability,
    required this.hasWifi,
    required this.hasPower,
    required this.hasAc,
    required this.noise,
    required this.hasSeating,
    required this.hasRestroom,
    required this.capacity,
    required this.isPrivate,
    required this.hasPrinter,
    required this.hasProjector,
    required this.priceLabel,
    required this.goodFor,
    required this.updatedLabel,
    required this.lat,
    required this.lng,
    this.placeholderColor = const Color(0xFFE7DEFF),
  });

  String get distanceLabel => distanceMeters < 1000
      ? '${distanceMeters.round()} m'
      : '${(distanceMeters / 1000).toStringAsFixed(1)} km';
}

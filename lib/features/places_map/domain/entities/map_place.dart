/// Disponibilidad de un lugar.
enum MapPlaceAvailability { available, partial, unavailable, unknown }

/// Nivel de ruido del lugar.
enum MapPlaceNoiseLevel { silent, low, moderate, music }

/// Actividad para la que un lugar puede ser adecuado.
enum MapPlaceActivity {
  trabajo,
  futbol,
  estudio,
  reunion,
  crear,
  grabar,
  relajarte,
  otras,
}

/// Entidad de dominio pura para el mapa y la lista de lugares.
///
/// No depende de Flutter, Supabase ni de tipos de la capa de datos.
class MapPlace {
  const MapPlace({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.rating,
    required this.distanceMeters,
    required this.availability,
    required this.hasWifi,
    required this.hasPower,
    required this.hasAc,
    required this.noiseLevel,
    required this.hasSeating,
    required this.hasRestroom,
    required this.capacity,
    required this.isPrivate,
    required this.hasPrinter,
    required this.hasProjector,
    required this.priceLabel,
    required this.goodFor,
    required this.updatedLabel,
    required this.placeholderColorValue,
    this.categoryId,
  });

  final String id;
  final String? categoryId;
  final String name;
  final double lat;
  final double lng;
  final double rating;
  final double distanceMeters;
  final MapPlaceAvailability availability;
  final bool hasWifi;
  final bool hasPower;
  final bool hasAc;
  final MapPlaceNoiseLevel noiseLevel;
  final bool hasSeating;
  final bool hasRestroom;
  final int capacity;
  final bool isPrivate;
  final bool hasPrinter;
  final bool hasProjector;
  final String priceLabel;
  final List<MapPlaceActivity> goodFor;
  final String updatedLabel;
  final int placeholderColorValue;

  String get distanceLabel => distanceMeters < 1000
      ? '${distanceMeters.round()} m'
      : '${(distanceMeters / 1000).toStringAsFixed(1)} km';
}

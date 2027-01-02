import '../../../../models/place.dart' as legacy;
import '../../domain/entities/map_place.dart';

/// Convierte el modelo legado [legacy.Place] a la entidad de dominio.
class MapPlaceMapper {
  const MapPlaceMapper._();

  static MapPlace fromLegacy(legacy.Place place) {
    return MapPlace(
      id: place.id,
      categoryId: place.categoryId,
      name: place.name,
      lat: place.lat,
      lng: place.lng,
      rating: place.rating,
      distanceMeters: place.distanceMeters,
      availability: _availability(place.availability),
      hasWifi: place.hasWifi,
      hasPower: place.hasPower,
      hasAc: place.hasAc,
      noiseLevel: _noise(place.noise),
      hasSeating: place.hasSeating,
      hasRestroom: place.hasRestroom,
      capacity: place.capacity,
      isPrivate: place.isPrivate,
      hasPrinter: place.hasPrinter,
      hasProjector: place.hasProjector,
      priceLabel: place.priceLabel,
      goodFor: place.goodFor.map(_activity).toList(growable: false),
      updatedLabel: place.updatedLabel,
      placeholderColorValue: place.placeholderColor.toARGB32(),
    );
  }

  static MapPlaceAvailability _availability(legacy.Availability value) {
    switch (value) {
      case legacy.Availability.available:
        return MapPlaceAvailability.available;
      case legacy.Availability.partial:
        return MapPlaceAvailability.partial;
      case legacy.Availability.unavailable:
        return MapPlaceAvailability.unavailable;
      case legacy.Availability.unknown:
        return MapPlaceAvailability.unknown;
    }
  }

  static MapPlaceNoiseLevel _noise(legacy.NoiseLevel value) {
    switch (value) {
      case legacy.NoiseLevel.silent:
        return MapPlaceNoiseLevel.silent;
      case legacy.NoiseLevel.low:
        return MapPlaceNoiseLevel.low;
      case legacy.NoiseLevel.moderate:
        return MapPlaceNoiseLevel.moderate;
      case legacy.NoiseLevel.music:
        return MapPlaceNoiseLevel.music;
    }
  }

  static MapPlaceActivity _activity(legacy.ActivityTag value) {
    switch (value) {
      case legacy.ActivityTag.trabajo:
        return MapPlaceActivity.trabajo;
      case legacy.ActivityTag.futbol:
        return MapPlaceActivity.futbol;
      case legacy.ActivityTag.estudio:
        return MapPlaceActivity.estudio;
      case legacy.ActivityTag.reunion:
        return MapPlaceActivity.reunion;
      case legacy.ActivityTag.crear:
        return MapPlaceActivity.crear;
      case legacy.ActivityTag.grabar:
        return MapPlaceActivity.grabar;
      case legacy.ActivityTag.relajarte:
        return MapPlaceActivity.relajarte;
      case legacy.ActivityTag.otras:
        return MapPlaceActivity.otras;
    }
  }
}

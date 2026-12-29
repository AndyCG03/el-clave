import 'dart:typed_data';

import '../models/place.dart';

/// Data-transfer object for Supabase rows. It intentionally contains no
/// Flutter presentation fields such as colors or icons.
class PlaceDto {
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
  final List<ActivityTag> activities;
  final DateTime? updatedAt;
  final double lat;
  final double lng;

  const PlaceDto({
    required this.id, this.categoryId, required this.name, required this.distanceMeters,
    required this.rating, required this.availability, required this.hasWifi,
    required this.hasPower, required this.hasAc, required this.noise,
    required this.hasSeating, required this.hasRestroom, required this.capacity,
    required this.isPrivate, required this.hasPrinter, required this.hasProjector,
    required this.priceLabel, required this.activities, required this.updatedAt,
    required this.lat, required this.lng,
  });

  factory PlaceDto.fromJson(Map<String, dynamic> json) {
    final coordinates = _coordinates(json['location']);
    final rawActivities = json['place_activities'] ?? json['activities'] ?? const [];
    final distance = json['distance_m'] ?? json['distance_meters'] ?? json['distance'] ?? 0;
    return PlaceDto(
      id: '${json['id'] ?? ''}', categoryId: json['category_id']?.toString(), name: '${json['name'] ?? ''}',
      distanceMeters: _double(distance), rating: _double(json['rating_avg'] ?? json['rating']),
      availability: _enumByName(Availability.values, json['availability'], Availability.unknown),
      hasWifi: json['has_wifi'] == true, hasPower: json['has_power'] == true,
      hasAc: json['has_ac'] == true,
      noise: _enumByName(NoiseLevel.values, json['noise_level'], NoiseLevel.moderate),
      hasSeating: json['has_seating'] == true, hasRestroom: json['has_restroom'] == true,
      capacity: (json['capacity'] as num?)?.toInt() ?? 0, isPrivate: json['is_private'] == true,
      hasPrinter: json['has_printer'] == true, hasProjector: json['has_projector'] == true,
      priceLabel: '${json['price_label'] ?? ''}', activities: _activities(rawActivities),
      updatedAt: DateTime.tryParse('${json['updated_at'] ?? ''}'),
      lat: _double(json['lat'] ?? coordinates.$1), lng: _double(json['lng'] ?? coordinates.$2),
    );
  }

  Place toModel() => Place(
    id: id, categoryId: categoryId, name: name, distanceMeters: distanceMeters, rating: rating,
    availability: availability, hasWifi: hasWifi, hasPower: hasPower,
    hasAc: hasAc, noise: noise, hasSeating: hasSeating,
    hasRestroom: hasRestroom, capacity: capacity, isPrivate: isPrivate,
    hasPrinter: hasPrinter, hasProjector: hasProjector, priceLabel: priceLabel,
    goodFor: activities, updatedLabel: updatedAt == null ? 'sin fecha' : 'actualizado recientemente',
    lat: lat, lng: lng,
  );

  static double _double(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
  static T _enumByName<T extends Enum>(List<T> values, dynamic value, T fallback) {
    for (final item in values) { if (item.name == value) return item; }
    return fallback;
  }
  static List<ActivityTag> _activities(dynamic value) => (value as List? ?? const [])
      .map((item) => item is Map ? item['activity'] : item)
      .map((item) => _enumByName(ActivityTag.values, item, ActivityTag.otras)).toList();
  static (dynamic, dynamic) _coordinates(dynamic location) {
    if (location is Map && location['coordinates'] is List) {
      final values = location['coordinates'] as List;
      if (values.length >= 2) return (values[1], values[0]);
    }
    if (location is String) {
      final point = RegExp(
        r'POINT\s*\(\s*([-+\d.eE]+)\s+([-+\d.eE]+)\s*\)',
        caseSensitive: false,
      ).firstMatch(location);
      if (point != null) return (point.group(2), point.group(1));
      final hex = location.trim();
      if (hex.length >= 42 && hex.length.isEven && RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex)) {
        try {
          final bytes = Uint8List.fromList([
            for (var i = 0; i < hex.length; i += 2)
              int.parse(hex.substring(i, i + 2), radix: 16),
          ]);
          final data = ByteData.sublistView(bytes);
          final endian = bytes[0] == 1 ? Endian.little : Endian.big;
          final type = data.getUint32(1, endian);
          var offset = 5;
          if ((type & 0x20000000) != 0) offset += 4;
          final lng = data.getFloat64(offset, endian);
          final lat = data.getFloat64(offset + 8, endian);
          return (lat, lng);
        } catch (_) {}
      }
    }
    return (0, 0);
  }
}

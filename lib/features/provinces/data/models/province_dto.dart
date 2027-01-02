import '../../domain/entities/province.dart';

class ProvinceDto {
  const ProvinceDto({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.cities,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
  final List<String> cities;

  factory ProvinceDto.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? '').toString().trim();
    if (name.isEmpty) {
      throw const FormatException('Provincia sin nombre.');
    }
    final rawId = json['id']?.toString().trim();
    final id = rawId == null || rawId.isEmpty ? _slugify(name) : rawId;
    return ProvinceDto(
      id: id,
      name: name,
      lat: _requiredDouble(json['lat'], 'lat'),
      lng: _requiredDouble(json['lng'], 'lng'),
      cities: _cities(json['cities']),
    );
  }

  Province toEntity() => Province(
        id: id,
        name: name,
        lat: lat,
        lng: lng,
        cities: cities,
      );

  static double _requiredDouble(dynamic value, String field) {
    if (value is num) return value.toDouble();
    final parsed = double.tryParse('$value');
    if (parsed == null) {
      throw FormatException('Provincia sin coordenada "$field" válida.');
    }
    return parsed;
  }

  static List<String> _cities(dynamic value) {
    if (value is! List) return const [];
    return value
        .map((item) => item is Map ? item['name'] : item)
        .map((item) => item?.toString().trim() ?? '')
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  static String _slugify(String value) {
    final normalized = value
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return normalized;
  }
}

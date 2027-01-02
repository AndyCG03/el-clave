/// Provincia de Cuba con su punto de referencia para centrar el mapa.
///
/// Entidad de dominio: no depende de Flutter ni de types de mapas.
class Province {
  const Province({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.cities = const [],
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
  final List<String> cities;
}

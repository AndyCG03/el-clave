import 'province.dart';

/// Provincia usada cuando el usuario aún no eligió preferencia o el
/// catálogo no se pudo cargar.
const String defaultProvinceId = 'la-habana';

const Province defaultProvince = Province(
  id: defaultProvinceId,
  name: 'La Habana',
  lat: 23.1367,
  lng: -82.3589,
);

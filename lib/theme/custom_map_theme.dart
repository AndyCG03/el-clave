import 'package:vector_map_tiles_pmtiles/vector_map_tiles_pmtiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart';

Theme _withPlaceLabels(Theme base, {required bool dark}) {
  final labels = ThemeReader().read({
    'version': 8,
    'layers': [
      {
        'id': 'el-clave-city-and-municipality-labels',
        'type': 'symbol',
        'source': 'protomaps',
        'source-layer': 'places',
        'minzoom': 5,
        'layout': {
          'text-field': ['coalesce', ['get', 'name:es'], ['get', 'name']],
          'text-size': ['interpolate', ['linear'], ['zoom'], 5, 10, 8, 13, 12, 17],
          'text-font': ['Noto Sans Bold'],
        },
        'paint': {
          'text-color': dark ? '#FFFFFF' : '#17202A',
          'text-halo-color': dark ? '#101820' : '#FFFFFF',
          'text-halo-width': 2,
        },
        'filter': ['has', 'name'],
      },
      {
        'id': 'el-clave-road-names',
        'type': 'symbol',
        'source': 'protomaps',
        'source-layer': 'roads',
        'minzoom': 9,
        'layout': {
          'symbol-placement': 'line',
          'text-field': ['coalesce', ['get', 'name:es'], ['get', 'name']],
          'text-size': ['interpolate', ['linear'], ['zoom'], 9, 9, 12, 12],
        },
        'paint': {
          'text-color': dark ? '#D1D5DB' : '#263238',
          'text-halo-color': dark ? '#101820' : '#FFFFFF',
          'text-halo-width': 1.5,
        },
        'filter': ['has', 'name'],
      },
    ],
  });
  return Theme(id: '${base.id}-el-clave-labels', version: base.version, layers: [...base.layers, ...labels.layers]);
}

Theme customLightTheme() => _withPlaceLabels(ProtomapsThemes.lightV4(), dark: false);

/// Tema oscuro - V4 coincide con el schema de tu archivo PMTiles
Theme customDarkTheme() => _withPlaceLabels(ProtomapsThemes.darkV4(), dark: true);

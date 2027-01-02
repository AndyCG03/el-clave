import 'dart:io';
import 'dart:async';
import 'dart:math' as math;
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_map_tiles_pmtiles/vector_map_tiles_pmtiles.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:path_provider/path_provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/places_service.dart';
import '../features/provinces/domain/entities/province.dart';
import '../features/provinces/domain/entities/province_defaults.dart';
import '../features/provinces/presentation/controllers/province_controller.dart';
import '../features/provinces/presentation/province_scope.dart';
import '../features/provinces/presentation/widgets/province_picker_button.dart';
import '../models/place.dart';
import '../theme/app_theme.dart';
import '../theme/custom_map_theme.dart';
import '../services/location_service.dart';
import '../widgets/place_card.dart';
import '../widgets/app_toast.dart';
import 'place_detail_screen.dart';

/// Pantalla de mapa.
///
/// El mapa de Cuba se renderiza localmente desde `assets/maps/cuba_z12.pmtiles`.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  Place? _selected;
  Future<VectorTileProvider>? _tileProviderFuture;
  final MapController _mapController = MapController();
  ProvinceController? _provinceController;
  String? _lastProvinceId;
  Province? _pendingProvince;
  bool _mapReady = false;
  double _rotation = 0;
  bool _locating = false;
  LatLng? _userLocation;
  double _locationAccuracy = 40;
  final LocationService _locationService = LocationService();
  Timer? _connectivityTimer;
  bool _isOnline = true;
  bool _useOnlineMap = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';
  final SupabasePlacesService _placesService = SupabasePlacesService();
  List<Place> _places = const [];

  static const double _provinceZoom = 10.0;
  static final _cubaBounds = LatLngBounds(
    const LatLng(19.80, -85.10),
    const LatLng(23.30, -74.10),
  );
  bool _isInsideCuba(LatLng point) => _cubaBounds.contains(point);

  Province get _effectiveProvince =>
      _provinceController?.effectiveProvince ?? defaultProvince;

  LatLng _provincePoint(Province province) =>
      LatLng(province.lat, province.lng);

  List<Place> get _visiblePlaces {
    // The map is a national view. GPS is used for the user marker and
    // directions, not to hide places outside a 5 km radius.
    return _places;
  }

  @override
  void initState() {
    super.initState();
    _loadPlaces();
    _refreshConnectivity();
    _connectivityTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _refreshConnectivity(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = ProvinceScope.of(context);
    if (!identical(controller, _provinceController)) {
      _provinceController?.removeListener(_handleProvinceChanged);
      _provinceController = controller;
      _lastProvinceId = controller.effectiveProvince.id;
      controller.addListener(_handleProvinceChanged);
    }
    _tileProviderFuture ??= _loadTileProvider(
      _provincePoint(controller.effectiveProvince),
    );
  }

  void _handleProvinceChanged() {
    final province = _provinceController?.effectiveProvince;
    if (province == null || province.id == _lastProvinceId) return;
    _lastProvinceId = province.id;
    _moveCameraToProvince(province);
  }

  void _moveCameraToProvince(Province province) {
    if (!_mapReady) {
      _pendingProvince = province;
      return;
    }
    _mapController.move(_provincePoint(province), _provinceZoom);
    if (mounted && _selected != null) {
      setState(() => _selected = null);
    }
  }

  Future<void> _loadPlaces() async {
    try {
      final places = await _placesService.getAllPlaces();
      developer.log(
        'Map loaded ${places.length} approved places',
        name: 'ElClave.Map',
      );
      if (mounted) setState(() => _places = places);
    } catch (error, stackTrace) {
      developer.log('Map places load failed: $error', name: 'ElClave.Map', error: error, stackTrace: stackTrace);
      if (mounted) setState(() => _places = const []);
    }
  }

  Future<void> _reloadPlaces() async {
    try {
      final places = await _placesService.refreshAllPlaces();
      if (!mounted) return;
      setState(() => _places = places);
      AppToast.show(
        context,
        '${places.length} lugares disponibles en el mapa.',
        type: AppToastType.success,
      );
    } catch (_) {
      if (mounted) {
        AppToast.show(
          context,
          'No se pudieron actualizar los lugares del mapa.',
          type: AppToastType.error,
        );
      }
    }
  }


  Future<void> _refreshConnectivity() async {
    try {
      final result = await InternetAddress.lookup('example.com')
          .timeout(const Duration(seconds: 3));
      final online = result.isNotEmpty && result.first.rawAddress.isNotEmpty;
      if (mounted && online != _isOnline) setState(() => _isOnline = online);
    } catch (_) {
      if (mounted && _isOnline) setState(() => _isOnline = false);
    }
  }

  @override
  void dispose() {
    _provinceController?.removeListener(_handleProvinceChanged);
    _connectivityTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<Place> get _searchResults {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return const [];
    final matches = _places.where((place) {
      final searchable = [
        place.name,
        place.priceLabel,
        ...place.goodFor.map((tag) => tag.label),
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList();
    matches.sort((a, b) {
      final aStarts = a.name.toLowerCase().startsWith(query);
      final bStarts = b.name.toLowerCase().startsWith(query);
      if (aStarts != bStarts) return aStarts ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    return matches;
  }

  void _selectSearchResult(Place place) {
    _searchFocusNode.unfocus();
    setState(() {
      _selected = place;
      _searchQuery = '';
      _searchController.clear();
    });
    _mapController.move(LatLng(place.lat, place.lng), 14);
  }

  Future<void> _centerOnLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final result = await _locationService.getCurrentLocation();
      if (!mounted) return;
      setState(() {
        _userLocation = result.point;
        _locationAccuracy = result.accuracyMeters;
        _locating = false;
      });
      if (_mapReady) {
        if (_isInsideCuba(result.point)) {
          _mapController.move(result.point, 14);
        } else {
          _mapController.move(
            _provincePoint(_effectiveProvince),
            _provinceZoom,
          );
        }
      }
      if (!_isInsideCuba(result.point) && mounted) {
        AppToast.show(context, 'Tu ubicación está fuera de la cobertura del mapa.', type: AppToastType.warning);
      }
    } on LocationFailure catch (failure) {
      if (!mounted) return;
      setState(() => _locating = false);
      if (_mapReady) {
        _mapController.move(_provincePoint(_effectiveProvince), _provinceZoom);
      }
      await _showLocationError(failure.code);
    }
  }

  Future<void> _showLocationError(String code) async {
    final (title, message, action) = switch (code) {
      'service-disabled' => ('Ubicación desactivada', 'Activa el GPS para mostrar tu posición.', 'Abrir ajustes'),
      'permission-denied-forever' => ('Permiso bloqueado', 'Activa el permiso de ubicación en los ajustes de la aplicación.', 'Abrir ajustes'),
      'permission-denied' => ('Permiso necesario', 'Permite el acceso a tu ubicación para centrar el mapa.', 'Entendido'),
      'timeout' => ('Ubicación no disponible', 'No se obtuvo una señal GPS a tiempo.', 'Entendido'),
      _ => ('No se pudo obtener la ubicación', 'El mapa permanece centrado en La Habana.', 'Entendido'),
    };
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (action == 'Abrir ajustes') {
                final settings = code == 'service-disabled'
                    ? Geolocator.openLocationSettings()
                    : Geolocator.openAppSettings();
                settings.then((_) {
                  if (mounted) _centerOnLocation();
                });
              }
            },
            child: Text(action),
          ),
        ],
      ),
    );
  }

  Future<void> _openDirections() async {
    final place = _selected;
    if (place == null) return;
    final destination = '${place.lat},${place.lng}';
    LatLng? origin = _userLocation;
    try {
      final result = await _locationService.getCurrentLocation();
      origin = result.point;
      if (mounted) {
        setState(() {
          _userLocation = result.point;
          _locationAccuracy = result.accuracyMeters;
        });
      }
    } on LocationFailure {
      // Use a destination-only URL when the current position is unavailable.
    }
    final uri = origin == null
        ? Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=$destination',
          )
        : Uri.parse(
            'https://www.google.com/maps/dir/?api=1'
            '&origin=${origin.latitude},${origin.longitude}'
            '&destination=$destination',
          );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Copia `assets/maps/cuba_z12.pmtiles` (empaquetado en la app) a un
  /// archivo real en el almacenamiento local del dispositivo, y
  /// devuelve un [VectorTileProvider] apuntando a esa ruta. Compara
  /// tamaños para no re-copiar en cada arranque si ya está vigente.
  Future<VectorTileProvider> _loadTileProvider(LatLng initialCenter) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final localFile = File('${docsDir.path}/maps/cuba_z12.pmtiles');

    final asset = await rootBundle.load('assets/maps/cuba_z12.pmtiles');
    final assetBytes =
        asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes);
    final localFileIsCurrent =
        await localFile.exists() && await localFile.length() == assetBytes.length;

    if (!localFileIsCurrent) {
      await localFile.parent.create(recursive: true);
      await localFile.writeAsBytes(assetBytes, flush: true);
    }

    final provider = await PmTilesVectorTileProvider.fromSource(localFile.path);
    final cachedProvider = MemoryCacheVectorTileProvider(
      delegate: provider,
      maxSizeBytes: 128 * 1024 * 1024,
    );
    unawaited(_preloadTiles(cachedProvider, initialCenter));
    return cachedProvider;
  }

  Future<void> _preloadTiles(
    VectorTileProvider provider,
    LatLng center,
  ) async {
    for (final zoom in const [8, 10, 12]) {
      final centerTile = _tileFor(center, zoom);
      for (var dx = -1; dx <= 1; dx++) {
        for (var dy = -1; dy <= 1; dy++) {
          final max = 1 << zoom;
          final tile = TileIdentity(
            zoom,
            (centerTile.x + dx) % max,
            centerTile.y + dy,
          );
          if (!tile.isValid()) continue;
          try {
            await provider.provide(tile);
          } catch (_) {}
        }
      }
    }
  }

  TileIdentity _tileFor(LatLng point, int zoom) {
    final n = 1 << zoom;
    final x = ((point.longitude + 180) / 360 * n).floor();
    final latitude = point.latitude * math.pi / 180;
    final y = ((1 - math.log(math.tan(latitude) + 1 / math.cos(latitude)) / math.pi) / 2 * n).floor();
    return TileIdentity(zoom, x, y);
  }

  Future<Directory> _tileCacheDirectory() async {
    final directory = await getApplicationSupportDirectory();
    final cache = Directory(
      '${directory.path}${Platform.pathSeparator}vector_tiles',
    );
    await cache.create(recursive: true);
    return cache;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provinceController = ProvinceScope.of(context);
    final preferredProvince = provinceController.effectiveProvince;

    return SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            child: FutureBuilder<VectorTileProvider>(
              future: _tileProviderFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done && !_useOnlineMap) {
                  return const ColoredBox(
                    color: Color(0xFF101820),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.limeGreen),
                    ),
                  );
                }

                if (!_useOnlineMap && (snapshot.hasError || !snapshot.hasData)) {
                  return ColoredBox(
                    color: const Color(0xFFF8F8F5),
                    child: _fallbackLabel(context, snapshot.error),
                  );
                }

                final providerMaxZoom = snapshot.data?.maximumZoom.toDouble() ?? 12;
                // The bundled PMTiles archive ends at z12. Online OSM tiles
                // support a closer view, so only the local mode keeps z12.
                final effectiveMaxZoom = _useOnlineMap
                    ? 19.0
                    : math.min(12.0, providerMaxZoom);
                final effectiveMinZoom = math.min(8.0, effectiveMaxZoom);
                final effectiveInitialZoom = math.max(
                  effectiveMinZoom,
                  _useOnlineMap ? 14.0 : math.min(12.0, effectiveMaxZoom),
                );
                final provinceInitialZoom = math.min(
                  _provinceZoom,
                  effectiveMaxZoom,
                );
                final initialZoom =
                    provinceController.preferredProvince != null
                        ? provinceInitialZoom
                        : effectiveInitialZoom;

                return RepaintBoundary(
                  child: FlutterMap(
                  key: const ValueKey('havana-map'),
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _provincePoint(preferredProvince),
                    initialZoom: initialZoom,
                    minZoom: effectiveMinZoom,
                    maxZoom: effectiveMaxZoom,
                    backgroundColor: const Color(0xFFF8F8F5),
                    onMapReady: () {
                      _mapReady = true;
                      final pending = _pendingProvince;
                      if (pending != null) {
                        _pendingProvince = null;
                        _moveCameraToProvince(pending);
                      }
                    },
                    onTap: (_, __) {
                      if (_selected != null) setState(() => _selected = null);
                    },
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.drag |
                          InteractiveFlag.flingAnimation |
                          InteractiveFlag.pinchMove |
                          InteractiveFlag.pinchZoom |
                          InteractiveFlag.rotate,
                      pinchZoomWinGestures: MultiFingerGesture.pinchZoom,
                    ),
                    onPositionChanged: (camera, _) {
                      if ((camera.rotation - _rotation).abs() > 0.1 && mounted) {
                        setState(() => _rotation = camera.rotation);
                      }
                    },
                  ),
                  children: [
                    if (_useOnlineMap)
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.devisisoft.elclave',
                        maxZoom: 19,
                      )
                    else
                      VectorTileLayer(
                      // key fuerza a recrear todo el layer (y su cache
                      // interno de tiles rasterizados) cuando cambia el
                      // brillo — sin esto, el paquete puede seguir
                      // sirviendo tiles ya pintados con el tema viejo.
                      key: ValueKey(isDark),
                      theme: isDark ? customDarkTheme() : customLightTheme(),
                      tileProviders: TileProviders({'protomaps': snapshot.data!}),
                      cacheFolder: _tileCacheDirectory,
                      fileCacheTtl: const Duration(days: 365),
                      fileCacheMaximumSizeInBytes: 512 * 1024 * 1024,
                      memoryTileCacheMaxSize: 64 * 1024 * 1024,
                      memoryTileDataCacheMaxSize: 96,
                      textCacheMaxSize: 1000,
                      concurrency: 4,
                      maximumTileSubstitutionDifference: 3,
                      showTileDebugInfo: false,
                      logCacheStats: false,
                      // El PMTiles contiene MVT vectoriales. El modo por
                      // defecto del paquete es raster; hay que forzar
                      // 'vector' para que se procesen symbol layers
                      // (texto: nombres de calles, municipios, lugares).
                      layerMode: VectorTileLayerMode.vector,
                      ),
                    MarkerLayer(markers: [
                      for (final place in _visiblePlaces)
                        Marker(
                          point: LatLng(place.lat, place.lng),
                          width: 48,
                          height: 48,
                          child: GestureDetector(
                            onTap: () => setState(() => _selected = place),
                            child: _MapPin(place: place, selected: _selected?.id == place.id),
                          ),
                        ),
                    ]),
                    if (_userLocation != null && _isInsideCuba(_userLocation!)) ...[
                      CircleLayer(circles: [
                        CircleMarker(
                          point: _userLocation!,
                          radius: _locationAccuracy,
                          useRadiusInMeter: true,
                          color: Colors.blue.withValues(alpha: 0.16),
                          borderColor: Colors.blue.withValues(alpha: 0.45),
                          borderStrokeWidth: 1.5,
                        ),
                      ]),
                      MarkerLayer(markers: [
                        Marker(
                          point: _userLocation!,
                          width: 32,
                          height: 32,
                          child: const _UserLocationMarker(),
                        ),
                      ]),
                    ],
                  ],
                ),
                );
              },
            ),
          ),

          if (!_isOnline)
            Positioned(
              left: 20,
              bottom: _selected == null ? 20 : 112,
              child: const _MapStatus(),
            ),

          // Header
          Positioned(
            top: 12,
            left: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, color: AppColors.gray, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            onChanged: (value) => setState(() => _searchQuery = value),
                            decoration: const InputDecoration(
                              hintText: 'Buscar lugares en el mapa',
                              border: InputBorder.none,
                              isCollapsed: true,
                            ),
                            textInputAction: TextInputAction.search,
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          IconButton(
                            tooltip: 'Limpiar búsqueda',
                            icon: const Icon(Icons.close_rounded, size: 19),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                      ],
                    ),
                  ),
                if (_searchQuery.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _SearchResults(
                    results: _searchResults,
                    onSelected: _selectSearchResult,
                  ),
                ],
              ],
            ),
          ),

          Positioned(
            right: 20,
            top: 86,
            child: _CompassButton(
              rotation: _rotation,
              onTap: () => _mapController.rotate(0),
            ),
          ),

          Positioned(
            left: 20,
            right: 86,
            top: 86,
            child: Row(
              children: [
                Material(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  elevation: 3,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      final online = !_useOnlineMap;
                      setState(() => _useOnlineMap = online);
                      // MapOptions applies the new maxZoom on the next frame.
                      // Move afterward so switching modes also exposes the
                      // online close-up range immediately.
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted || !_mapReady) return;
                        final center = _mapController.camera.center;
                        _mapController.move(center, online ? 14 : 12);
                      });
                      AppToast.show(
                        context,
                        online ? 'Mapa online activado. Zoom máximo: 19.' : 'Mapa local activado. Zoom máximo: 12.',
                        type: AppToastType.info,
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_useOnlineMap ? Icons.public_rounded : Icons.offline_bolt_rounded, size: 18),
                          const SizedBox(width: 6),
                          Text(_useOnlineMap ? 'Online' : 'Local'),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Flexible(child: ProvincePickerButton()),
              ],
            ),
          ),

          Positioned(
            right: 20,
            bottom: _selected == null ? 20 : 112,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _RoundIconButton(
                  icon: Icons.refresh_rounded,
                  onTap: _reloadPlaces,
                ),
                const SizedBox(height: 12),
                _RoundIconButton(
                  icon: _locating
                      ? Icons.hourglass_top_rounded
                      : (_userLocation == null
                          ? Icons.my_location_rounded
                          : Icons.my_location),
                  onTap: _centerOnLocation,
                ),
              ],
            ),
          ),

          if (_selected != null)
            Positioned(
              right: 20,
              bottom: 112,
              child: FloatingActionButton.extended(
                heroTag: 'directions',
                backgroundColor: AppColors.limeGreen,
                foregroundColor: AppColors.charcoal,
                onPressed: _openDirections,
                icon: const Icon(Icons.directions_rounded),
                label: const Text('Cómo llegar'),
              ),
            ),

          // Tarjeta flotante del lugar seleccionado
          if (_selected != null)
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: PlaceCard(
                place: _selected!,
                width: double.infinity,
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => PlaceDetailScreen(place: _selected!)));
                },
              ),
            ),
        ],
      ),
    );
  }

  /// Se muestra solo si falla la copia/lectura del .pmtiles local
  /// (por ejemplo, si el asset no está presente en el build).
  Widget _fallbackLabel(BuildContext context, Object? error) => Stack(
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                error == null
                    ? 'Mapa vectorial local no disponible'
                    : 'No se pudo cargar el mapa local',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.limeGreen, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      );
}

class _MapStatus extends StatelessWidget {
  const _MapStatus();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(100)),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.layers_rounded, size: 15, color: AppColors.limeGreen),
          SizedBox(width: 6),
          Text('Cuba offline'),
        ]),
      );
}

class _SearchResults extends StatelessWidget {
  final List<Place> results;
  final ValueChanged<Place> onSelected;

  const _SearchResults({required this.results, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    return Material(
      color: surface,
      elevation: 4,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: results.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No results found',
                  style: TextStyle(color: AppColors.gray)),
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: results.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor,
                ),
                itemBuilder: (context, index) {
                  final place = results[index];
                  return InkWell(
                    onTap: () => onSelected(place),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 13),
                      child: Row(
                        children: [
                          Icon(Icons.place_rounded,
                              color: place.availability.color, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(place.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 3),
                                Text(place.distanceLabel,
                                    style: const TextStyle(
                                        color: AppColors.gray, fontSize: 12)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: AppColors.gray),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _MapPin extends StatelessWidget {
  final Place place;
  final bool selected;
  const _MapPin({required this.place, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected ? AppColors.electricPurple : Theme.of(context).colorScheme.surface,
            shape: BoxShape.circle,
            border: Border.all(color: place.availability.color, width: 3),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 3)),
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

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Icon(icon, color: AppColors.electricPurple, size: 20),
      ),
    );
  }
}

/// Pinta un lienzo estilizado de respaldo con puntos, líneas y rutas
/// (lenguaje gráfico de la marca), usado solo si el mapa vectorial no
/// pudo cargarse.
class _CompassButton extends StatelessWidget {
  final double rotation;
  final VoidCallback onTap;

  const _CompassButton({required this.rotation, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            width: 42,
            height: 42,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Align(
                  alignment: Alignment.topCenter,
                  child: Text('N', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.red)),
                ),
                const Align(
                  alignment: Alignment.bottomCenter,
                  child: Text('S', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700)),
                ),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('W', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700)),
                ),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text('E', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700)),
                ),
                Transform.rotate(
                  angle: -rotation * 3.141592653589793 / 180,
                  child: const Icon(Icons.navigation_rounded, color: Colors.red, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UserLocationMarker extends StatelessWidget {
  const _UserLocationMarker();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Tu ubicación actual',
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: const Color(0xFF1689FF),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(
              color: Colors.black45,
              blurRadius: 7,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }
}


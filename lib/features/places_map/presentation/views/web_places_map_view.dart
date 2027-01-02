import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../screens/place_detail_screen.dart';
import '../../../../services/location_service.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/app_toast.dart';
import '../../../provinces/domain/entities/province.dart';
import '../../../provinces/domain/entities/province_defaults.dart';
import '../../../provinces/presentation/controllers/province_controller.dart';
import '../../../provinces/presentation/province_scope.dart';
import '../../../provinces/presentation/widgets/province_picker_button.dart';
import '../../domain/entities/map_place.dart';
import '../controllers/places_map_controller.dart';
import '../mappers/map_place_ui.dart';
import '../widgets/map_compass_button.dart';
import '../widgets/map_place_pin.dart';
import '../widgets/map_round_button.dart';
import '../widgets/places_side_panel.dart';

/// Vista web del mapa con la lista de lugares integrada al lado.
///
/// Usa OpenStreetMap online (la web no dispone del PMTiles local) y
/// comparte la selección entre marcadores y panel lateral.
class WebPlacesMapView extends StatefulWidget {
  const WebPlacesMapView({super.key, required this.controller});

  final PlacesMapController controller;

  @override
  State<WebPlacesMapView> createState() => _WebPlacesMapViewState();
}

class _WebPlacesMapViewState extends State<WebPlacesMapView> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();

  ProvinceController? _provinceController;
  String? _lastProvinceId;
  Province? _pendingProvince;
  bool _mapReady = false;
  double _rotation = 0;
  bool _locating = false;
  LatLng? _userLocation;
  double _locationAccuracy = 40;

  static const double _provinceZoom = 10.0;
  static const double _placeZoom = 14.0;
  static final LatLngBounds _cubaBounds = LatLngBounds(
    const LatLng(19.80, -85.10),
    const LatLng(23.30, -74.10),
  );

  PlacesMapController get _controller => widget.controller;

  Province get _effectiveProvince =>
      _provinceController?.effectiveProvince ?? defaultProvince;

  bool _isInsideCuba(LatLng point) => _cubaBounds.contains(point);

  LatLng _provincePoint(Province province) =>
      LatLng(province.lat, province.lng);

  @override
  void initState() {
    super.initState();
    _controller.load();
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
  }

  @override
  void dispose() {
    _provinceController?.removeListener(_handleProvinceChanged);
    super.dispose();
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
    _controller.selectPlace(null);
  }

  void _selectPlace(MapPlace place) {
    _controller.selectPlace(place.id);
    if (_mapReady) {
      _mapController.move(LatLng(place.lat, place.lng), _placeZoom);
    }
  }

  void _openDetail(MapPlace place) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlaceDetailScreen(place: place.toPlaceModel()),
      ),
    );
  }

  Future<void> _openDirections(MapPlace place) async {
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
      // Se abre Google Maps solo con el destino si no hay ubicación actual.
    }
    final destination = '${place.lat},${place.lng}';
    final uri = origin == null
        ? Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=$destination',
          )
        : Uri.parse(
            'https://www.google.com/maps/dir/?api=1'
            '&origin=${origin.latitude},${origin.longitude}'
            '&destination=$destination',
          );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      AppToast.show(
        context,
        'No se pudo abrir Google Maps.',
        type: AppToastType.error,
      );
    }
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
          _mapController.move(result.point, _placeZoom);
        } else {
          _mapController.move(_provincePoint(_effectiveProvince), _provinceZoom);
        }
      }
      if (!_isInsideCuba(result.point) && mounted) {
        AppToast.show(
          context,
          'Tu ubicación está fuera de la cobertura del mapa.',
          type: AppToastType.warning,
        );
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
      'service-disabled' => (
          'Ubicación desactivada',
          'Activa el GPS para mostrar tu posición.',
          'Abrir ajustes',
        ),
      'permission-denied-forever' => (
          'Permiso bloqueado',
          'Activa el permiso de ubicación en los ajustes del navegador.',
          'Abrir ajustes',
        ),
      'permission-denied' => (
          'Permiso necesario',
          'Permite el acceso a tu ubicación para centrar el mapa.',
          'Entendido',
        ),
      'timeout' => (
          'Ubicación no disponible',
          'No se obtuvo una señal GPS a tiempo.',
          'Entendido',
        ),
      _ => (
          'No se pudo obtener la ubicación',
          'El mapa permanece centrado en tu provincia.',
          'Entendido',
        ),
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

  Future<void> _refreshPlaces() async {
    final ok = await _controller.refresh();
    if (!mounted) return;
    if (ok) {
      AppToast.show(
        context,
        '${_controller.places.length} lugares disponibles en el mapa.',
        type: AppToastType.success,
      );
    } else {
      AppToast.show(
        context,
        'No se pudieron actualizar los lugares del mapa.',
        type: AppToastType.error,
      );
    }
  }

  Future<void> _openAttribution() async {
    await launchUrl(
      Uri.parse('https://www.openstreetmap.org/copyright'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provinceController = ProvinceScope.of(context);
    final preferredProvince = provinceController.effectiveProvince;
    final initialZoom = provinceController.preferredProvince != null
        ? _provinceZoom
        : _placeZoom;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final map = _buildMapArea(
              context,
              preferredProvince: preferredProvince,
              initialZoom: initialZoom,
            );
            final panel = ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => PlacesSidePanel(
                places: _controller.filteredPlaces,
                totalCount: _controller.totalCount,
                loading: _controller.isLoading,
                error: _controller.error,
                refreshing: _controller.isRefreshing,
                query: _controller.query,
                selectedActivities: _controller.selectedActivities,
                selectedPlace: _controller.selectedPlace,
                onQueryChanged: _controller.setQuery,
                onToggleActivity: _controller.toggleActivity,
                onSelectPlace: _selectPlace,
                onOpenDetail: _openDetail,
                onDirections: _openDirections,
                onReload: _controller.retry,
                onRefresh: _refreshPlaces,
              ),
            );
            if (constraints.maxWidth >= 720) {
              final panelWidth =
                  (constraints.maxWidth * 0.38).clamp(320.0, 400.0).toDouble();
              return Row(
                children: [
                  Expanded(child: map),
                  const SizedBox(width: 16),
                  SizedBox(width: panelWidth, child: panel),
                ],
              );
            }
            return Column(
              children: [
                Expanded(flex: 5, child: map),
                const SizedBox(height: 12),
                Expanded(flex: 6, child: panel),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMapArea(
    BuildContext context, {
    required Province preferredProvince,
    required double initialZoom,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          Positioned.fill(
            child: _buildFlutterMap(
              context,
              preferredProvince: preferredProvince,
              initialZoom: initialZoom,
            ),
          ),
          const Positioned(
            top: 16,
            left: 16,
            child: ProvincePickerButton(),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: MapCompassButton(
              rotation: _rotation,
              onTap: () => _mapController.rotate(0),
            ),
          ),
          Positioned(
            bottom: 16,
            right: 16,
            child: MapRoundButton(
              icon: _locating
                  ? Icons.hourglass_top_rounded
                  : (_userLocation == null
                      ? Icons.my_location_rounded
                      : Icons.my_location),
              tooltip: 'Mi ubicación',
              onTap: _centerOnLocation,
            ),
          ),
          Positioned(
            left: 16,
            bottom: 16,
            child: _MapAttribution(onTap: _openAttribution),
          ),
        ],
      ),
    );
  }

  Widget _buildFlutterMap(
    BuildContext context, {
    required Province preferredProvince,
    required double initialZoom,
  }) {
    return FlutterMap(
      key: const ValueKey('web-places-map'),
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _provincePoint(preferredProvince),
        initialZoom: initialZoom,
        minZoom: 8,
        maxZoom: 19,
        backgroundColor: const Color(0xFFF8F8F5),
        onMapReady: () {
          _mapReady = true;
          final pending = _pendingProvince;
          if (pending != null) {
            _pendingProvince = null;
            _moveCameraToProvince(pending);
          }
        },
        onTap: (_, __) => _controller.selectPlace(null),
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
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.devisisoft.elclave',
          maxZoom: 19,
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final places = _controller.filteredPlaces;
            final selectedId = _controller.selectedPlaceId;
            return MarkerLayer(
              markers: [
                for (final place in places)
                  Marker(
                    point: LatLng(place.lat, place.lng),
                    width: 48,
                    height: 48,
                    child: GestureDetector(
                      onTap: () => _controller.selectPlace(place.id),
                      child: MapPlacePin(
                        place: place,
                        selected: selectedId == place.id,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (_userLocation != null && _isInsideCuba(_userLocation!)) ...[
          CircleLayer(
            circles: [
              CircleMarker(
                point: _userLocation!,
                radius: _locationAccuracy,
                useRadiusInMeter: true,
                color: Colors.blue.withValues(alpha: 0.16),
                borderColor: Colors.blue.withValues(alpha: 0.45),
                borderStrokeWidth: 1.5,
              ),
            ],
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: _userLocation!,
                width: 32,
                height: 32,
                child: const _UserLocationMarker(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _MapAttribution extends StatelessWidget {
  const _MapAttribution({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context)
          .colorScheme
          .surface
          .withValues(alpha: 0.88),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            '© OpenStreetMap',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.gray,
              fontWeight: FontWeight.w500,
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

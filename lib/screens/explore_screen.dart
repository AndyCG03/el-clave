import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' show Distance, LatLng, LengthUnit;

import '../data/places_service.dart';
import '../models/place.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';
import '../widgets/brand_logo.dart';
import '../widgets/branded_loader.dart';
import '../widgets/place_card.dart';
import 'filters_screen.dart';
import 'place_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _service = SupabasePlacesService();
  final Set<ActivityTag> _quickActivities = {};
  PlaceFilters _filters = const PlaceFilters();
  List<Place> _allPlaces = const [];
  List<Place> _nearbyPlaces = const [];
  LatLng? _currentPoint;
  double _nearbyDistanceKm = 5;
  bool _locationAvailable = false;
  bool _loadingAll = true;
  bool _loadingNearby = false;
  bool _showCached = false;
  Object? _error;
  Object? _nearbyError;
  late final Future<List<Map<String, dynamic>>> _categories =
      _service.getCategories();

  @override
  void initState() {
    super.initState();
    _checkLocationState();
    _loadAllPlaces();
  }

  Future<void> _checkLocationState() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    final permission = await Geolocator.checkPermission();
    if (mounted) {
      setState(() => _locationAvailable =
          enabled && permission == LocationPermission.always ||
              enabled && permission == LocationPermission.whileInUse);
    }
  }

  List<Place> _applyFilters(List<Place> source) => source.where((place) {
        final selectedActivities = {
          ..._filters.activities,
          ..._quickActivities
        };
        final activityMatches = selectedActivities.isEmpty ||
            place.goodFor.any(selectedActivities.contains);
        final amenityMatches = _filters.amenities.isEmpty ||
            _filters.amenities.any((item) => switch (item) {
                  'wifi' => place.hasWifi,
                  'power' => place.hasPower,
                  'ac' => place.hasAc,
                  'seating' => place.hasSeating,
                  'restroom' => place.hasRestroom,
                  'printer' => place.hasPrinter,
                  'projector' => place.hasProjector,
                  _ => false,
                });
        final noiseMatches = _filters.noiseLevels.isEmpty ||
            _filters.noiseLevels.contains(place.noise.name);
        final privacyMatches =
            _filters.isPrivate == null || place.isPrivate == _filters.isPrivate;
        final categoryMatches = _filters.categoryId == null ||
            place.categoryId == _filters.categoryId;
        return activityMatches &&
            amenityMatches &&
            noiseMatches &&
            privacyMatches &&
            categoryMatches;
      }).toList();

  List<Place> get _filteredAllPlaces => _applyFilters(_allPlaces);

  List<Place> get _filteredNearbyPlaces {
    final source = _applyFilters(_nearbyPlaces);
    final point = _currentPoint;
    if (point == null) return source;
    const distance = Distance();
    return source
        .where((place) =>
            distance.as(
                LengthUnit.Kilometer, point, LatLng(place.lat, place.lng)) <=
            _nearbyDistanceKm)
        .toList();
  }

  Future<void> _loadAllPlaces({bool forceFresh = false}) async {
    setState(() {
      _loadingAll = true;
      _error = null;
    });
    try {
      final places = await (forceFresh
          ? _service.refreshAllPlaces()
          : _service.getAllPlaces());
      if (!mounted) return;
      setState(() {
        _allPlaces = places;
        _showCached = _service.lastResultWasCached;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loadingAll = false);
    }
  }

  Future<void> _loadNearbyPlaces() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted) {
        AppToast.show(context,
            'Activa los servicios de ubicación para buscar lugares cercanos.',
            type: AppToastType.warning);
      }
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      if (!mounted) return;
      final continueRequest = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              icon: const Icon(Icons.location_on_outlined),
              title: const Text('Permiso de ubicación'),
              content: Text(
                'Usaremos tu ubicación únicamente para ordenar y mostrar lugares '
                'dentro de ${_nearbyDistanceKm.toStringAsFixed(0)} km.',
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Ahora no')),
                FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Continuar')),
              ],
            ),
          ) ??
          false;
      if (!continueRequest) return;
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        AppToast.show(
            context, 'La búsqueda cercana necesita acceso a tu ubicación.',
            type: AppToastType.warning);
      }
      return;
    }
    setState(() {
      _loadingNearby = true;
      _nearbyError = null;
    });
    try {
      final location = await LocationService().getCurrentLocation();
      final places = await _service.getNearbyPlacesAt(
        location.point,
        radiusMeters: (_nearbyDistanceKm * 1000).round(),
      );
      if (!mounted) return;
      setState(() {
        _nearbyPlaces = places;
        _currentPoint = location.point;
        _locationAvailable = true;
        _showCached = _service.lastResultWasCached;
      });
    } on LocationFailure catch (error) {
      if (!mounted) return;
      AppToast.show(
          context,
          error.code == 'service-disabled'
              ? 'Activa los servicios de ubicación del dispositivo.'
              : 'No se pudo obtener tu ubicación actual.',
          type: AppToastType.warning);
    } catch (error) {
      if (mounted) {
        setState(() => _nearbyError = error);
        AppToast.show(
          context,
          'No se pudieron actualizar los lugares cercanos.',
          type: AppToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _loadingNearby = false);
    }
  }

  Future<void> _openFilters() async {
    final result = await Navigator.of(context).push<PlaceFilters>(
        MaterialPageRoute(
            builder: (_) => FiltersScreen(
                initial: _filters, categoriesFuture: _categories)));
    if (result != null && mounted) setState(() => _filters = result);
  }

  void _clearFilters() {
    setState(() {
      _filters = const PlaceFilters();
      _quickActivities.clear();
    });
  }

  Future<void> _refreshAllPlaces() => _loadAllPlaces(forceFresh: true);

  @override
  Widget build(BuildContext context) {
    final allPlaces = _filteredAllPlaces;
    final nearbyPlaces = _filteredNearbyPlaces;
    final filtersActive = !_filters.isEmpty || _quickActivities.isNotEmpty;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refreshAllPlaces,
        color: AppColors.charcoal,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const BrandLogo(height: 26),
                const Spacer(),
                IconButton(
                    onPressed: _openFilters,
                    icon: const Icon(Icons.tune_rounded),
                    style: IconButton.styleFrom(
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest)),
              ]),
              const SizedBox(height: 20),
              Text('¿Qué necesitas hacer hoy?',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              const Text('Todos los lugares publicados.',
                  style: TextStyle(color: AppColors.gray, fontSize: 14)),
              const SizedBox(height: 16),
              SizedBox(
                  height: 54,
                  child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: ActivityTag.values.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final tag = ActivityTag.values[index];
                        return SizedBox(
                          height: 42,
                          child: FilterChip(
                            label: Text(tag.label),
                            avatar: Icon(tag.icon, size: 16),
                            selected: _quickActivities.contains(tag),
                            showCheckmark: false,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onSelected: (selected) => setState(() {
                              if (selected) {
                                _quickActivities.add(tag);
                              } else {
                                _quickActivities.remove(tag);
                              }
                            }),
                          ),
                        );
                      })),
              const SizedBox(height: 12),
              Row(children: [
                Text('Todos los lugares',
                    style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                if (filtersActive)
                  TextButton.icon(
                      onPressed: _clearFilters,
                      icon: const Icon(Icons.filter_alt_off_rounded, size: 17),
                      label: const Text('Limpiar filtros')),
              ]),
              const SizedBox(height: 8),
              if (_showCached)
                Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text('Mostrando datos guardados en caché.',
                        style: Theme.of(context).textTheme.bodySmall)),
              SizedBox(
                height: 292,
                child: _loadingAll
                    ? const Center(child: BrandedLoader())
                    : _error != null
                        ? Center(
                            child: TextButton(
                                onPressed: _loadAllPlaces,
                                child: const Text(
                                    'No se pudieron cargar. Reintentar')))
                        : allPlaces.isEmpty
                            ? const Center(
                                child: Text(
                                    'No hay lugares que coincidan con los filtros.'))
                            : ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: allPlaces.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, index) => PlaceCard(
                                    place: allPlaces[index],
                                    onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                            builder: (_) => PlaceDetailScreen(
                                                place: allPlaces[index]))))),
              ),
              const SizedBox(height: 28),
              Text('Lugares cercanos',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              if (!_locationAvailable)
                SizedBox(
                  height: _loadingNearby ? 292 : null,
                  width: double.infinity,
                  child: _loadingNearby
                      ? const Center(child: BrandedLoader())
                      : OutlinedButton.icon(
                          
                          onPressed: _loadNearbyPlaces,
                          icon: const Icon(Icons.location_on_outlined),
                          label: const Text('Activar ubicación'),
                        ),
                )
              else if (_nearbyError != null)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _loadingNearby ? null : _loadNearbyPlaces,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('No se pudo cargar. Reintentar'),
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButton<double>(
                            isExpanded: true,
                            value: _nearbyDistanceKm,
                            hint: const Text('Distancia máxima'),
                            items: const [
                              DropdownMenuItem(
                                  value: 1, child: Text('Hasta 1 km')),
                              DropdownMenuItem(
                                  value: 3, child: Text('Hasta 3 km')),
                              DropdownMenuItem(
                                  value: 5, child: Text('Hasta 5 km')),
                              DropdownMenuItem(
                                  value: 10, child: Text('Hasta 10 km')),
                              DropdownMenuItem(
                                  value: 25, child: Text('Hasta 25 km')),
                            ],
                            onChanged: _loadingNearby
                                ? null
                                : (value) => setState(
                                    () => _nearbyDistanceKm = value ?? 5),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: _loadingNearby ? null : _loadNearbyPlaces,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Actualizar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 292,
                      child: _loadingNearby
                          ? const Center(child: BrandedLoader())
                          : nearbyPlaces.isEmpty
                              ? const Center(
                                  child: Text(
                                      'No hay lugares cercanos con estos filtros.'))
                              : ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: nearbyPlaces.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 12),
                                  itemBuilder: (context, index) => PlaceCard(
                                    place: nearbyPlaces[index],
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => PlaceDetailScreen(
                                            place: nearbyPlaces[index]),
                                      ),
                                    ),
                                  ),
                                ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

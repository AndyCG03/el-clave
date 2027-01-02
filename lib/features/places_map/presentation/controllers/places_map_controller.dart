import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../../domain/entities/map_place.dart';
import '../../domain/usecases/get_map_places.dart';
import '../../domain/usecases/refresh_map_places.dart';
import '../mappers/map_place_ui.dart';

/// Estado de la vista web de mapa + lugares.
class PlacesMapController extends ChangeNotifier {
  PlacesMapController({
    required GetMapPlaces getMapPlaces,
    required RefreshMapPlaces refreshMapPlaces,
  })  : _getMapPlaces = getMapPlaces,
        _refreshMapPlaces = refreshMapPlaces;

  final GetMapPlaces _getMapPlaces;
  final RefreshMapPlaces _refreshMapPlaces;

  List<MapPlace> _places = const [];
  bool _isLoading = false;
  bool _isRefreshing = false;
  Object? _error;
  String _query = '';
  final Set<MapPlaceActivity> _selectedActivities = <MapPlaceActivity>{};
  String? _selectedPlaceId;

  List<MapPlace> get places => _places;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  Object? get error => _error;
  String get query => _query;
  Set<MapPlaceActivity> get selectedActivities =>
      Set.unmodifiable(_selectedActivities);
  String? get selectedPlaceId => _selectedPlaceId;
  int get totalCount => _places.length;
  bool get hasActiveFilters =>
      _query.trim().isNotEmpty || _selectedActivities.isNotEmpty;

  MapPlace? get selectedPlace {
    final id = _selectedPlaceId;
    if (id == null) return null;
    for (final place in _places) {
      if (place.id == id) return place;
    }
    return null;
  }

  /// Lugares visibles tanto en el mapa como en la lista lateral.
  List<MapPlace> get filteredPlaces {
    final query = _normalize(_query.trim());
    return _places.where((place) {
      final activityMatches = _selectedActivities.isEmpty ||
          place.goodFor.any(_selectedActivities.contains);
      if (!activityMatches) return false;
      if (query.isEmpty) return true;
      final searchable = _normalize(
        [
          place.name,
          place.priceLabel,
          ...place.goodFor.map((activity) => activity.label),
        ].join(' '),
      );
      return searchable.contains(query);
    }).toList(growable: false);
  }

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final places = await _getMapPlaces();
      _places = List.unmodifiable(places);
      _fixSelection();
    } catch (error, stackTrace) {
      _error = error;
      developer.log(
        'No se pudieron cargar los lugares del mapa web: $error',
        name: 'ElClave.PlacesMap',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retry() => load();

  Future<bool> refresh() async {
    if (_isRefreshing) return false;
    _isRefreshing = true;
    notifyListeners();
    try {
      final places = await _refreshMapPlaces();
      _places = List.unmodifiable(places);
      _error = null;
      _fixSelection();
      return true;
    } catch (error, stackTrace) {
      developer.log(
        'No se pudieron actualizar los lugares del mapa web: $error',
        name: 'ElClave.PlacesMap',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    _fixSelection();
    notifyListeners();
  }

  void toggleActivity(MapPlaceActivity activity) {
    if (_selectedActivities.contains(activity)) {
      _selectedActivities.remove(activity);
    } else {
      _selectedActivities.add(activity);
    }
    _fixSelection();
    notifyListeners();
  }

  void selectPlace(String? id) {
    if (_selectedPlaceId == id) return;
    _selectedPlaceId = id;
    notifyListeners();
  }

  void _fixSelection() {
    final selected = _selectedPlaceId;
    if (selected == null) return;
    final visible = filteredPlaces;
    if (!visible.any((place) => place.id == selected)) {
      _selectedPlaceId = null;
    }
  }

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u')
      .replaceAll('ñ', 'n');
}

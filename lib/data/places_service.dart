import '../models/place.dart';
import 'place_dto.dart';
import 'supabase_client.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/location_service.dart';
import 'package:latlong2/latlong.dart';

abstract class PlacesService {
  Future<List<Place>> getNearbyPlaces();
  Future<Place?> getPlaceById(String id);
}

class SupabasePlacesService implements PlacesService {
  static const _havanaLat = 23.1136;
  static const _havanaLng = -82.3666;
  bool lastResultWasCached = false;
  bool usedDefaultLocation = false;

  static Future<void> clearLocalCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('nearby_places_cache');
    await prefs.remove('nearby_places_cache_at');
    await prefs.remove('all_places_cache');
    await prefs.remove('all_places_cache_at');
    if (kIsWeb) return;
    try {
      final support = await getApplicationSupportDirectory();
      for (final fileName in const [
        'nearby_places_snapshot.json',
        'all_places_snapshot.json',
        'places_snapshot.json',
      ]) {
        final file = File('${support.path}/$fileName');
        if (await file.exists()) await file.delete();
      }
    } catch (_) {
      // El almacenamiento de archivos no siempre está disponible (web o
      // plataformas sin path_provider); la caché de preferencias ya se limpió.
    }
  }

  Future<List<Place>> getAllPlaces() async {
    try {
      const pageSize = 500;
      const fields = 'id,name,category_id,rating_avg,has_wifi,has_power,has_ac,noise_level,has_seating,has_restroom,capacity,is_private,has_printer,has_projector,price_label,location,updated_at,created_at,place_activities(activity)';
      final rows = <Map<String, dynamic>>[];
      var offset = 0;
      while (true) {
        final response = await SupabaseConfig.client
            .from('places')
            .select(fields)
            .eq('approval_status', 'approved')
            .order('created_at', ascending: false)
            .range(offset, offset + pageSize - 1);
        final page = (response as List<dynamic>)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        rows.addAll(page);
        if (page.length < pageSize) break;
        offset += pageSize;
      }
      await _saveCache(
        rows,
        fileName: 'all_places_snapshot.json',
        key: 'all_places_cache',
      );
      lastResultWasCached = false;
      return rows.map((row) => PlaceDto.fromJson(row).toModel()).toList();
    } catch (_) {
      final rows = await _readPreferencesCache(key: 'all_places_cache') ??
          await _readCache(fileName: 'all_places_snapshot.json');
      if (rows == null) rethrow;
      lastResultWasCached = true;
      return rows.map((row) => PlaceDto.fromJson(row).toModel()).toList();
    }
  }

  Future<List<Place>> refreshAllPlaces() async {
    await clearLocalCache();
    return getAllPlaces();
  }

  @override
  Future<List<Place>> getNearbyPlaces() async {
    var lat = _havanaLat;
    var lng = _havanaLng;
    usedDefaultLocation = false;
    try {
      final result = await LocationService().getCurrentLocation();
      lat = result.point.latitude;
      lng = result.point.longitude;
    } on LocationFailure {
      usedDefaultLocation = true;
    }
    return _getPlacesInRadius(lat: lat, lng: lng, radiusMeters: 5000);
  }

  Future<List<Place>> getNearbyPlacesAt(LatLng point, {int radiusMeters = 25000}) =>
      _getPlacesInRadius(
        lat: point.latitude,
        lng: point.longitude,
        radiusMeters: radiusMeters,
      );

  Future<List<Place>> _getPlacesInRadius({
    required double lat,
    required double lng,
    required int radiusMeters,
  }) async {
    try {
      final response = await SupabaseConfig.client.rpc('nearby_places', params: {'lat': lat, 'lng': lng, 'radius_m': radiusMeters});
      final rows = await _attachActivities(
        (response as List<dynamic>)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList(),
      );
      await _saveCache(
        rows,
        fileName: 'nearby_places_snapshot.json',
        key: 'nearby_places_cache',
      );
      lastResultWasCached = false;
      return rows.map((row) => PlaceDto.fromJson(row).toModel()).toList();
    } catch (rpcError) {
      try {
        // Safety net for a missing RPC, stale schema cache, network error, or
        // any other RPC failure. The direct query is still filtered to public
        // approved rows and is paginated for larger datasets.
        final rows = await _fetchApprovedPlaces();
        await _saveCache(
          rows,
          fileName: 'nearby_places_snapshot.json',
          key: 'nearby_places_cache',
        );
        lastResultWasCached = false;
        return _toModelsWithDistance(rows, lat: lat, lng: lng);
      } catch (directError) {
        final rows = await _readPreferencesCache(key: 'nearby_places_cache') ??
            await _readCache(fileName: 'nearby_places_snapshot.json');
        if (rows == null) {
          Error.throwWithStackTrace(rpcError, StackTrace.current);
        }
        lastResultWasCached = true;
        return _toModelsWithDistance(rows, lat: lat, lng: lng);
      }
    }
  }

  Future<List<Map<String, dynamic>>> _fetchApprovedPlaces() async {
      const pageSize = 500;
      const fields = 'id,name,category_id,rating_avg,has_wifi,has_power,has_ac,noise_level,has_seating,has_restroom,capacity,is_private,has_printer,has_projector,price_label,location,updated_at,created_at,place_activities(activity)';
      final rows = <Map<String, dynamic>>[];
      var offset = 0;
      while (true) {
        final response = await SupabaseConfig.client
            .from('places')
            .select(fields)
            .eq('approval_status', 'approved')
            .order('created_at', ascending: false)
            .range(offset, offset + pageSize - 1);
        final page = (response as List<dynamic>)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        rows.addAll(page);
        if (page.length < pageSize) break;
        offset += pageSize;
      }
      return rows;
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final rows = await SupabaseConfig.client
        .from('categories')
        .select('id, name_es')
        .eq('active', true)
        .order('sort_order');
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  List<Place> _toModelsWithDistance(
    List<Map<String, dynamic>> rows, {
    required double lat,
    required double lng,
  }) {
    const calculator = Distance();
    final origin = LatLng(lat, lng);
    return rows.map((row) {
      final model = PlaceDto.fromJson(row).toModel();
      final meters = calculator.as(
        LengthUnit.Meter,
        origin,
        LatLng(model.lat, model.lng),
      );
      return Place(
        id: model.id,
        categoryId: model.categoryId,
        name: model.name,
        distanceMeters: meters,
        rating: model.rating,
        availability: model.availability,
        hasWifi: model.hasWifi,
        hasPower: model.hasPower,
        hasAc: model.hasAc,
        noise: model.noise,
        hasSeating: model.hasSeating,
        hasRestroom: model.hasRestroom,
        capacity: model.capacity,
        isPrivate: model.isPrivate,
        hasPrinter: model.hasPrinter,
        hasProjector: model.hasProjector,
        priceLabel: model.priceLabel,
        goodFor: model.goodFor,
        updatedLabel: model.updatedLabel,
        lat: model.lat,
        lng: model.lng,
        placeholderColor: model.placeholderColor,
      );
    }).toList();
  }

  Future<void> _saveCache(
    List<Map<String, dynamic>> rows, {
    required String fileName,
    required String key,
  }) async {
    await _writePreferencesCache(rows, key: key);
    if (!kIsWeb) {
      await _writeCache(rows, fileName: fileName);
    }
  }

  Future<File> _cacheFile(String fileName) async =>
      File('${(await getApplicationSupportDirectory()).path}/$fileName');
  Future<void> _writeCache(
    List<Map<String, dynamic>> rows, {
    required String fileName,
  }) async {
    if (kIsWeb) return;
    try {
      await (await _cacheFile(fileName)).writeAsString(jsonEncode(rows));
    } catch (_) {
      // No poder escribir el snapshot en disco no debe invalidar los datos
      // recién obtenidos de Supabase.
    }
  }

  Future<List<Map<String, dynamic>>?> _readCache({
    required String fileName,
  }) async {
    if (kIsWeb) return null;
    try {
      final file = await _cacheFile(fileName);
      if (!await file.exists()) return null;
      final value = jsonDecode(await file.readAsString());
      return (value as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> _writePreferencesCache(
    List<Map<String, dynamic>> rows, {
    required String key,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(rows));
      await prefs.setInt('${key}_at', DateTime.now().millisecondsSinceEpoch);
    } catch (_) {
      // Cuota de almacenamiento llena o prefs no disponibles.
    }
  }

  Future<List<Map<String, dynamic>>?> _readPreferencesCache({
    required String key,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return null;
      final value = jsonDecode(raw);
      return (value as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<DateTime?> nearbyCacheTimestamp() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt('nearby_places_cache_at');
    return value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
  }

  Future<List<Map<String, dynamic>>> _attachActivities(
    List<Map<String, dynamic>> rows,
  ) async {
    if (rows.isEmpty) return rows;
    final ids = rows.map((row) => row['id']).whereType<String>().toList();
    if (ids.isEmpty) return rows;
    late final dynamic activityRows;
    try {
      activityRows = await SupabaseConfig.client
          .from('place_activities')
          .select('place_id, activity')
          .inFilter('place_id', ids);
    } catch (_) {
      return rows;
    }
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final raw in activityRows as List) {
      final item = Map<String, dynamic>.from(raw as Map);
      final id = '${item['place_id']}';
      grouped.putIfAbsent(id, () => []).add({'activity': item['activity']});
    }
    return rows.map((row) {
      return {
        ...row,
        'place_activities': grouped['${row['id']}'] ?? const [],
      };
    }).toList();
  }

  @override
  Future<Place?> getPlaceById(String id) async {
    final row = await SupabaseConfig.client
        .from('places')
        .select('*, place_activities(activity)')
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : PlaceDto.fromJson(Map<String, dynamic>.from(row)).toModel();
  }
}

abstract class MapService {
  bool get isRegionDownloaded;
}

class MockMapService implements MapService {
  @override
  bool get isRegionDownloaded => false;
}

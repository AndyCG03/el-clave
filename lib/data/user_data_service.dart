import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/place.dart';
import 'place_dto.dart';
import 'supabase_client.dart';

class UserDataService {
  SupabaseClient get _client => SupabaseConfig.client;

  Future<List<Place>> getFavorites() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Debes iniciar sesión para consultar tus guardados.');
    }
    final rows = await _client
        .from('favorites')
        .select('place_id, places(*, place_activities(activity))')
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return (rows as List)
        .map((row) => row as Map)
        .map((row) => row['places'])
        .whereType<Map>()
        .map((place) => PlaceDto.fromJson(Map<String, dynamic>.from(place)).toModel())
        .toList();
  }

  Future<void> addFavorite(String placeId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Debes iniciar sesión para guardar lugares.');
    await _client.from('favorites').upsert({'user_id': user.id, 'place_id': placeId});
  }

  Future<void> removeFavorite(String placeId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Debes iniciar sesión para modificar guardados.');
    await _client.from('favorites').delete().eq('user_id', user.id).eq('place_id', placeId);
  }

  Future<bool> isFavorite(String placeId) async {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    final row = await _client
        .from('favorites')
        .select('place_id')
        .eq('user_id', user.id)
        .eq('place_id', placeId)
        .maybeSingle();
    return row != null;
  }

  Future<void> _ensureProfile(User user) async {
    final displayName = user.userMetadata?['display_name']?.toString().trim() ??
        user.email?.split('@').first ??
        '';
    developer.log(
      'createPlace: ensuring profile exists; user=${user.id}',
      name: 'ElClave.Supabase',
    );
    await _client.from('profiles').upsert(
      {
        'id': user.id,
        'display_name': displayName,
      },
      onConflict: 'id',
    );
  }

  Future<void> createPlace({
    required String name,
    required String address,
    required double lat,
    required double lng,
    String description = '',
    String municipality = '',
    String phone = '',
    String whatsapp = '',
    String priceLabel = '',
    String noiseLevel = 'moderate',
    bool wifi = false,
    bool power = false,
    bool ac = false,
    bool seating = true,
    bool restroom = false,
    bool printer = false,
    bool projector = false,
    List<String> activities = const [],
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Debes iniciar sesión para publicar un lugar.');
    final slug = '${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}-${DateTime.now().millisecondsSinceEpoch}';
    await _ensureProfile(user);
    developer.log(
      'createPlace: insert places; user=${user.id}; session=${_client.auth.currentSession != null}; activities=${activities.length}',
      name: 'ElClave.Supabase',
    );
    try {
      final row = await _client.from('places').insert({
        'owner_id': user.id,
        'name': name.trim(),
        'slug': slug,
        'description': description.trim(),
        'address': address.trim(),
        'municipality': municipality.trim(),
        'phone': phone.trim(),
        'whatsapp': whatsapp.trim(),
        'price_label': priceLabel.trim(),
        'noise_level': noiseLevel,
        'location': 'POINT($lng $lat)',
        'has_wifi': wifi,
        'has_power': power,
        'has_ac': ac,
        'has_seating': seating,
        'has_restroom': restroom,
        'has_printer': printer,
        'has_projector': projector,
        'source': 'owner',
        'approval_status': 'approved',
      }).select('id').single();
      developer.log('createPlace: places insert succeeded; id=${row['id']}', name: 'ElClave.Supabase');
      if (activities.isNotEmpty) {
        developer.log('createPlace: insert place_activities', name: 'ElClave.Supabase');
        await _client.from('place_activities').insert(
          activities.map((activity) => {'place_id': row['id'], 'activity': activity}).toList(),
        );
        developer.log('createPlace: place_activities insert succeeded', name: 'ElClave.Supabase');
      }
    } on PostgrestException catch (error, stackTrace) {
      debugPrint(
        '[EL_CLAVE][PUBLISH][SUPABASE] code=${error.code} '
        'message=${error.message} details=${error.details} hint=${error.hint}',
      );
      debugPrintStack(label: '[EL_CLAVE][PUBLISH][STACK]', stackTrace: stackTrace);
      developer.log(
        'createPlace Supabase error: code=${error.code}; message=${error.message}; details=${error.details}; hint=${error.hint}',
        name: 'ElClave.Supabase',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('[EL_CLAVE][PUBLISH][UNEXPECTED] $error');
      debugPrintStack(label: '[EL_CLAVE][PUBLISH][STACK]', stackTrace: stackTrace);
      developer.log(
        'createPlace unexpected error: $error',
        name: 'ElClave.Supabase',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}

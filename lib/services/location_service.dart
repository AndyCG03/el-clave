import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LocationFailure implements Exception {
  final String code;
  const LocationFailure(this.code);
}

class LocationResult {
  final LatLng point;
  final double accuracyMeters;

  const LocationResult({required this.point, required this.accuracyMeters});
}

class LocationService {
  Future<LocationResult> getCurrentLocation() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationFailure('permission-denied');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationFailure('permission-denied-forever');
    }

    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationFailure('service-disabled');
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return LocationResult(
        point: LatLng(position.latitude, position.longitude),
        accuracyMeters: position.accuracy.clamp(5, 500).toDouble(),
      );
    } on LocationServiceDisabledException {
      throw const LocationFailure('service-disabled');
    } on TimeoutException {
      throw const LocationFailure('timeout');
    } catch (_) {
      throw const LocationFailure('unavailable');
    }
  }
}

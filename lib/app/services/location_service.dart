import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart' show Geocoding, Placemark;
import 'package:geolocator/geolocator.dart';

import '../data/models/delivery_address.dart';

enum LocationProblem {
  turnedOff('Location is turned off on this phone.'),
  denied('Allow location access to find where you are.'),
  blocked('Location access is blocked for this app.'),
  notFound('Could not find where you are. Move the map instead.');

  const LocationProblem(this.message);
  final String message;
}

class LocationException implements Exception {
  const LocationException(this.problem);
  final LocationProblem problem;
}

/// Where the phone is, and place names for pins. Uses the phone's own
/// geocoder, which is free but may know nothing about a place.
class LocationService {
  static const _lookupTimeout = Duration(seconds: 6);

  late final _geocoding = Geocoding();

  /// Asks for permission if needed. Throws a [LocationException].
  Future<MapPin> currentPin() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationProblem.turnedOff);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(LocationProblem.blocked);
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(LocationProblem.denied);
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return MapPin(position.latitude, position.longitude);
    } catch (e) {
      debugPrint('Could not get the position: $e');
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return MapPin(last.latitude, last.longitude);
      throw const LocationException(LocationProblem.notFound);
    }
  }

  Future<void> openSettingsFor(LocationProblem problem) =>
      problem == LocationProblem.turnedOff
          ? Geolocator.openLocationSettings()
          : Geolocator.openAppSettings();

  /// The area around [pin], or an empty string when it is not known.
  Future<String> describe(MapPin pin) async {
    try {
      final places = await _geocoding
          .placemarkFromCoordinates(pin.lat, pin.lng)
          .timeout(_lookupTimeout);
      return places.isEmpty ? '' : _areaOf(places.first);
    } catch (e) {
      debugPrint('Could not describe the pin: $e');
      return '';
    }
  }

  /// Null when nothing matches [query].
  Future<MapPin?> find(String query) async {
    try {
      final found = await _geocoding
          .locationFromAddress(query)
          .timeout(_lookupTimeout);
      return found.isEmpty
          ? null
          : MapPin(found.first.latitude, found.first.longitude);
    } catch (e) {
      debugPrint('Could not find "$query": $e');
      return null;
    }
  }

  static String _areaOf(Placemark place) => joinArea([
    place.thoroughfare,
    place.subLocality,
    place.locality,
    place.postalCode,
  ]);
}

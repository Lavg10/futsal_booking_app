import 'dart:convert';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class LocationCoordinates {
  const LocationCoordinates({
    required this.latitude,
    required this.longitude,
    this.name,
  });

  final double latitude;
  final double longitude;
  final String? name;
}

class LocationSuggestion {
  const LocationSuggestion({
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  final String label;
  final double latitude;
  final double longitude;
}

class LocationService {
  const LocationService();

  static final Uri _searchEndpoint = Uri.https('photon.komoot.io', '/api/');

  Future<List<LocationSuggestion>> searchPlaces(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) return const [];

    try {
      final uri = _searchEndpoint.replace(
        queryParameters: {
          'q': trimmed,
          'limit': '5',
          'lang': 'en',
        },
      );
      final response = await http.get(
        uri,
        headers: const {
          'User-Agent': 'futsal_app/1.0',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return const [];
      final features = decoded['features'];
      if (features is! List) return const [];

      final suggestions = <LocationSuggestion>[];
      for (final feature in features) {
        if (feature is! Map<String, dynamic>) continue;
        final suggestion = _suggestionFromFeature(feature);
        if (suggestion != null) suggestions.add(suggestion);
      }
      return suggestions;
    } catch (_) {
      return const [];
    }
  }

  LocationSuggestion? _suggestionFromFeature(Map<String, dynamic> feature) {
    final geometry = feature['geometry'];
    final properties = feature['properties'];
    if (geometry is! Map<String, dynamic> ||
        properties is! Map<String, dynamic>) {
      return null;
    }

    final coordinates = geometry['coordinates'];
    if (coordinates is! List || coordinates.length < 2) return null;
    final longitude = double.tryParse('${coordinates[0]}');
    final latitude = double.tryParse('${coordinates[1]}');
    if (latitude == null || longitude == null) return null;

    final parts = <String>[];
    void addPart(dynamic value) {
      final text = value?.toString().trim();
      if (text != null && text.isNotEmpty && text != 'null' && !parts.contains(text)) {
        parts.add(text);
      }
    }

    addPart(properties['name']);
    addPart(properties['street']);
    addPart(properties['city']);
    addPart(properties['state']);
    addPart(properties['country']);
    if (parts.isEmpty) return null;

    return LocationSuggestion(
      label: parts.join(', '),
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<LocationCoordinates?> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
    return LocationCoordinates(
      latitude: position.latitude,
      longitude: position.longitude,
      name: await _placeNameFor(position.latitude, position.longitude),
    );
  }

  Future<String?> placeNameFor(double latitude, double longitude) {
    return _placeNameFor(latitude, longitude);
  }

  Future<String?> _placeNameFor(double latitude, double longitude) async {
    try {
      final geocoding = Geocoding();
      final placemarks = await geocoding.placemarkFromCoordinates(
        latitude,
        longitude,
      );
      if (placemarks.isEmpty) return null;

      final place = placemarks.first;
      final parts = <String>[];
      void addPart(String? value) {
        final text = value?.trim();
        if (text != null && text.isNotEmpty && !parts.contains(text)) {
          parts.add(text);
        }
      }

      addPart(place.name);
      addPart(place.thoroughfare);
      addPart(place.locality);
      addPart(place.administrativeArea);
      addPart(place.country);
      return parts.isEmpty ? null : parts.join(', ');
    } catch (_) {
      return null;
    }
  }
}

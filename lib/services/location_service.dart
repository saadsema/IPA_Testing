import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../app/app_config.dart';
import '../models/islamic_reminder.dart';
import 'timezone_service.dart';

enum LocationAcquireStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

class LocationAcquireResult {
  final LocationAcquireStatus status;
  final double? latitude;
  final double? longitude;
  final String? nearestCityName;
  final String? nearestCountry;
  final String? timezoneId;
  final String? errorMessage;

  const LocationAcquireResult({
    required this.status,
    this.latitude,
    this.longitude,
    this.nearestCityName,
    this.nearestCountry,
    this.timezoneId,
    this.errorMessage,
  });
}

class LocationSearchResult {
  final List<CityLocation> results;
  final bool onlineAttempted;
  final bool onlineFailed;
  final String? noticeMessage;

  const LocationSearchResult({
    required this.results,
    this.onlineAttempted = false,
    this.onlineFailed = false,
    this.noticeMessage,
  });
}

/// Handles offline city catalog lookup, online geocoding search, and optional GPS acquisition.
class LocationService {
  List<CityLocation>? _cachedCities;

  Future<List<CityLocation>> loadBundledCities() async {
    if (_cachedCities != null) return _cachedCities!;
    final raw = await rootBundle.loadString('assets/data/cities.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _cachedCities = list
        .map((e) => CityLocation.fromJson(e as Map<String, dynamic>))
        .toList();
    return _cachedCities!;
  }

  /// Filters bundled offline cities using tokenized matching on name, state, and country.
  Future<List<CityLocation>> searchOfflineCities(String query) async {
    final cities = await loadBundledCities();
    final tokens = _tokenizeQuery(query);
    if (tokens.isEmpty) return cities;

    return cities.where((city) {
      final haystack = [
        city.name,
        if (city.state != null) city.state!,
        city.country,
      ].join(' ').toLowerCase();
      return tokens.every(haystack.contains);
    }).toList();
  }

  /// Searches both the bundled offline city list and OpenStreetMap Nominatim (when online).
  /// Falls back gracefully to offline results when network is unavailable.
  Future<LocationSearchResult> searchLocations(
    String query, {
    http.Client? httpClient,
  }) async {
    final trimmed = query.trim();
    final offlineMatches = await searchOfflineCities(trimmed);
    if (trimmed.length < 2) {
      return LocationSearchResult(results: offlineMatches);
    }

    final client = httpClient ?? http.Client();
    final shouldClose = httpClient == null;
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': trimmed,
        'format': 'jsonv2',
        'addressdetails': '1',
        'limit': '10',
      });

      final response = await client
          .get(
            uri,
            headers: {
              'User-Agent':
                  '${AppConfig.appName}/${AppConfig.appVersion} (${AppConfig.developerEmail})',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 7));

      if (response.statusCode != 200) {
        return LocationSearchResult(
          results: offlineMatches,
          onlineAttempted: true,
          onlineFailed: true,
          noticeMessage:
              'Online search is temporarily unavailable. Showing offline city list.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        return LocationSearchResult(
          results: offlineMatches,
          onlineAttempted: true,
        );
      }

      final merged = List<CityLocation>.from(offlineMatches);
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final parsed = await _parseNominatimItem(item);
        if (parsed == null) continue;

        final isDuplicate = merged.any(
          (existing) =>
              _haversineKm(
                existing.latitude,
                existing.longitude,
                parsed.latitude,
                parsed.longitude,
              ) <
              12.0,
        );
        if (!isDuplicate) {
          merged.add(parsed);
        }
      }

      return LocationSearchResult(results: merged, onlineAttempted: true);
    } catch (_) {
      return LocationSearchResult(
        results: offlineMatches,
        onlineAttempted: true,
        onlineFailed: true,
        noticeMessage:
            'Online search unavailable (offline or slow connection). Showing offline city list.',
      );
    } finally {
      if (shouldClose) client.close();
    }
  }

  Future<CityLocation?> _parseNominatimItem(Map<String, dynamic> item) async {
    final lat = double.tryParse(item['lat']?.toString() ?? '');
    final lon = double.tryParse(item['lon']?.toString() ?? '');
    if (lat == null || lon == null) return null;

    final addr = item['address'] as Map<String, dynamic>? ?? {};
    final name =
        (addr['city'] ??
                addr['town'] ??
                addr['village'] ??
                addr['municipality'] ??
                addr['county'] ??
                addr['state_district'] ??
                item['name'] ??
                '')
            .toString()
            .trim();
    if (name.isEmpty) return null;

    final state =
        (addr['state'] ?? addr['state_district'] ?? addr['region'] ?? '')
            .toString()
            .trim();
    final country = (addr['country'] ?? '').toString().trim();

    final nearest = await findNearestCity(lat, lon);
    final tzId =
        nearest?.timezone ?? await TimezoneService.getDeviceTimezoneId();

    return CityLocation(
      name: name,
      state: state.isNotEmpty && state.toLowerCase() != name.toLowerCase()
          ? state
          : null,
      country: country,
      latitude: lat,
      longitude: lon,
      timezone: tzId,
    );
  }

  List<String> _tokenizeQuery(String query) {
    return query
        .toLowerCase()
        .replaceAll(',', ' ')
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
  }

  /// Finds the closest bundled city to given coordinates completely offline.
  Future<CityLocation?> findNearestCity(double lat, double lon) async {
    final cities = await loadBundledCities();
    if (cities.isEmpty) return null;
    CityLocation? best;
    double bestDist = double.infinity;
    for (final city in cities) {
      final d = _haversineKm(lat, lon, city.latitude, city.longitude);
      if (d < bestDist) {
        bestDist = d;
        best = city;
      }
    }
    return best;
  }

  /// Requests location only when triggered by the user, with clear status codes.
  Future<LocationAcquireResult> acquireCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationAcquireResult(
          status: LocationAcquireStatus.serviceDisabled,
          errorMessage:
              'Location services (GPS) are turned off. Please enable GPS or choose your city manually.',
        );
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationAcquireResult(
            status: LocationAcquireStatus.permissionDenied,
            errorMessage:
                'Location permission was denied. You can select your city manually anytime.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationAcquireResult(
          status: LocationAcquireStatus.permissionDeniedForever,
          errorMessage:
              'Location permission is permanently denied in device settings. Please select your city manually or enable it in App Settings.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 12),
        ),
      );

      final nearest = await findNearestCity(pos.latitude, pos.longitude);
      final deviceTz = await TimezoneService.getDeviceTimezoneId();

      return LocationAcquireResult(
        status: LocationAcquireStatus.success,
        latitude: pos.latitude,
        longitude: pos.longitude,
        nearestCityName: nearest != null
            ? 'Near ${nearest.name}'
            : 'Current Location',
        nearestCountry: nearest?.country ?? '',
        timezoneId: deviceTz != 'UTC' ? deviceTz : (nearest?.timezone ?? 'UTC'),
      );
    } catch (_) {
      return const LocationAcquireResult(
        status: LocationAcquireStatus.error,
        errorMessage:
            'Could not determine GPS coordinates right now. Please select your city manually.',
      );
    }
  }

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_deg2rad(lat1)) *
            math.cos(_deg2rad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  double _deg2rad(double deg) => deg * (math.pi / 180.0);
}

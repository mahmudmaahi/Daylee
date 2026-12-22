import 'dart:convert';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../../core/security/app_lock_policy.dart';

import 'storage_service.dart';

class AppLocation {
  const AppLocation({
    required this.latitude,
    required this.longitude,
    required this.isReal,
  });

  final double latitude;
  final double longitude;

  /// False when this is the built-in default (Dhaka) rather than a real fix.
  final bool isReal;
}

enum LocationAccess { off, granted, denied, deniedForever, serviceDisabled }

/// Opt-in device location. Nothing is requested until the user enables it in
/// settings; the last fix is cached so weather and prayer times keep working
/// offline.
class LocationService {
  LocationService._();

  static const String enabledKey = 'location_enabled';
  static const String _latKey = 'location_lat';
  static const String _lonKey = 'location_lon';
  static const String _placeKey = 'location_place';
  static const String _fixAtKey = 'location_fix_ms';

  // Dhaka, Bangladesh.
  static const double defaultLat = 23.8103;
  static const double defaultLon = 90.4125;

  static bool get enabled => StorageService.getBool(enabledKey);

  static String get placeName => StorageService.getString(_placeKey);

  static Future<void> setPlaceName(String value) =>
      StorageService.setString(_placeKey, value);

  static AppLocation get cached {
    final lat = StorageService.getDouble(_latKey, fallback: double.nan);
    final lon = StorageService.getDouble(_lonKey, fallback: double.nan);
    if (lat.isNaN || lon.isNaN) {
      return const AppLocation(
        latitude: defaultLat,
        longitude: defaultLon,
        isReal: false,
      );
    }
    return AppLocation(latitude: lat, longitude: lon, isReal: true);
  }

  static DateTime? get lastFixAt {
    final ms = StorageService.getInt(_fixAtKey);
    return ms <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  static Future<LocationAccess> access() async {
    if (!enabled) return LocationAccess.off;
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    switch (await Geolocator.checkPermission()) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return LocationAccess.granted;
      case LocationPermission.deniedForever:
        return LocationAccess.deniedForever;
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return LocationAccess.denied;
    }
  }

  /// Turns the feature on and asks for permission. The preference is only
  /// kept when access was granted.
  static Future<LocationAccess> enable() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      AppLockPolicy.expectExternal();
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return LocationAccess.deniedForever;
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      return LocationAccess.denied;
    }
    await StorageService.setBool(enabledKey, true);
    return LocationAccess.granted;
  }

  static Future<void> disable() => StorageService.setBool(enabledKey, false);

  static Future<void> openSettings() async {
    await Geolocator.openAppSettings();
  }

  /// Gets a fresh fix (low accuracy is plenty for weather / prayer times).
  /// Falls back to the cached one when the fix fails.
  static Future<AppLocation> refresh() async {
    if (await access() != LocationAccess.granted) return cached;
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );
      await _store(position.latitude, position.longitude);
      return AppLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        isReal: true,
      );
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) {
        await _store(last.latitude, last.longitude);
        return AppLocation(
          latitude: last.latitude,
          longitude: last.longitude,
          isReal: true,
        );
      }
      return cached;
    }
  }

  /// A single real fix for one-off use (e.g. tagging a memory). Requests
  /// permission if needed but does NOT flip the global [enabled] preference.
  /// Returns null when a real fix could not be obtained.
  static Future<AppLocation?> oneShotFix() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        AppLockPolicy.expectExternal();
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return AppLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        isReal: true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Human-readable place name for a coordinate (free, no API key). Returns
  /// '' on any failure — callers treat an empty string as "no place".
  static Future<String> describe(double lat, double lon) async {
    try {
      final uri = Uri.https(
        'api.bigdatacloud.net',
        '/data/reverse-geocode-client',
        {
          'latitude': lat.toStringAsFixed(4),
          'longitude': lon.toStringAsFixed(4),
          'localityLanguage': 'en',
        },
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return '';
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final city = (json['city'] as String?)?.trim() ?? '';
      final locality = (json['locality'] as String?)?.trim() ?? '';
      final region = (json['principalSubdivision'] as String?)?.trim() ?? '';
      final country = (json['countryName'] as String?)?.trim() ?? '';
      final place = city.isNotEmpty ? city : locality;
      final parts = <String>[
        if (place.isNotEmpty) place,
        if (country.isNotEmpty)
          country
        else if (region.isNotEmpty)
          region,
      ];
      return parts.join(', ');
    } catch (_) {
      return '';
    }
  }

  static Future<void> _store(double lat, double lon) async {
    await StorageService.setDouble(_latKey, lat);
    await StorageService.setDouble(_lonKey, lon);
    await StorageService.setInt(_fixAtKey, DateTime.now().millisecondsSinceEpoch);
  }

  // ── Automatic sync ──────────────────────────────────────────

  static DateTime? _lastAutoSync;
  static bool _syncing = false;

  /// Moving further than this counts as "somewhere else": prayer times and
  /// weather are recalculated.
  static const double movedThresholdKm = 3;

  /// Quietly refreshes the position while the app is used. Returns true when
  /// the device is now somewhere new (or got its first real fix), so callers
  /// can recompute prayer times, weather and scheduled reminders.
  ///
  /// Throttled to once every [every] unless [force] is set. Never throws.
  static Future<bool> autoSync({
    bool force = false,
    Duration every = const Duration(minutes: 15),
  }) async {
    if (!enabled || _syncing) return false;
    final last = _lastAutoSync;
    if (!force && last != null && DateTime.now().difference(last) < every) {
      return false;
    }
    _syncing = true;
    try {
      final before = cached;
      final after = await refresh();
      _lastAutoSync = DateTime.now();
      if (!after.isReal) return false;
      if (!before.isReal) return true;
      return distanceKm(
            before.latitude,
            before.longitude,
            after.latitude,
            after.longitude,
          ) >=
          movedThresholdKm;
    } catch (_) {
      return false;
    } finally {
      _syncing = false;
    }
  }

  /// Great-circle distance (haversine).
  static double distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLon = rad(lon2 - lon1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.min(1.0, math.sqrt(a)));
  }
}

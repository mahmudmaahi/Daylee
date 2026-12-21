import 'dart:convert';

import 'package:http/http.dart' as http;

import 'location_service.dart';
import 'storage_service.dart';

/// One hour of the forecast.
class HourlyWeather {
  const HourlyWeather({
    required this.timeMs,
    required this.temperature,
    required this.weatherCode,
    required this.rainChance,
    required this.isDay,
  });

  final int timeMs;
  final double temperature;
  final int weatherCode;
  final int rainChance;
  final bool isDay;

  DateTime get time => DateTime.fromMillisecondsSinceEpoch(timeMs);

  Map<String, dynamic> toMap() => {
    't': timeMs,
    'c': temperature,
    'w': weatherCode,
    'p': rainChance,
    'd': isDay,
  };

  static HourlyWeather fromMap(Map<String, dynamic> m) => HourlyWeather(
    timeMs: (m['t'] as num).toInt(),
    temperature: (m['c'] as num).toDouble(),
    weatherCode: (m['w'] as num).toInt(),
    rainChance: (m['p'] as num).toInt(),
    isDay: m['d'] == true,
  );
}

/// One day of the forecast.
class DailyWeather {
  const DailyWeather({
    required this.dateMs,
    required this.tempMax,
    required this.tempMin,
    required this.weatherCode,
    required this.rainChance,
  });

  final int dateMs;
  final double tempMax;
  final double tempMin;
  final int weatherCode;
  final int rainChance;

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(dateMs);

  Map<String, dynamic> toMap() => {
    'd': dateMs,
    'h': tempMax,
    'l': tempMin,
    'w': weatherCode,
    'p': rainChance,
  };

  static DailyWeather fromMap(Map<String, dynamic> m) => DailyWeather(
    dateMs: (m['d'] as num).toInt(),
    tempMax: (m['h'] as num).toDouble(),
    tempMin: (m['l'] as num).toDouble(),
    weatherCode: (m['w'] as num).toInt(),
    rainChance: (m['p'] as num).toInt(),
  );
}

/// The weather kinds the app draws differently (backgrounds, icons, banners).
enum WeatherKind { clear, partlyCloudy, cloudy, fog, drizzle, rain, thunder, snow }

/// Maps an Open-Meteo / WMO weather code to a [WeatherKind].
WeatherKind weatherKindOf(int code) {
  switch (code) {
    case 0:
    case 1:
      return WeatherKind.clear;
    case 2:
      return WeatherKind.partlyCloudy;
    case 3:
      return WeatherKind.cloudy;
    case 45:
    case 48:
      return WeatherKind.fog;
    case 51:
    case 53:
    case 55:
    case 56:
    case 57:
      return WeatherKind.drizzle;
    case 61:
    case 63:
    case 65:
    case 66:
    case 67:
    case 80:
    case 81:
    case 82:
      return WeatherKind.rain;
    case 71:
    case 73:
    case 75:
    case 77:
    case 85:
    case 86:
      return WeatherKind.snow;
    case 95:
    case 96:
    case 99:
      return WeatherKind.thunder;
    default:
      return WeatherKind.cloudy;
  }
}

String weatherDescription(int code, {bool isDay = true}) {
  switch (code) {
    case 0:
      return isDay ? 'Clear sky' : 'Clear night';
    case 1:
      return 'Mostly clear';
    case 2:
      return 'Partly cloudy';
    case 3:
      return 'Overcast';
    case 45:
    case 48:
      return 'Foggy';
    case 51:
    case 53:
    case 55:
    case 56:
    case 57:
      return 'Drizzle';
    case 61:
    case 63:
    case 65:
    case 66:
    case 67:
      return 'Rain';
    case 71:
    case 73:
    case 75:
    case 77:
      return 'Snow';
    case 80:
    case 81:
    case 82:
      return 'Rain showers';
    case 85:
    case 86:
      return 'Snow showers';
    case 95:
    case 96:
    case 99:
      return 'Thunderstorm';
    default:
      return 'Unknown';
  }
}

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.precipitationChance,
    required this.windKmh,
    required this.weatherCode,
    required this.isDay,
    required this.tempMax,
    required this.tempMin,
    required this.place,
    required this.fetchedAtMs,
    this.pressure = 0,
    this.cloudCover = 0,
    this.visibilityKm = 0,
    this.uvIndex = 0,
    this.windDirection = 0,
    this.sunriseMs = 0,
    this.sunsetMs = 0,
    this.hourly = const [],
    this.daily = const [],
  });

  final double temperature;
  final double feelsLike;
  final int humidity;

  /// Highest rain probability today, 0-100.
  final int precipitationChance;
  final double windKmh;
  final int weatherCode;
  final bool isDay;
  final double tempMax;
  final double tempMin;
  final String place;
  final int fetchedAtMs;

  final double pressure;
  final int cloudCover;
  final double visibilityKm;
  final double uvIndex;
  final int windDirection;
  final int sunriseMs;
  final int sunsetMs;
  final List<HourlyWeather> hourly;
  final List<DailyWeather> daily;

  DateTime get fetchedAt => DateTime.fromMillisecondsSinceEpoch(fetchedAtMs);

  WeatherKind get kind => weatherKindOf(weatherCode);

  String get description => weatherDescription(weatherCode, isDay: isDay);

  DateTime? get sunrise =>
      sunriseMs > 0 ? DateTime.fromMillisecondsSinceEpoch(sunriseMs) : null;
  DateTime? get sunset =>
      sunsetMs > 0 ? DateTime.fromMillisecondsSinceEpoch(sunsetMs) : null;

  /// "NE", "SW", ... for [windDirection] degrees.
  String get windCompass {
    const names = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return names[((windDirection % 360) / 45).round() % 8];
  }

  Map<String, dynamic> toMap() => {
    'temperature': temperature,
    'feelsLike': feelsLike,
    'humidity': humidity,
    'precipitationChance': precipitationChance,
    'windKmh': windKmh,
    'weatherCode': weatherCode,
    'isDay': isDay,
    'tempMax': tempMax,
    'tempMin': tempMin,
    'place': place,
    'fetchedAtMs': fetchedAtMs,
    'pressure': pressure,
    'cloudCover': cloudCover,
    'visibilityKm': visibilityKm,
    'uvIndex': uvIndex,
    'windDirection': windDirection,
    'sunriseMs': sunriseMs,
    'sunsetMs': sunsetMs,
    'hourly': hourly.map((e) => e.toMap()).toList(),
    'daily': daily.map((e) => e.toMap()).toList(),
  };

  static WeatherSnapshot? fromMap(Map<String, dynamic> m) {
    try {
      num n(String k) => (m[k] as num?) ?? 0;
      return WeatherSnapshot(
        temperature: (m['temperature'] as num).toDouble(),
        feelsLike: (m['feelsLike'] as num).toDouble(),
        humidity: (m['humidity'] as num).toInt(),
        precipitationChance: (m['precipitationChance'] as num).toInt(),
        windKmh: (m['windKmh'] as num).toDouble(),
        weatherCode: (m['weatherCode'] as num).toInt(),
        isDay: m['isDay'] == true,
        tempMax: (m['tempMax'] as num).toDouble(),
        tempMin: (m['tempMin'] as num).toDouble(),
        place: (m['place'] as String?) ?? '',
        fetchedAtMs: (m['fetchedAtMs'] as num).toInt(),
        pressure: n('pressure').toDouble(),
        cloudCover: n('cloudCover').toInt(),
        visibilityKm: n('visibilityKm').toDouble(),
        uvIndex: n('uvIndex').toDouble(),
        windDirection: n('windDirection').toInt(),
        sunriseMs: n('sunriseMs').toInt(),
        sunsetMs: n('sunsetMs').toInt(),
        hourly: [
          for (final e in (m['hourly'] as List? ?? const []))
            HourlyWeather.fromMap(Map<String, dynamic>.from(e as Map)),
        ],
        daily: [
          for (final e in (m['daily'] as List? ?? const []))
            DailyWeather.fromMap(Map<String, dynamic>.from(e as Map)),
        ],
      );
    } catch (_) {
      return null;
    }
  }
}

/// Weather and a 7-day forecast from Open-Meteo (free, no API key). The last
/// result is cached so the app still shows something while offline.
class WeatherService {
  WeatherService._();

  static const String _cacheKey = 'weather_cache_v2';
  static const Duration freshFor = Duration(minutes: 30);

  static WeatherSnapshot? get cached {
    final raw = StorageService.getString(_cacheKey);
    if (raw.isEmpty) return null;
    try {
      return WeatherSnapshot.fromMap(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  static bool isFresh(WeatherSnapshot? s) =>
      s != null && DateTime.now().difference(s.fetchedAt) < freshFor;

  static Future<void> clearCache() => StorageService.remove(_cacheKey);

  /// Fresh weather, or the cached copy when offline. Null when there is
  /// nothing to show.
  static Future<WeatherSnapshot?> load({bool force = false}) async {
    final existing = cached;
    if (!force && isFresh(existing)) return existing;

    try {
      final location = await LocationService.refresh();
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': location.latitude.toStringAsFixed(4),
        'longitude': location.longitude.toStringAsFixed(4),
        'current':
            'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,'
            'wind_speed_10m,wind_direction_10m,is_day,pressure_msl,cloud_cover',
        'hourly': 'temperature_2m,weather_code,precipitation_probability,is_day,visibility',
        'daily':
            'weather_code,precipitation_probability_max,temperature_2m_max,'
            'temperature_2m_min,sunrise,sunset,uv_index_max',
        'timezone': 'auto',
        'forecast_days': '7',
      });
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return existing;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final current = json['current'] as Map<String, dynamic>;
      final daily = json['daily'] as Map<String, dynamic>;
      final hourlyJson = json['hourly'] as Map<String, dynamic>;
      num first(String key) => ((daily[key] as List).first as num?) ?? 0;

      DateTime parse(String s) => DateTime.parse(s); // local, no offset

      // Daily
      final dTimes = (daily['time'] as List).cast<String>();
      final days = <DailyWeather>[];
      for (var i = 0; i < dTimes.length; i++) {
        days.add(
          DailyWeather(
            dateMs: parse(dTimes[i]).millisecondsSinceEpoch,
            tempMax: ((daily['temperature_2m_max'] as List)[i] as num).toDouble(),
            tempMin: ((daily['temperature_2m_min'] as List)[i] as num).toDouble(),
            weatherCode: ((daily['weather_code'] as List)[i] as num).toInt(),
            rainChance:
                (((daily['precipitation_probability_max'] as List)[i] as num?) ?? 0)
                    .toInt(),
          ),
        );
      }

      // Hourly: the next 24 hours, starting with the current hour.
      final hTimes = (hourlyJson['time'] as List).cast<String>();
      final now = DateTime.now();
      final startOfHour = DateTime(now.year, now.month, now.day, now.hour);
      final hours = <HourlyWeather>[];
      double visibility = 0;
      for (var i = 0; i < hTimes.length && hours.length < 24; i++) {
        final t = parse(hTimes[i]);
        if (t.isBefore(startOfHour)) continue;
        if (hours.isEmpty) {
          visibility =
              (((hourlyJson['visibility'] as List?)?[i] as num?) ?? 0).toDouble() /
              1000;
        }
        hours.add(
          HourlyWeather(
            timeMs: t.millisecondsSinceEpoch,
            temperature: ((hourlyJson['temperature_2m'] as List)[i] as num).toDouble(),
            weatherCode: ((hourlyJson['weather_code'] as List)[i] as num).toInt(),
            rainChance:
                (((hourlyJson['precipitation_probability'] as List)[i] as num?) ?? 0)
                    .toInt(),
            isDay: ((hourlyJson['is_day'] as List)[i] as num) == 1,
          ),
        );
      }

      var place = LocationService.placeName;
      if (location.isReal) {
        final resolved = await _reverseGeocode(
          location.latitude,
          location.longitude,
        );
        if (resolved.isNotEmpty) {
          place = resolved;
          await LocationService.setPlaceName(resolved);
        }
      } else {
        place = 'Dhaka';
      }

      final sunrises = (daily['sunrise'] as List?)?.cast<String>() ?? const [];
      final sunsets = (daily['sunset'] as List?)?.cast<String>() ?? const [];

      final snapshot = WeatherSnapshot(
        temperature: (current['temperature_2m'] as num).toDouble(),
        feelsLike: (current['apparent_temperature'] as num).toDouble(),
        humidity: (current['relative_humidity_2m'] as num).round(),
        precipitationChance: first('precipitation_probability_max').round(),
        windKmh: (current['wind_speed_10m'] as num).toDouble(),
        weatherCode: (current['weather_code'] as num).toInt(),
        isDay: (current['is_day'] as num) == 1,
        tempMax: first('temperature_2m_max').toDouble(),
        tempMin: first('temperature_2m_min').toDouble(),
        place: place,
        fetchedAtMs: DateTime.now().millisecondsSinceEpoch,
        pressure: ((current['pressure_msl'] as num?) ?? 0).toDouble(),
        cloudCover: ((current['cloud_cover'] as num?) ?? 0).round(),
        visibilityKm: visibility,
        uvIndex: ((daily['uv_index_max'] as List?)?.first as num? ?? 0).toDouble(),
        windDirection: ((current['wind_direction_10m'] as num?) ?? 0).round(),
        sunriseMs: sunrises.isEmpty ? 0 : parse(sunrises.first).millisecondsSinceEpoch,
        sunsetMs: sunsets.isEmpty ? 0 : parse(sunsets.first).millisecondsSinceEpoch,
        hourly: hours,
        daily: days,
      );
      await StorageService.setString(_cacheKey, jsonEncode(snapshot.toMap()));
      return snapshot;
    } catch (_) {
      return existing;
    }
  }

  static Future<String> _reverseGeocode(double lat, double lon) async {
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
      return city.isNotEmpty ? city : locality;
    } catch (_) {
      return '';
    }
  }
}

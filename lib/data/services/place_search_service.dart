import 'dart:convert';

import 'package:http/http.dart' as http;

/// A place returned by [PlaceSearchService.search].
class PlaceHit {
  const PlaceHit({required this.name, required this.lat, required this.lon});

  final String name;
  final double lat;
  final double lon;
}

/// Free-text place lookup via OpenStreetMap Nominatim (no API key). Returns an
/// empty list on any failure so the UI can degrade gracefully.
class PlaceSearchService {
  PlaceSearchService._();

  static Future<List<PlaceHit>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': q,
        'format': 'jsonv2',
        'limit': '8',
        'addressdetails': '0',
      });
      final response = await http.get(uri, headers: {
        // Nominatim's usage policy requires an identifying User-Agent.
        'User-Agent': 'DayLee/1.0 (memories place search)',
        'Accept-Language': 'en',
      }).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return const [];
      final data = jsonDecode(response.body);
      if (data is! List) return const [];
      final out = <PlaceHit>[];
      for (final e in data) {
        if (e is! Map) continue;
        final name = (e['display_name'] as String?)?.trim() ?? '';
        final lat = double.tryParse('${e['lat']}');
        final lon = double.tryParse('${e['lon']}');
        if (name.isEmpty || lat == null || lon == null) continue;
        out.add(PlaceHit(name: name, lat: lat, lon: lon));
      }
      return out;
    } catch (_) {
      return const [];
    }
  }
}

/// Builds a maps URL for opening a coordinate in the device's map app.
String mapsUri(double lat, double lon, [String label = '']) {
  return 'https://www.google.com/maps/search/?api=1&query=$lat,$lon';
}

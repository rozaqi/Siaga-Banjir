import 'package:http/http.dart' as http;

import '../models/location.dart';
import 'network.dart';

/// Integrasi API publik Open-Meteo (https://open-meteo.com, lisensi CC BY 4.0):
/// - Forecast API  : prakiraan cuaca
/// - Flood API     : debit sungai (model GloFAS, Copernicus EMS)
/// - Geocoding API : pencarian nama kota
class WeatherService {
  final http.Client _client;
  WeatherService([http.Client? client]) : _client = client ?? http.Client();

  Future<List<SavedLocation>> searchLocations(String query) async {
    final q = query.trim();
    if (q.length < 3) {
      throw const NetworkException('Ketik minimal 3 huruf nama kota.');
    }
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': q,
      'count': '10',
      'language': 'id',
      'format': 'json',
    });
    final json = await guardedJson(() => _client.get(uri));
    final results = (json['results'] as List?) ?? const [];
    return results
        .cast<Map<String, dynamic>>()
        .map(SavedLocation.fromGeocoding)
        .toList();
  }

  /// Mengambil data mentah (untuk ditampilkan sekaligus disimpan sebagai cache).
  Future<Map<String, dynamic>> fetchRaw(SavedLocation loc) async {
    final forecastUri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': loc.latitude.toStringAsFixed(4),
      'longitude': loc.longitude.toStringAsFixed(4),
      'current':
          'temperature_2m,relative_humidity_2m,precipitation,weather_code,wind_speed_10m',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,wind_speed_10m_max',
      'timezone': 'auto',
      'forecast_days': '7',
    });
    final forecast = await guardedJson(() => _client.get(forecastUri));

    // Data debit sungai bersifat pelengkap: bila gagal, aplikasi tetap jalan.
    Map<String, dynamic>? flood;
    try {
      final floodUri = Uri.https('flood-api.open-meteo.com', '/v1/flood', {
        'latitude': loc.latitude.toStringAsFixed(4),
        'longitude': loc.longitude.toStringAsFixed(4),
        'daily': 'river_discharge',
        'past_days': '30',
        'forecast_days': '7',
      });
      flood = await guardedJson(() => _client.get(floodUri));
    } on NetworkException {
      flood = null;
    }

    return {
      'location': loc.toJson(),
      'forecast': forecast,
      'flood': flood,
      'fetchedAt': DateTime.now().toIso8601String(),
    };
  }
}

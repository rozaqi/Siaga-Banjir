import 'location.dart';

class CurrentWeather {
  final double temperature;
  final int humidity;
  final double precipitation;
  final int weatherCode;
  final double windSpeed;

  const CurrentWeather({
    required this.temperature,
    required this.humidity,
    required this.precipitation,
    required this.weatherCode,
    required this.windSpeed,
  });
}

class DailyForecast {
  final DateTime date;
  final int weatherCode;
  final double tempMax;
  final double tempMin;
  final double precipitationSum;
  final int precipitationProbability;
  final double windSpeedMax;

  const DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.tempMax,
    required this.tempMin,
    required this.precipitationSum,
    required this.precipitationProbability,
    required this.windSpeedMax,
  });
}

/// Ringkasan debit sungai dari Open-Meteo Flood API (model GloFAS).
class RiverInfo {
  final double today;
  final double forecastMax;
  final double baseline30d;

  const RiverInfo({
    required this.today,
    required this.forecastMax,
    required this.baseline30d,
  });

  /// Rasio puncak prakiraan 7 hari terhadap rata-rata 30 hari terakhir.
  double get ratio => baseline30d <= 0 ? 1 : forecastMax / baseline30d;
}

class WeatherBundle {
  final SavedLocation location;
  final CurrentWeather current;
  final List<DailyForecast> daily;
  final RiverInfo? river;
  final DateTime fetchedAt;
  final bool fromCache;

  const WeatherBundle({
    required this.location,
    required this.current,
    required this.daily,
    required this.river,
    required this.fetchedAt,
    this.fromCache = false,
  });

  static double _d(dynamic v) => v == null ? 0 : (v as num).toDouble();
  static int _i(dynamic v) => v == null ? 0 : (v as num).round();

  /// Membangun objek dari JSON mentah (dipakai untuk data online maupun cache).
  factory WeatherBundle.fromRaw(Map<String, dynamic> raw,
      {bool fromCache = false}) {
    final f = raw['forecast'] as Map<String, dynamic>;
    final c = f['current'] as Map<String, dynamic>;
    final d = f['daily'] as Map<String, dynamic>;
    final dates = (d['time'] as List).cast<String>();
    final daily = <DailyForecast>[];
    for (var i = 0; i < dates.length; i++) {
      daily.add(DailyForecast(
        date: DateTime.parse(dates[i]),
        weatherCode: _i(d['weather_code'][i]),
        tempMax: _d(d['temperature_2m_max'][i]),
        tempMin: _d(d['temperature_2m_min'][i]),
        precipitationSum: _d(d['precipitation_sum'][i]),
        precipitationProbability: _i(d['precipitation_probability_max'][i]),
        windSpeedMax: _d(d['wind_speed_10m_max'][i]),
      ));
    }
    return WeatherBundle(
      location: SavedLocation.fromJson(raw['location'] as Map<String, dynamic>),
      current: CurrentWeather(
        temperature: _d(c['temperature_2m']),
        humidity: _i(c['relative_humidity_2m']),
        precipitation: _d(c['precipitation']),
        weatherCode: _i(c['weather_code']),
        windSpeed: _d(c['wind_speed_10m']),
      ),
      daily: daily,
      river: _parseRiver(raw['flood']),
      fetchedAt: DateTime.parse(raw['fetchedAt'] as String),
      fromCache: fromCache,
    );
  }

  static RiverInfo? _parseRiver(dynamic flood) {
    if (flood is! Map<String, dynamic>) return null;
    final daily = flood['daily'];
    if (daily is! Map<String, dynamic>) return null;
    final times = (daily['time'] as List?)?.cast<String>() ?? const [];
    final values = (daily['river_discharge'] as List?) ?? const [];
    if (times.isEmpty || values.length != times.length) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final past = <double>[];
    final future = <double>[];
    double? todayVal;
    for (var i = 0; i < times.length; i++) {
      final v = values[i];
      if (v == null) continue;
      final day = DateTime.parse(times[i]);
      final val = (v as num).toDouble();
      if (day.isBefore(today)) {
        past.add(val);
      } else {
        future.add(val);
        if (day == today) todayVal = val;
      }
    }
    if (past.isEmpty || future.isEmpty) return null;
    final baseline = past.reduce((a, b) => a + b) / past.length;
    return RiverInfo(
      today: todayVal ?? future.first,
      forecastMax: future.reduce((a, b) => a > b ? a : b),
      baseline30d: baseline,
    );
  }
}

/// Deskripsi kode cuaca WMO dalam Bahasa Indonesia.
String weatherDescription(int code) {
  switch (code) {
    case 0:
      return 'Cerah';
    case 1:
      return 'Cerah berawan';
    case 2:
      return 'Berawan sebagian';
    case 3:
      return 'Berawan tebal';
    case 45:
    case 48:
      return 'Berkabut';
    case 51:
    case 53:
    case 55:
      return 'Gerimis';
    case 56:
    case 57:
      return 'Gerimis dingin';
    case 61:
      return 'Hujan ringan';
    case 63:
      return 'Hujan sedang';
    case 65:
      return 'Hujan lebat';
    case 66:
    case 67:
      return 'Hujan dingin';
    case 71:
    case 73:
    case 75:
    case 77:
      return 'Salju';
    case 80:
      return 'Hujan lokal ringan';
    case 81:
      return 'Hujan lokal sedang';
    case 82:
      return 'Hujan lokal sangat lebat';
    case 85:
    case 86:
      return 'Hujan salju';
    case 95:
      return 'Badai petir';
    case 96:
    case 99:
      return 'Badai petir disertai es';
    default:
      return 'Tidak diketahui';
  }
}

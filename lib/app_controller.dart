import 'package:material_ui/material_ui.dart';

import 'models/location.dart';
import 'models/weather.dart';
import 'services/ai_config.dart';
import 'services/ai_config_store.dart';
import 'services/network.dart';
import 'services/prefs_service.dart';
import 'services/risk_calculator.dart';
import 'services/weather_service.dart';

/// State bersama aplikasi: lokasi pantauan, data cuaca, dan status jaringan.
/// Strategi offline-first: tampilkan cache dulu, lalu perbarui dari internet.
class AppController extends ChangeNotifier {
  final PrefsService prefs;
  final WeatherService weatherService;
  final AiConfigStore aiConfigStore;

  AppController(
      {PrefsService? prefs,
      WeatherService? weatherService,
      AiConfigStore? aiConfigStore})
      : prefs = prefs ?? PrefsService(),
        weatherService = weatherService ?? WeatherService(),
        aiConfigStore = aiConfigStore ?? AiConfigStore();

  AiConfig aiConfig = AiConfig.fromEnvironment;

  SavedLocation location = SavedLocation.defaultLocation;
  WeatherBundle? weather;
  RiskAssessment? risk;
  String? error;
  bool loading = false;

  Future<void> init() async {
    location = await prefs.getLocation();
    aiConfig = await aiConfigStore.load();
    final cache = await prefs.getWeatherCache();
    if (cache != null) {
      try {
        _setWeather(WeatherBundle.fromRaw(cache, fromCache: true));
      } catch (_) {/* cache rusak, abaikan */}
    }
    notifyListeners();
    await refresh();
  }

  void _setWeather(WeatherBundle b) {
    weather = b;
    risk = RiskCalculator.assess(b.daily, river: b.river);
  }

  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final raw = await weatherService.fetchRaw(location);
      _setWeather(WeatherBundle.fromRaw(raw));
      await prefs.setWeatherCache(raw);
    } on NetworkException catch (e) {
      error = e.message;
      // Tandai data yang tampil sebagai cache.
      final cache = await prefs.getWeatherCache();
      if (cache != null) {
        final cached = WeatherBundle.fromRaw(cache, fromCache: true);
        if (cached.location.label == location.label) {
          _setWeather(cached);
        }
      }
    } catch (e) {
      error = 'Terjadi kesalahan tak terduga: $e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> changeLocation(SavedLocation loc) async {
    location = loc;
    await prefs.setLocation(loc);
    if (weather?.location.label != loc.label) {
      weather = null;
      risk = null;
    }
    notifyListeners();
    await refresh();
  }

  /// Ringkasan non-pribadi yang boleh dikirim ke AI (atas persetujuan).
  String? weatherContextForAi() {
    final w = weather;
    final r = risk;
    if (w == null || r == null) return null;
    final days = w.daily.take(3).map((d) =>
        '${d.date.day}/${d.date.month}: ${weatherDescription(d.weatherCode)}, '
        'hujan ${d.precipitationSum.toStringAsFixed(0)} mm, '
        'angin maks ${d.windSpeedMax.toStringAsFixed(0)} km/jam');
    return 'Wilayah: ${w.location.name}\n'
        'Tingkat risiko (indikator aplikasi): ${r.level.label}\n'
        'Alasan: ${r.reasons.join(' ')}\n'
        'Prakiraan 3 hari: ${days.join('; ')}';
  }

  Future<void> saveAiConfig(AiConfig c) async {
    await aiConfigStore.save(c);
    aiConfig = c;
    notifyListeners();
  }

  Future<void> resetAiConfig() async {
    await aiConfigStore.clear();
    aiConfig = await aiConfigStore.load();
    notifyListeners();
  }

  Future<void> wipe() async {
    await prefs.clearAll();
    await aiConfigStore.clear();
    aiConfig = await aiConfigStore.load();
    location = SavedLocation.defaultLocation;
    weather = null;
    risk = null;
    notifyListeners();
  }
}

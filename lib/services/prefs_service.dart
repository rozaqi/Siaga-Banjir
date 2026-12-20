import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/location.dart';

/// SharedPreferences: lokasi pantauan, cache cuaca (offline-first), dan
/// persetujuan pengguna untuk fitur AI.
class PrefsService {
  static const _kLocation = 'location_v1';
  static const _kWeatherCache = 'weather_cache_v1';
  static const _kAiConsent = 'ai_consent_v1';
  static const _kAiConsentAt = 'ai_consent_at_v1';
  static const _kAiWeatherContext = 'ai_weather_context_v1';
  static const _kAiConsentHost = 'ai_consent_host_v1';

  Future<SharedPreferences> get _p => SharedPreferences.getInstance();

  Future<SavedLocation> getLocation() async {
    final s = (await _p).getString(_kLocation);
    if (s == null) return SavedLocation.defaultLocation;
    return SavedLocation.fromJson(jsonDecode(s) as Map<String, dynamic>);
  }

  Future<void> setLocation(SavedLocation loc) async =>
      (await _p).setString(_kLocation, jsonEncode(loc.toJson()));

  Future<Map<String, dynamic>?> getWeatherCache() async {
    final s = (await _p).getString(_kWeatherCache);
    if (s == null) return null;
    try {
      return jsonDecode(s) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> setWeatherCache(Map<String, dynamic> raw) async =>
      (await _p).setString(_kWeatherCache, jsonEncode(raw));

  /// Persetujuan hanya berlaku untuk penyedia (host) yang disetujui.
  Future<bool> getAiConsent({required String host}) async {
    final p = await _p;
    return (p.getBool(_kAiConsent) ?? false) &&
        p.getString(_kAiConsentHost) == host;
  }

  Future<DateTime?> getAiConsentAt() async {
    final s = (await _p).getString(_kAiConsentAt);
    return s == null ? null : DateTime.tryParse(s);
  }

  Future<void> setAiConsent(bool v, {String? host}) async {
    final p = await _p;
    await p.setBool(_kAiConsent, v);
    if (v) {
      await p.setString(_kAiConsentAt, DateTime.now().toIso8601String());
      if (host != null) await p.setString(_kAiConsentHost, host);
    } else {
      await p.remove(_kAiConsentAt);
      await p.remove(_kAiConsentHost);
      await p.remove(_kAiWeatherContext);
    }
  }

  Future<bool> getAiWeatherContext() async =>
      (await _p).getBool(_kAiWeatherContext) ?? false;

  Future<void> setAiWeatherContext(bool v) async =>
      (await _p).setBool(_kAiWeatherContext, v);

  Future<void> clearAll() async => (await _p).clear();
}

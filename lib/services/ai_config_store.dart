import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_config.dart';

/// Menyimpan konfigurasi AI di perangkat.
/// API key disimpan terenkripsi (Android Keystore lewat flutter_secure_storage);
/// base URL dan nama model disimpan di SharedPreferences.
class AiConfigStore {
  static const _kBaseUrl = 'ai_base_url_v1';
  static const _kModel = 'ai_model_v1';
  static const _kApiKey = 'ai_api_key_v1';

  final FlutterSecureStorage _secure;
  AiConfigStore([FlutterSecureStorage? secure])
      : _secure = secure ?? const FlutterSecureStorage();

  Future<AiConfig> load() async {
    const env = AiConfig.fromEnvironment;
    final p = await SharedPreferences.getInstance();
    String? key;
    try {
      key = await _secure.read(key: _kApiKey);
    } catch (_) {
      key = null; // Keystore bermasalah: anggap belum ada key.
    }
    return AiConfig(
      baseUrl: p.getString(_kBaseUrl) ?? env.baseUrl,
      model: p.getString(_kModel) ?? env.model,
      apiKey: (key == null || key.isEmpty) ? env.apiKey : key,
    );
  }

  Future<void> save(AiConfig c) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kBaseUrl, c.baseUrl.trim());
    await p.setString(_kModel, c.model.trim());
    await _secure.write(key: _kApiKey, value: c.apiKey.trim());
  }

  Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kBaseUrl);
    await p.remove(_kModel);
    await _secure.delete(key: _kApiKey);
  }
}

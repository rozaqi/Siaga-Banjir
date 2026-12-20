/// Konfigurasi penyedia AI yang kompatibel dengan format OpenAI
/// Chat Completions (`POST {baseUrl}/chat/completions`).
/// Murni Dart agar bisa dipakai aplikasi maupun skrip evaluasi.
class AiConfig {
  final String baseUrl;
  final String apiKey;
  final String model;

  const AiConfig({
    required this.baseUrl,
    required this.apiKey,
    required this.model,
  });

  /// Nilai bawaan dapat diisi saat build:
  /// --dart-define=AI_BASE_URL=... --dart-define=AI_API_KEY=... --dart-define=AI_MODEL=...
  static const fromEnvironment = AiConfig(
    baseUrl: String.fromEnvironment('AI_BASE_URL',
        defaultValue: 'https://generativelanguage.googleapis.com/v1beta/openai'),
    apiKey: String.fromEnvironment('AI_API_KEY'),
    model: String.fromEnvironment('AI_MODEL', defaultValue: 'gemini-2.5-flash'),
  );

  bool get isConfigured =>
      apiKey.trim().isNotEmpty &&
      model.trim().isNotEmpty &&
      validateBaseUrl(baseUrl) == null;

  /// Nama host penyedia, ditampilkan ke pengguna di layar persetujuan.
  String get providerHost => Uri.tryParse(baseUrl.trim())?.host ?? baseUrl;

  Uri get chatCompletionsUri {
    var base = baseUrl.trim();
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    if (base.endsWith('/chat/completions')) return Uri.parse(base);
    return Uri.parse('$base/chat/completions');
  }

  AiConfig copyWith({String? baseUrl, String? apiKey, String? model}) =>
      AiConfig(
        baseUrl: baseUrl ?? this.baseUrl,
        apiKey: apiKey ?? this.apiKey,
        model: model ?? this.model,
      );

  /// Mengembalikan pesan kesalahan, atau null bila URL valid.
  /// Hanya HTTPS yang diizinkan agar API key & pertanyaan terenkripsi.
  static String? validateBaseUrl(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Base URL wajib diisi';
    final uri = Uri.tryParse(v);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) {
      return 'Format URL tidak valid';
    }
    if (uri.scheme != 'https') return 'Gunakan alamat HTTPS';
    return null;
  }
}

/// Penyedia populer yang mendukung format OpenAI-compatible.
class AiPreset {
  final String name;
  final String baseUrl;
  final String model;
  final String keyUrl;
  const AiPreset(this.name, this.baseUrl, this.model, this.keyUrl);

  static const all = [
    AiPreset('Google Gemini',
        'https://generativelanguage.googleapis.com/v1beta/openai',
        'gemini-2.5-flash', 'https://aistudio.google.com/apikey'),
    AiPreset('OpenAI', 'https://api.openai.com/v1', 'gpt-4o-mini',
        'https://platform.openai.com/api-keys'),
    AiPreset('Groq', 'https://api.groq.com/openai/v1',
        'llama-3.3-70b-versatile', 'https://console.groq.com/keys'),
    AiPreset('OpenRouter', 'https://openrouter.ai/api/v1',
        'google/gemini-2.5-flash', 'https://openrouter.ai/keys'),
    AiPreset('DeepSeek', 'https://api.deepseek.com/v1', 'deepseek-chat',
        'https://platform.deepseek.com/api_keys'),
  ];
}

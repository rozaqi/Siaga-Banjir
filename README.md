<div align="center">

<img src="docs/screenshots/01-cuaca.png" alt="Siaga Banjir" width="220" />

# Siaga Banjir

**An Android app for flood and extreme weather preparedness, built for residents and campus communities.**

![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)
![AI](https://img.shields.io/badge/AI-OpenAI--compatible-412991?logo=openai&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-yellow.svg)

</div>

---

## About

Every rainy season, floods and extreme weather disrupt daily life and university activities across many Indonesian cities. Warnings are scattered across many channels, are often hard to interpret, and become unreachable when the mobile signal drops, which is exactly when people need them most.

**Siaga Banjir** ("Flood Alert") brings everything needed for preparedness into a single app:

- Monitor the **risk level** for floods and extreme weather in a chosen area, based on rainfall, wind, thunderstorm, and river discharge forecasts.
- Record **incident reports** around your home or campus.
- Prepare an **emergency go-bag** with a customizable checklist.
- Access **guides and emergency contacts** that work without an internet connection.
- Ask questions to **Asisten Siaga**, an AI assistant that works with any OpenAI-compatible provider (Google Gemini, OpenAI, Groq, OpenRouter, DeepSeek, and more), with safety guardrails and personal data protection.

The app follows an **offline-first** design: the latest data is cached on the device, so the app stays useful when the connection is lost.

> The app interface is in Indonesian, as it targets users in Indonesia.

## Screenshots

| Risk Status | 7-Day Forecast | Incident Reports |
|:---:|:---:|:---:|
| <img src="docs/screenshots/01-cuaca.png" width="230" /> | <img src="docs/screenshots/02-prakiraan.png" width="230" /> | <img src="docs/screenshots/03-laporan.png" width="230" /> |
| **Report Form** | **Go-Bag Checklist** | **Offline Guide** |
| <img src="docs/screenshots/04-form-laporan.png" width="230" /> | <img src="docs/screenshots/05-tas-siaga.png" width="230" /> | <img src="docs/screenshots/06-panduan.png" width="230" /> |
| **Emergency Contacts** | **AI Consent** | **AI Assistant** |
| <img src="docs/screenshots/07-kontak-darurat.png" width="230" /> | <img src="docs/screenshots/08-persetujuan-ai.png" width="230" /> | <img src="docs/screenshots/09-asisten-ai.png" width="230" /> |
| **AI Settings** | | |
| <img src="docs/screenshots/10-pengaturan-ai.png" width="230" /> | | |

## Key Features

| Feature | Description |
|---|---|
| **Risk Status** | Four levels (Normal, Waspada, Siaga, Awas) with the reasons behind them and recommended actions. |
| **Weather Forecast** | Current conditions and a 7-day forecast: temperature, rainfall, rain probability, and wind. |
| **River Discharge** | Nearby river discharge compared to its 30-day average (GloFAS model). |
| **Incident Reports** | Create, edit, and delete reports of flooding, standing water, fallen trees, and more. |
| **Go-Bag Checklist** | 12 standard emergency items, completion progress, and custom items. |
| **Guides & Contacts** | Steps for before, during, and after a flood or thunderstorm; one-tap dialing for 112, 119, 115, 113, and 110. |
| **AI Assistant** | Preparedness Q&A with safety guardrails and explicit user consent. The provider, API key, and model are configurable in the app. |
| **Privacy** | No GPS, no account; all data can be erased at any time. |

## Tech Stack

- **Framework:** Flutter 3.50, Dart 3.14, Material 3
- **Local storage:** SQLite (`sqflite`) and `shared_preferences`
- **Networking:** `http` with timeout, offline, and server error handling
- **Generative AI:** any provider that supports the OpenAI Chat Completions format
- **Secure storage:** `flutter_secure_storage` (Android Keystore) for the AI API key
- **Weather data:** Open-Meteo Forecast, Flood, and Geocoding APIs

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.50 or newer
- Android Studio with the Android SDK, or an Android device with USB debugging enabled
- (Optional) An API key from an OpenAI-compatible AI provider, for example a free key from [Google AI Studio](https://aistudio.google.com/apikey)

### Installation

```bash
git clone https://github.com/rozaqi/Siaga-Banjir.git
cd Siaga-Banjir
flutter pub get
```

### Running the App

```bash
flutter run
```

The app works fully without an AI provider; in that case the assistant answers from the built-in offline guide.

### Configuring the AI Assistant

The assistant talks to any service that implements the **OpenAI Chat Completions** API (`POST {base URL}/chat/completions`). There are two ways to configure it.

**1. In the app (recommended).** Open *Asisten AI* and tap the settings icon, or go to *Pengaturan > Pengaturan AI*. Pick a preset or fill in the fields manually, tap *Tes koneksi* to verify, then *Simpan*. The API key is stored encrypted on the device.

**2. At build time.** Provide defaults with `--dart-define`:

```bash
flutter run \
  --dart-define=AI_BASE_URL=https://generativelanguage.googleapis.com/v1beta/openai \
  --dart-define=AI_API_KEY=YOUR_API_KEY \
  --dart-define=AI_MODEL=gemini-2.5-flash
```

Values saved in the app take precedence over build-time defaults. When nothing is set, the base URL and model default to Google Gemini.

| Provider | Base URL | Example model |
|---|---|---|
| Google Gemini | `https://generativelanguage.googleapis.com/v1beta/openai` | `gemini-2.5-flash` |
| OpenAI | `https://api.openai.com/v1` | `gpt-4o-mini` |
| Groq | `https://api.groq.com/openai/v1` | `llama-3.3-70b-versatile` |
| OpenRouter | `https://openrouter.ai/api/v1` | `google/gemini-2.5-flash` |
| DeepSeek | `https://api.deepseek.com/v1` | `deepseek-chat` |

Any other OpenAI-compatible endpoint works as well, as long as it is served over HTTPS. Model names change over time, so check your provider's documentation for the current list.

### Building the APK

```bash
flutter build apk --release
```

The output is located at `build/app/outputs/flutter-apk/app-release.apk`. Add the `--dart-define` flags above to ship default AI settings.

### Testing

```bash
# Unit tests for the risk logic, AI client, and AI guardrails
flutter test

# Evaluate AI answer quality against 12 test cases
AI_API_KEY=YOUR_API_KEY dart run tool/ai_eval.dart

# Evaluate another provider
AI_BASE_URL=https://api.openai.com/v1 AI_MODEL=gpt-4o-mini AI_API_KEY=YOUR_API_KEY dart run tool/ai_eval.dart
```

AI evaluation results are written to `docs/hasil_evaluasi_ai.md`.

## How It Works

### Risk Assessment

The risk level is computed with transparent rules in `lib/services/risk_calculator.dart`. Daily rainfall thresholds follow the rainfall intensity categories of BMKG (Indonesian Agency for Meteorology, Climatology, and Geophysics).

| Indicator (next 3 days) | Waspada (Watch) | Siaga (Alert) | Awas (Warning) |
|---|---|---|---|
| Daily rainfall | 50 mm or more | 100 mm or more | Above 150 mm |
| 3-day accumulated rainfall | | 150 mm or more | |
| Maximum wind speed | 40 km/h or more | 60 km/h or more | |
| Thunderstorm (WMO code 95 and above) | Yes | | |
| River discharge vs. 30-day average | 1.5x | 2x | 3x |

> This level is a supporting indicator, not an official early warning. Always follow information from BMKG and your local disaster management agency (BPBD).

### Offline-First

1. On launch, the app immediately shows the last cached weather data.
2. It then tries to refresh the data from the internet.
3. If that fails (no signal, a 15-second timeout, or a server error), the app shows a clear message, a *Retry* button, and the time of the last update.
4. Reports, the go-bag checklist, guides, and emergency contacts work fully offline.

### AI Assistant and Guardrails

The assistant uses a *system prompt* that restricts its topic, answer style, and behavior (see `lib/services/ai_service.dart`). Because the guardrails run inside the app, they apply regardless of which AI provider is configured. They live in `lib/services/ai_guardrail.dart`:

- **Explicit consent** is required before the AI feature can be used, and it can be revoked at any time. Switching to a different provider asks for consent again.
- **Personal data masking:** national ID numbers (NIK), phone numbers, and email addresses are removed on the device before any text is sent.
- **Emergency detection:** words such as *terseret* (swept away), *tenggelam* (drowning), or *tersengat* (electrocuted) immediately show a 112 call button without waiting for the AI.
- **Answer checks:** risky advice, such as wading through currents or touching cables, triggers a system warning.
- **A disclaimer** on every answer, and filtered responses (`content_filter`) from the provider are handled gracefully.
- **Input limits** of 500 characters and a minimum 3-second gap between questions.

## Project Structure

```
lib/
├── main.dart                  # App entry point and theme
├── app_controller.dart        # Shared state and offline-first strategy
├── data/
│   └── static_content.dart    # Guides, emergency contacts, and offline FAQ
├── models/                    # Location, weather, report, and checklist models
├── screens/                   # All app screens
├── services/
│   ├── network.dart           # Network error handling
│   ├── weather_service.dart   # Open-Meteo integration
│   ├── risk_calculator.dart   # Risk level rules
│   ├── db_service.dart        # SQLite database
│   ├── prefs_service.dart     # Cache, location, and AI consent
│   ├── ai_config.dart         # AI provider settings and presets
│   ├── ai_config_store.dart   # Encrypted API key storage
│   ├── ai_service.dart        # OpenAI-compatible client and system prompt
│   └── ai_guardrail.dart      # Validation, data masking, emergency detection
└── widgets/                   # Shared UI components
test/                          # Unit tests
tool/ai_eval.dart              # AI quality evaluation script
docs/screenshots/              # Screenshots
```

## Privacy and Permissions

The app requests a single permission:

| Permission | Purpose |
|---|---|
| `INTERNET` | Fetch weather and river discharge data and access the AI assistant. |

The AI API key is stored encrypted with the Android Keystore and is never written to the source code.

The app does **not** use GPS location, the camera, contacts, or external storage. The monitored area is chosen by searching for a city name. The call buttons open the phone dialer with the number prefilled instead of placing the call automatically, so the `CALL_PHONE` permission is not needed.

Data handling follows the principles of **Indonesia's Personal Data Protection Law (UU No. 27 Tahun 2022)**: data minimization, explicit consent, the right to withdraw consent, and the right to erase all data via *Pengaturan > Hapus semua data saya* (Settings > Delete all my data).

## Data Sources

| Source | Used for | License |
|---|---|---|
| [Open-Meteo Forecast API](https://open-meteo.com/en/docs) | Current weather and 7-day forecast | CC BY 4.0 |
| [Open-Meteo Flood API](https://open-meteo.com/en/docs/flood-api) | River discharge from the GloFAS model, Copernicus EMS | CC BY 4.0 |
| [Open-Meteo Geocoding API](https://open-meteo.com/en/docs/geocoding-api) | City name search | CC BY 4.0 |
| OpenAI-compatible AI provider of your choice | Generative AI assistant | Provider's terms |
| [BMKG](https://www.bmkg.go.id) and [BNPB](https://bnpb.go.id) | Rainfall categories and guide content | |

## License

Distributed under the **MIT License**. See [LICENSE](LICENSE) for details.

## Disclaimer

Siaga Banjir is an educational and preparedness tool, not an official early warning system. In an emergency, call **112** immediately and follow the instructions of officials on the ground.

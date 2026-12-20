import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../models/weather.dart';
import '../services/risk_calculator.dart';
import '../widgets/common.dart';
import 'location_search_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatelessWidget {
  final AppController controller;
  const DashboardScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final w = controller.weather;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Siaga Banjir'),
            actions: [
              IconButton(
                tooltip: 'Ganti lokasi',
                icon: const Icon(Icons.location_on_outlined),
                onPressed: () async {
                  final loc = await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const LocationSearchScreen()));
                  if (loc != null) controller.changeLocation(loc);
                },
              ),
              IconButton(
                tooltip: 'Pengaturan & privasi',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            SettingsScreen(controller: controller))),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: controller.refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (controller.loading) const LinearProgressIndicator(),
                if (controller.loading) const SizedBox(height: 12),
                _LocationHeader(controller: controller),
                const SizedBox(height: 12),
                if (controller.error != null) ...[
                  InfoBanner(
                    icon: Icons.wifi_off,
                    color: Colors.orange,
                    text: w != null
                        ? '${controller.error}\nData terakhir: ${_fmt(w.fetchedAt)}'
                        : controller.error!,
                    action: TextButton(
                        onPressed: controller.refresh,
                        child: const Text('Coba lagi')),
                  ),
                  const SizedBox(height: 12),
                ],
                if (w == null && !controller.loading)
                  const EmptyState(
                      icon: Icons.cloud_off,
                      title: 'Belum ada data cuaca',
                      subtitle:
                          'Sambungkan ke internet lalu tarik layar ke bawah untuk memuat.'),
                if (w != null) ...[
                  _RiskCard(risk: controller.risk!),
                  const SizedBox(height: 12),
                  _CurrentCard(w: w),
                  const SizedBox(height: 12),
                  if (w.river != null) ...[
                    _RiverCard(river: w.river!),
                    const SizedBox(height: 12),
                  ],
                  _ForecastCard(daily: w.daily),
                  const SizedBox(height: 12),
                  const _Attribution(),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  static String _fmt(DateTime d) =>
      DateFormat('d MMM yyyy, HH:mm').format(d);
}

class _LocationHeader extends StatelessWidget {
  final AppController controller;
  const _LocationHeader({required this.controller});

  @override
  Widget build(BuildContext context) {
    final w = controller.weather;
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(controller.location.name, style: t.headlineSmall),
      Text(controller.location.region, style: t.bodyMedium),
      if (w != null)
        Text(
          '${w.fromCache ? 'Data tersimpan (offline)' : 'Diperbarui'}: '
          '${DashboardScreen._fmt(w.fetchedAt)}',
          style: t.bodySmall,
        ),
    ]);
  }
}

class _RiskCard extends StatelessWidget {
  final RiskAssessment risk;
  const _RiskCard({required this.risk});

  @override
  Widget build(BuildContext context) {
    final c = riskColor(risk.level);
    return Card(
      color: c.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c, width: 1.5)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.warning_amber_rounded, color: c, size: 32),
            const SizedBox(width: 8),
            Text('Status: ${risk.level.label.toUpperCase()}',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: c, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 8),
          for (final r in risk.reasons) Text('• $r'),
          const Divider(height: 20),
          Text('Saran: ${risk.level.advice}',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            'Indikator aplikasi berdasarkan data model, bukan peringatan dini resmi. '
            'Selalu ikuti informasi BMKG & BPBD.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ]),
      ),
    );
  }
}

class _CurrentCard extends StatelessWidget {
  final WeatherBundle w;
  const _CurrentCard({required this.w});

  @override
  Widget build(BuildContext context) {
    final c = w.current;
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Cuaca saat ini', style: t.titleMedium),
          const SizedBox(height: 8),
          Row(children: [
            Text('${c.temperature.toStringAsFixed(1)}°C',
                style: t.displaySmall),
            const SizedBox(width: 16),
            Expanded(
                child: Text(weatherDescription(c.weatherCode),
                    style: t.titleMedium)),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 16, runSpacing: 8, children: [
            _Stat(Icons.water_drop_outlined, 'Kelembapan', '${c.humidity}%'),
            _Stat(Icons.umbrella_outlined, 'Hujan',
                '${c.precipitation.toStringAsFixed(1)} mm'),
            _Stat(Icons.air, 'Angin',
                '${c.windSpeed.toStringAsFixed(0)} km/jam'),
          ]),
        ]),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _Stat(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18),
        const SizedBox(width: 4),
        Text('$label: ', style: Theme.of(context).textTheme.bodySmall),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ]);
}

class _RiverCard extends StatelessWidget {
  final RiverInfo river;
  const _RiverCard({required this.river});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.waves, size: 32),
        title: const Text('Debit sungai terdekat (model GloFAS)'),
        subtitle: Text(
            'Hari ini ${river.today.toStringAsFixed(1)} m³/s · '
            'Puncak 7 hari ${river.forecastMax.toStringAsFixed(1)} m³/s\n'
            'Rata-rata 30 hari ${river.baseline30d.toStringAsFixed(1)} m³/s '
            '(${river.ratio.toStringAsFixed(2)}×)'),
        isThreeLine: true,
      ),
    );
  }
}

class _ForecastCard extends StatelessWidget {
  final List<DailyForecast> daily;
  const _ForecastCard({required this.daily});

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('EEE d/M');
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(children: [
          const ListTile(title: Text('Prakiraan 7 hari')),
          for (final d in daily)
            ListTile(
              dense: true,
              leading: SizedBox(width: 64, child: Text(df.format(d.date))),
              title: Text(weatherDescription(d.weatherCode)),
              subtitle: Text(
                  '${d.tempMin.toStringAsFixed(0)}–${d.tempMax.toStringAsFixed(0)}°C · '
                  'angin ${d.windSpeedMax.toStringAsFixed(0)} km/jam'),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${d.precipitationSum.toStringAsFixed(0)} mm',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: d.precipitationSum >= 50
                              ? Colors.red
                              : d.precipitationSum >= 20
                                  ? Colors.orange
                                  : null)),
                  Text('${d.precipitationProbability}%',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
        ]),
      ),
    );
  }
}

class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Sumber data:', style: Theme.of(context).textTheme.labelLarge),
      TextButton(
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: () => openUrl(context, 'https://open-meteo.com/'),
        child: const Text('Cuaca: Open-Meteo.com (CC BY 4.0)'),
      ),
      TextButton(
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: () =>
            openUrl(context, 'https://open-meteo.com/en/docs/flood-api'),
        child: const Text('Debit sungai: GloFAS, Copernicus EMS via Open-Meteo'),
      ),
      TextButton(
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: () => openUrl(context, 'https://www.bmkg.go.id/'),
        child: const Text('Peringatan resmi: BMKG (bmkg.go.id)'),
      ),
    ]);
  }
}

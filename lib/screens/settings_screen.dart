import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import 'ai_settings_screen.dart';

class SettingsScreen extends StatefulWidget {
  final AppController controller;
  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _consent = false;
  DateTime? _consentAt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = widget.controller.prefs;
    final c =
        await p.getAiConsent(host: widget.controller.aiConfig.providerHost);
    final at = await p.getAiConsentAt();
    if (mounted) {
      setState(() {
        _consent = c;
        _consentAt = at;
      });
    }
  }

  Future<void> _wipe() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus semua data?'),
        content: const Text(
            'Semua laporan, checklist, cache cuaca, lokasi pantauan, dan persetujuan AI '
            'akan dihapus permanen dari perangkat ini. Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Hapus semua')),
        ],
      ),
    );
    if (ok != true) return;
    await DbService.instance.wipeAll();
    await widget.controller.wipe();
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Semua data dihapus. Buka ulang tab lain untuk memuat ulang.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan & Privasi')),
      body: ListView(children: [
        ListTile(
          leading: const Icon(Icons.place_outlined),
          title: const Text('Wilayah pantauan'),
          subtitle: Text(widget.controller.location.label),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.smart_toy_outlined),
          title: const Text('Persetujuan Asisten AI'),
          subtitle: Text(_consent
              ? 'Disetujui ${_consentAt == null ? '' : DateFormat('d MMM yyyy HH:mm').format(_consentAt!)}'
              : 'Belum/tidak disetujui'),
          value: _consent,
          onChanged: (v) async {
            if (v) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Berikan persetujuan dari tab Asisten AI.')));
              return;
            }
            await widget.controller.prefs.setAiConsent(false);
            _load();
          },
        ),
        ListTile(
          leading: const Icon(Icons.tune),
          title: const Text('Pengaturan AI'),
          subtitle: Text(widget.controller.aiConfig.isConfigured
              ? '${widget.controller.aiConfig.providerHost} · ${widget.controller.aiConfig.model}'
              : 'Belum diatur (base URL, API key, model)'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        AiSettingsScreen(controller: widget.controller)));
            _load();
          },
        ),
        const Divider(),
        const ListTile(
          leading: Icon(Icons.shield_outlined),
          title: Text('Ringkasan privasi'),
          subtitle: Text(
              '• Tidak memakai GPS, kontak, kamera, atau penyimpanan eksternal.\n'
              '• Satu-satunya izin: INTERNET (ambil data cuaca & AI).\n'
              '• Laporan & checklist hanya tersimpan di perangkat.\n'
              '• Data ke AI hanya setelah persetujuan, dengan penyamaran data pribadi.\n'
              '• API key AI disimpan terenkripsi di perangkat.\n'
              '• Anda dapat menghapus seluruh data kapan saja.'),
          isThreeLine: true,
        ),
        ListTile(
          leading: const Icon(Icons.delete_forever, color: Colors.red),
          title: const Text('Hapus semua data saya'),
          subtitle: const Text('Hak penghapusan data pribadi (UU No. 27/2022)'),
          onTap: _wipe,
        ),
        const Divider(),
        const ListTile(
            title: Text('Sumber data & layanan'),
            subtitle: Text('Klik untuk membuka')),
        ListTile(
          dense: true,
          title: const Text('Open-Meteo Forecast, Flood & Geocoding API'),
          subtitle: const Text('open-meteo.com — CC BY 4.0'),
          onTap: () => openUrl(context, 'https://open-meteo.com/'),
        ),
        ListTile(
          dense: true,
          title: const Text('GloFAS — Copernicus Emergency Management Service'),
          subtitle: const Text('Data debit sungai'),
          onTap: () => openUrl(context, 'https://global-flood.emergency.copernicus.eu/'),
        ),
        ListTile(
          dense: true,
          title: const Text('Penyedia AI (OpenAI-compatible)'),
          subtitle: Text(widget.controller.aiConfig.providerHost),
          onTap: () => openUrl(context,
              'https://${widget.controller.aiConfig.providerHost}'),
        ),
        const AboutListTile(
          icon: Icon(Icons.info_outline),
          applicationName: 'Siaga Banjir',
          applicationVersion: '1.0.0',
          applicationLegalese:
              'Proyek UTS Pemrograman Bergerak — Universitas Siber Asia 2026/2027',
        ),
      ]),
    );
  }
}

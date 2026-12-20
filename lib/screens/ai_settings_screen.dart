import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../services/ai_config.dart';
import '../services/ai_service.dart';
import '../services/network.dart';
import '../widgets/common.dart';

/// Mengatur penyedia AI: base URL, API key, dan model (format OpenAI-compatible).
class AiSettingsScreen extends StatefulWidget {
  final AppController controller;
  const AiSettingsScreen({super.key, required this.controller});

  @override
  State<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends State<AiSettingsScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _url;
  late final TextEditingController _key;
  late final TextEditingController _model;
  bool _showKey = false;
  bool _testing = false;
  String? _testResult;
  bool _testOk = false;

  @override
  void initState() {
    super.initState();
    final c = widget.controller.aiConfig;
    _url = TextEditingController(text: c.baseUrl);
    _key = TextEditingController(text: c.apiKey);
    _model = TextEditingController(text: c.model);
  }

  @override
  void dispose() {
    _url.dispose();
    _key.dispose();
    _model.dispose();
    super.dispose();
  }

  AiConfig get _current => AiConfig(
      baseUrl: _url.text.trim(),
      apiKey: _key.text.trim(),
      model: _model.text.trim());

  AiPreset? get _matchingPreset {
    for (final p in AiPreset.all) {
      if (p.baseUrl == _url.text.trim()) return p;
    }
    return null;
  }

  void _applyPreset(AiPreset p) {
    setState(() {
      _url.text = p.baseUrl;
      _model.text = p.model;
      _testResult = null;
    });
  }

  Future<void> _test() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _testing = true;
      _testResult = null;
    });
    try {
      final reply = await AiService(_current)
          .ask('Tes koneksi. Jawab singkat: apa isi utama tas siaga banjir?');
      _testOk = true;
      _testResult = 'Berhasil terhubung.\n\nContoh jawaban: '
          '${reply.length > 160 ? '${reply.substring(0, 160)}...' : reply}';
    } on NetworkException catch (e) {
      _testOk = false;
      _testResult = e.message;
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await widget.controller.saveAiConfig(_current);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan AI disimpan.')));
    Navigator.pop(context);
  }

  Future<void> _reset() async {
    await widget.controller.resetAiConfig();
    final c = widget.controller.aiConfig;
    setState(() {
      _url.text = c.baseUrl;
      _key.text = c.apiKey;
      _model.text = c.model;
      _testResult = null;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('API key dihapus dan pengaturan dikembalikan ke bawaan.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final preset = _matchingPreset;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan AI')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
                'Asisten Siaga dapat memakai penyedia AI apa pun yang mendukung '
                'format OpenAI Chat Completions. Pilih preset atau isi manual.'),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final p in AiPreset.all)
                ChoiceChip(
                  label: Text(p.name),
                  selected: preset == p,
                  onSelected: (_) => _applyPreset(p),
                ),
            ]),
            const SizedBox(height: 16),
            TextFormField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Base URL *',
                hintText: 'https://api.contoh.com/v1',
                helperText: 'Aplikasi memanggil {base URL}/chat/completions',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
              validator: (v) => AiConfig.validateBaseUrl(v ?? ''),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _key,
              obscureText: !_showKey,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'API key *',
                border: const OutlineInputBorder(),
                helperText: 'Disimpan terenkripsi di perangkat ini',
                suffixIcon: IconButton(
                  tooltip: _showKey ? 'Sembunyikan' : 'Tampilkan',
                  icon: Icon(_showKey ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _showKey = !_showKey),
                ),
              ),
              validator: (v) {
                final s = v?.trim() ?? '';
                if (s.isEmpty) return 'API key wajib diisi';
                if (s.length < 8) return 'API key terlalu pendek';
                if (s.contains(' ')) return 'API key tidak boleh berisi spasi';
                return null;
              },
            ),
            if (preset != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => openUrl(context, preset.keyUrl),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: Text('Dapatkan API key ${preset.name}'),
                ),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _model,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Model *',
                hintText: 'mis. gemini-2.5-flash, gpt-4o-mini',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v?.trim() ?? '').isEmpty ? 'Nama model wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            if (_testResult != null) ...[
              InfoBanner(
                icon: _testOk ? Icons.check_circle : Icons.error_outline,
                color: _testOk ? Colors.green : Colors.red,
                text: _testResult!,
              ),
              const SizedBox(height: 12),
            ],
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _testing ? null : _test,
                  icon: _testing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.network_check),
                  label: const Text('Tes koneksi'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save),
                  label: const Text('Simpan'),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus API key & kembalikan bawaan'),
            ),
            const SizedBox(height: 8),
            const Text(
              'Hanya alamat HTTPS yang diizinkan. Mengganti penyedia akan meminta '
              'persetujuan ulang karena data dikirim ke pihak yang berbeda.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

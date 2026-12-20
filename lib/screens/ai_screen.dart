import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../data/static_content.dart';
import '../services/ai_guardrail.dart';
import '../services/ai_service.dart';
import 'ai_settings_screen.dart';
import '../services/network.dart';
import '../widgets/common.dart';

class _Msg {
  final bool fromUser;
  final String text;
  final bool piiRedacted;
  final bool emergency;
  final bool offline;
  _Msg(this.fromUser, this.text,
      {this.piiRedacted = false,
      this.emergency = false,
      this.offline = false});
}

/// Asisten Siaga berbasis AI generatif (penyedia dapat diatur) dengan
/// guardrail & persetujuan pengguna.
class AiScreen extends StatefulWidget {
  final AppController controller;
  const AiScreen({super.key, required this.controller});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_Msg>[];
  bool? _consent;
  bool _withWeather = false;
  bool _sending = false;
  DateTime? _lastSent;

  static const _suggestions = [
    'Apa isi tas siaga banjir?',
    'Apa yang harus dilakukan jika air mulai masuk rumah?',
    'Dengan cuaca minggu ini, apa yang perlu saya siapkan?',
    'Bagaimana aman saat badai petir di kampus?',
  ];

  AiService get _ai => AiService(widget.controller.aiConfig);
  String _host = '';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _loadConsent();
  }

  void _onControllerChanged() {
    if (widget.controller.aiConfig.providerHost != _host) _loadConsent();
  }

  Future<void> _openAiSettings() => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => AiSettingsScreen(controller: widget.controller)));

  Future<void> _loadConsent() async {
    final p = widget.controller.prefs;
    _host = widget.controller.aiConfig.providerHost;
    final c = await p.getAiConsent(host: _host);
    final w = await p.getAiWeatherContext();
    if (mounted) {
      setState(() {
        _consent = c;
        _withWeather = w;
      });
    }
  }

  Future<void> _setConsent(bool v) async {
    await widget.controller.prefs
        .setAiConsent(v, host: widget.controller.aiConfig.providerHost);
    _loadConsent();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send([String? preset]) async {
    final raw = preset ?? _input.text;
    final check = AiGuardrail.checkInput(raw);
    if (check.rejected) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(check.rejectReason!)));
      return;
    }
    // Batas laju sederhana untuk mencegah spam permintaan.
    if (_lastSent != null &&
        DateTime.now().difference(_lastSent!) < const Duration(seconds: 3)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tunggu sebentar sebelum bertanya lagi.')));
      return;
    }
    _lastSent = DateTime.now();
    _input.clear();

    final history = _messages
        .where((m) => !m.offline)
        .map((m) => ChatTurn(m.fromUser, m.text))
        .toList();
    setState(() {
      // Yang ditampilkan & dikirim adalah versi yang sudah disamarkan.
      _messages.add(_Msg(true, check.sanitized,
          piiRedacted: check.hadPersonalData, emergency: check.isEmergency));
      _sending = true;
    });
    _scrollDown();

    _Msg reply;
    if (!_ai.isConfigured) {
      reply = _Msg(false, OfflineFaq.answer(check.sanitized), offline: true);
    } else {
      try {
        final ctx = _withWeather ? widget.controller.weatherContextForAi() : null;
        final out = await _ai.ask(check.sanitized,
            weatherContext: ctx, history: history);
        reply = _Msg(
            false, AiGuardrail.postProcess(out, emergency: check.isEmergency));
      } on NetworkException catch (e) {
        reply = _Msg(false,
            '${e.message}\n\n${OfflineFaq.answer(check.sanitized)}',
            offline: true);
      }
    }
    if (!mounted) return;
    setState(() {
      _messages.add(reply);
      _sending = false;
    });
    _scrollDown();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten Siaga (AI)'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan AI',
            icon: const Icon(Icons.tune),
            onPressed: _openAiSettings,
          ),
          if (_consent == true)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'clear') setState(_messages.clear);
                if (v == 'revoke') {
                  setState(_messages.clear);
                  _setConsent(false);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'clear', child: Text('Hapus percakapan')),
                PopupMenuItem(
                    value: 'revoke', child: Text('Cabut persetujuan AI')),
              ],
            ),
        ],
      ),
      body: switch (_consent) {
        null => const Center(child: CircularProgressIndicator()),
        false => _ConsentView(
            host: _host, onAccept: () => _setConsent(true)),
        true => _chat(context),
      },
    );
  }

  Widget _chat(BuildContext context) {
    return Column(children: [
      if (!_ai.isConfigured)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: InfoBanner(
            icon: Icons.key_off,
            color: Colors.blueGrey,
            text: 'Penyedia AI belum diatur. Asisten memakai jawaban panduan offline.',
            action: TextButton(
                onPressed: _openAiSettings, child: const Text('Atur')),
          ),
        ),
      SwitchListTile(
        dense: true,
        title: const Text('Sertakan ringkasan cuaca wilayah pantauan'),
        subtitle: const Text('Hanya nama wilayah, status risiko & prakiraan 3 hari'),
        value: _withWeather,
        onChanged: (v) async {
          await widget.controller.prefs.setAiWeatherContext(v);
          setState(() => _withWeather = v);
        },
      ),
      const Divider(height: 1),
      Expanded(
        child: _messages.isEmpty
            ? ListView(padding: const EdgeInsets.all(16), children: [
                Text('Contoh pertanyaan:',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final s in _suggestions)
                    ActionChip(label: Text(s), onPressed: () => _send(s)),
                ]),
              ])
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length + (_sending ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == _messages.length) {
                    return const Padding(
                      padding: EdgeInsets.all(8),
                      child: Row(children: [
                        SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                        SizedBox(width: 8),
                        Text('Asisten sedang menyusun jawaban…'),
                      ]),
                    );
                  }
                  return _Bubble(msg: _messages[i]);
                },
              ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 4,
                maxLength: AiGuardrail.maxInputLength,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: const InputDecoration(
                  hintText: 'Tanya soal banjir & cuaca ekstrem…',
                  border: OutlineInputBorder(),
                  counterText: '',
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _sending ? null : () => _send(),
              icon: const Icon(Icons.send),
            ),
          ]),
        ),
      ),
    ]);
  }
}

class _Bubble extends StatelessWidget {
  final _Msg msg;
  const _Bubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment:
          msg.fromUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (msg.fromUser && msg.emergency)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InfoBanner(
              icon: Icons.emergency,
              color: Colors.red,
              text: 'Terdeteksi kondisi darurat. Jangan menunggu jawaban AI.',
              action: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => callNumber(context, '112'),
                child: const Text('112'),
              ),
            ),
          ),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.85),
          decoration: BoxDecoration(
            color: msg.fromUser
                ? cs.primaryContainer
                : msg.offline
                    ? cs.surfaceContainerHighest
                    : cs.secondaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: SelectableText(msg.text),
        ),
        if (msg.piiRedacted)
          Text('🔒 Data pribadi disamarkan sebelum dikirim ke AI',
              style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _ConsentView extends StatelessWidget {
  final String host;
  final VoidCallback onAccept;
  const _ConsentView({required this.host, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Icon(Icons.privacy_tip_outlined, size: 56),
      const SizedBox(height: 12),
      Text('Persetujuan penggunaan Asisten AI',
          style: t.titleLarge, textAlign: TextAlign.center),
      const SizedBox(height: 16),
      const Text(
          'Asisten Siaga memakai layanan AI pihak ketiga untuk menjawab '
          'pertanyaan seputar kesiapsiagaan banjir dan cuaca ekstrem.'),
      const SizedBox(height: 8),
      Text('Penyedia saat ini: ${host.isEmpty ? '-' : host}',
          style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 12),
      Text('Yang dikirim ke penyedia AI:', style: t.titleSmall),
      const Text('• Teks pertanyaan Anda, setelah NIK, nomor HP, dan email otomatis disamarkan.\n'
          '• (Opsional, bisa dimatikan) ringkasan cuaca wilayah pantauan: nama kota, status risiko, prakiraan 3 hari.'),
      const SizedBox(height: 8),
      Text('Yang TIDAK pernah dikirim:', style: t.titleSmall),
      const Text('• Laporan kejadian, checklist, koordinat GPS, atau identitas Anda.'),
      const SizedBox(height: 8),
      Text('Penting:', style: t.titleSmall),
      const Text('• Jawaban AI bisa keliru dan bukan pengganti arahan BMKG/BPBD/petugas.\n'
          '• Percakapan tidak disimpan di perangkat dan hilang saat aplikasi ditutup.\n'
          '• Persetujuan dapat dicabut kapan saja dari menu ⋮ atau Pengaturan.\n'
          '• Bila penyedia AI diganti, persetujuan akan diminta ulang.'),
      const SizedBox(height: 24),
      FilledButton(
          onPressed: onAccept, child: const Text('Saya mengerti & setuju')),
      const SizedBox(height: 8),
      const Text(
        'Jika tidak setuju, fitur lain (cuaca, laporan, tas siaga, panduan) tetap bisa dipakai.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12),
      ),
    ]);
  }
}

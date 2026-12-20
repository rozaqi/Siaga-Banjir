import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/flood_report.dart';
import '../services/db_service.dart';

class ReportFormScreen extends StatefulWidget {
  final FloodReport? existing;
  const ReportFormScreen({super.key, this.existing});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _location;
  late final TextEditingController _level;
  late final TextEditingController _desc;
  late String _category;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _location = TextEditingController(text: e?.location ?? '');
    _level = TextEditingController(text: e == null ? '' : '${e.waterLevelCm}');
    _desc = TextEditingController(text: e?.description ?? '');
    _category = e?.category ?? FloodReport.categories.first;
  }

  @override
  void dispose() {
    for (final c in [_title, _location, _level, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  static final _phoneLike = RegExp(r'(\+62|62|0)8\d{7,}');
  static final _nikLike = RegExp(r'\d{16}');

  String? _noPersonalData(String v) {
    if (_phoneLike.hasMatch(v.replaceAll(RegExp(r'[\s\-]'), '')) ||
        _nikLike.hasMatch(v)) {
      return 'Jangan cantumkan nomor HP/NIK (data pribadi)';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final report = FloodReport(
      id: widget.existing?.id,
      title: _title.text.trim(),
      category: _category,
      location: _location.text.trim(),
      waterLevelCm: int.parse(_level.text.trim()),
      description: _desc.text.trim(),
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );
    try {
      if (report.id == null) {
        await DbService.instance.insertReport(report);
      } else {
        await DbService.instance.updateReport(report);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.existing == null ? 'Laporan Baru' : 'Ubah Laporan')),
      body: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              maxLength: 60,
              decoration: const InputDecoration(
                  labelText: 'Judul kejadian *',
                  hintText: 'mis. Genangan di gerbang kampus',
                  border: OutlineInputBorder()),
              validator: (v) {
                final s = v?.trim() ?? '';
                if (s.isEmpty) return 'Judul wajib diisi';
                if (s.length < 5) return 'Judul minimal 5 karakter';
                return _noPersonalData(s);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                  labelText: 'Kategori', border: OutlineInputBorder()),
              items: [
                for (final c in FloodReport.categories)
                  DropdownMenuItem(value: c, child: Text(c))
              ],
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _location,
              maxLength: 80,
              decoration: const InputDecoration(
                  labelText: 'Lokasi umum *',
                  hintText: 'mis. Jl. Harsono RM depan halte (bukan alamat rumah)',
                  border: OutlineInputBorder()),
              validator: (v) {
                final s = v?.trim() ?? '';
                if (s.isEmpty) return 'Lokasi wajib diisi';
                if (s.length < 3) return 'Lokasi terlalu pendek';
                return _noPersonalData(s);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _level,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                  labelText: 'Perkiraan tinggi air (cm) *',
                  helperText: 'Isi 0 bila tidak ada genangan (mis. pohon tumbang)',
                  suffixText: 'cm',
                  border: OutlineInputBorder()),
              validator: (v) {
                final n = int.tryParse(v?.trim() ?? '');
                if (n == null) return 'Masukkan angka';
                if (n < 0 || n > 500) return 'Rentang valid 0–500 cm';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              maxLength: 300,
              maxLines: 4,
              decoration: const InputDecoration(
                  labelText: 'Keterangan (opsional)',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder()),
              validator: (v) => _noPersonalData(v ?? ''),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: const Text('Simpan'),
            ),
            const SizedBox(height: 8),
            const Text(
              'Laporan disimpan hanya di perangkat ini (SQLite) dan tidak dikirim ke server mana pun.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

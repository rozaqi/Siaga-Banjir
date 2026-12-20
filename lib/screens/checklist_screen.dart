import 'package:material_ui/material_ui.dart';

import '../models/flood_report.dart';
import '../services/db_service.dart';

/// Checklist tas siaga bencana (tersimpan di SQLite).
class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key});

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  List<ChecklistItem> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await DbService.instance.getChecklist();
    if (mounted) {
      setState(() {
        _items = items;
        _loading = false;
      });
    }
  }

  Future<void> _addItem() async {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Tambah barang'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            maxLength: 50,
            decoration: const InputDecoration(hintText: 'mis. Obat asma'),
            validator: (v) {
              final s = v?.trim() ?? '';
              if (s.length < 2) return 'Minimal 2 karakter';
              if (_items.any((i) => i.name.toLowerCase() == s.toLowerCase())) {
                return 'Barang sudah ada di daftar';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(c, ctrl.text.trim());
                }
              },
              child: const Text('Tambah')),
        ],
      ),
    );
    if (name != null) {
      await DbService.instance.addChecklistItem(name);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _items.where((i) => i.checked).length;
    final progress = _items.isEmpty ? 0.0 : done / _items.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tas Siaga'),
        actions: [
          IconButton(
            tooltip: 'Kosongkan centang',
            icon: const Icon(Icons.restart_alt),
            onPressed: () async {
              await DbService.instance.resetChecklist();
              _load();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah barang',
        onPressed: _addItem,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$done dari ${_items.length} barang siap',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                            value: progress,
                            minHeight: 10,
                            borderRadius: BorderRadius.circular(5)),
                        const SizedBox(height: 4),
                        Text(progress == 1
                            ? '✅ Tas siaga lengkap!'
                            : 'Lengkapi tas siaga sebelum musim hujan puncak.'),
                      ]),
                ),
                for (final item in _items)
                  Dismissible(
                    key: ValueKey(item.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete, color: Colors.white)),
                    onDismissed: (_) async {
                      await DbService.instance.deleteChecklistItem(item.id!);
                      _load();
                    },
                    child: CheckboxListTile(
                      value: item.checked,
                      title: Text(item.name,
                          style: TextStyle(
                              decoration: item.checked
                                  ? TextDecoration.lineThrough
                                  : null)),
                      onChanged: (v) async {
                        await DbService.instance.setChecked(item.id!, v!);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/flood_report.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import 'report_form_screen.dart';

/// Catatan kejadian banjir/cuaca ekstrem di sekitar rumah atau kampus.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late Future<List<FloodReport>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() => _future = DbService.instance.getReports());

  Future<void> _openForm([FloodReport? r]) async {
    final saved = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => ReportFormScreen(existing: r)));
    if (saved == true) _reload();
  }

  Future<bool> _confirmDelete(FloodReport r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus laporan?'),
        content: Text('"${r.title}" akan dihapus permanen dari perangkat ini.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) {
      await DbService.instance.deleteReport(r.id!);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Kejadian')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Lapor'),
      ),
      body: FutureBuilder<List<FloodReport>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Gagal membaca database: ${snap.error}'));
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.assignment_outlined,
              title: 'Belum ada laporan',
              subtitle:
                  'Catat genangan, banjir, atau pohon tumbang yang Anda lihat. '
                  'Data hanya tersimpan di perangkat ini dan bisa dibuat tanpa internet.',
            );
          }
          final df = DateFormat('d MMM yyyy, HH:mm');
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final r = items[i];
              return Dismissible(
                key: ValueKey(r.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (_) => _confirmDelete(r),
                onDismissed: (_) => _reload(),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _levelColor(r.waterLevelCm),
                    child: Text('${r.waterLevelCm}',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12)),
                  ),
                  title: Text(r.title),
                  subtitle: Text(
                      '${r.category} · ${r.location}\n${df.format(r.createdAt)}'),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openForm(r),
                ),
              );
            },
          );
        },
      ),
    );
  }

  static Color _levelColor(int cm) {
    if (cm >= 70) return Colors.red;
    if (cm >= 30) return Colors.orange;
    if (cm > 0) return Colors.amber.shade700;
    return Colors.blueGrey;
  }
}

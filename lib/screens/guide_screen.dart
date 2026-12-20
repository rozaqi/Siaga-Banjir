import 'package:material_ui/material_ui.dart';

import '../data/static_content.dart';
import '../widgets/common.dart';

/// Panduan & kontak darurat — tertanam di aplikasi, berfungsi tanpa internet.
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Panduan & Darurat'),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.menu_book), text: 'Panduan'),
            Tab(icon: Icon(Icons.phone_in_talk), text: 'Kontak Darurat'),
          ]),
        ),
        body: TabBarView(children: [
          ListView(
            padding: const EdgeInsets.all(12),
            children: [
              const InfoBanner(
                icon: Icons.offline_pin,
                color: Colors.green,
                text: 'Panduan ini tersedia tanpa internet.',
              ),
              const SizedBox(height: 8),
              for (final s in guideSections)
                Card(
                  child: ExpansionTile(
                    leading: Text(s.icon, style: const TextStyle(fontSize: 24)),
                    title: Text(s.title,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    childrenPadding:
                        const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    children: [
                      for (var i = 0; i < s.steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${i + 1}. ',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                Expanded(child: Text(s.steps[i])),
                              ]),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              const Text('Sumber: panduan kesiapsiagaan BNPB & BMKG.',
                  style: TextStyle(fontSize: 12)),
            ],
          ),
          ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final c in emergencyContacts)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: c.number == '112'
                          ? Colors.red
                          : Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(Icons.phone,
                          color: c.number == '112' ? Colors.white : null),
                    ),
                    title: Text('${c.name} — ${c.number}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(c.note),
                    trailing: FilledButton(
                      onPressed: () => callNumber(context, c.number),
                      child: const Text('Panggil'),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              const Text(
                'Tombol "Panggil" membuka aplikasi telepon dengan nomor terisi; '
                'panggilan tidak dilakukan otomatis.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ]),
      ),
    );
  }
}

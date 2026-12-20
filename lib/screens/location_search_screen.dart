import 'package:material_ui/material_ui.dart';

import '../models/location.dart';
import '../services/network.dart';
import '../services/weather_service.dart';

/// Memilih wilayah pantauan lewat pencarian nama kota (tanpa GPS,
/// sehingga aplikasi tidak memerlukan izin lokasi).
class LocationSearchScreen extends StatefulWidget {
  const LocationSearchScreen({super.key});

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  final _ctrl = TextEditingController();
  final _service = WeatherService();
  List<SavedLocation> _results = [];
  bool _loading = false;
  String? _error;

  Future<void> _search() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await _service.searchLocations(_ctrl.text);
      setState(() {
        _results = r;
        if (r.isEmpty) _error = 'Lokasi "${_ctrl.text.trim()}" tidak ditemukan.';
      });
    } on NetworkException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pilih wilayah pantauan')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            textInputAction: TextInputAction.search,
            maxLength: 50,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              labelText: 'Nama kota / kecamatan',
              hintText: 'mis. Bekasi, Bandung, Ragunan',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                  icon: const Icon(Icons.search), onPressed: _search),
            ),
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: _results.length,
            itemBuilder: (_, i) {
              final l = _results[i];
              return ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(l.name),
                subtitle: Text(
                    '${l.region}\n${l.latitude.toStringAsFixed(3)}, ${l.longitude.toStringAsFixed(3)}'),
                isThreeLine: true,
                onTap: () => Navigator.pop(context, l),
              );
            },
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Pencarian: Open-Meteo Geocoding API',
              style: TextStyle(fontSize: 12)),
        ),
      ]),
    );
  }
}

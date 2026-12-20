/// Lokasi yang dipantau (kota/kecamatan), bukan lokasi GPS pengguna.
class SavedLocation {
  final String name;
  final String region;
  final double latitude;
  final double longitude;

  const SavedLocation({
    required this.name,
    required this.region,
    required this.latitude,
    required this.longitude,
  });

  static const defaultLocation = SavedLocation(
    name: 'Jakarta Selatan',
    region: 'DKI Jakarta',
    latitude: -6.2615,
    longitude: 106.8106,
  );

  String get label => region.isEmpty ? name : '$name, $region';

  Map<String, dynamic> toJson() => {
        'name': name,
        'region': region,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory SavedLocation.fromJson(Map<String, dynamic> j) => SavedLocation(
        name: j['name'] as String,
        region: (j['region'] ?? '') as String,
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
      );

  /// Parser hasil Open-Meteo Geocoding API.
  factory SavedLocation.fromGeocoding(Map<String, dynamic> j) {
    final parts = [j['admin2'], j['admin1'], j['country']]
        .whereType<String>()
        .where((s) => s.isNotEmpty && s != j['name'])
        .toList();
    return SavedLocation(
      name: j['name'] as String,
      region: parts.join(', '),
      latitude: (j['latitude'] as num).toDouble(),
      longitude: (j['longitude'] as num).toDouble(),
    );
  }
}

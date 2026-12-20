/// Laporan kejadian (banjir/genangan/cuaca ekstrem) yang dicatat pengguna.
/// Disimpan hanya di perangkat (SQLite).
class FloodReport {
  final int? id;
  final String title;
  final String category;
  final String location;
  final int waterLevelCm;
  final String description;
  final DateTime createdAt;

  const FloodReport({
    this.id,
    required this.title,
    required this.category,
    required this.location,
    required this.waterLevelCm,
    required this.description,
    required this.createdAt,
  });

  static const categories = [
    'Genangan',
    'Banjir',
    'Angin kencang',
    'Pohon tumbang',
    'Longsor',
    'Petir/Badai',
    'Lainnya',
  ];

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'category': category,
        'location': location,
        'water_level_cm': waterLevelCm,
        'description': description,
        'created_at': createdAt.toIso8601String(),
      };

  factory FloodReport.fromMap(Map<String, dynamic> m) => FloodReport(
        id: m['id'] as int?,
        title: m['title'] as String,
        category: m['category'] as String,
        location: m['location'] as String,
        waterLevelCm: m['water_level_cm'] as int,
        description: (m['description'] ?? '') as String,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}

class ChecklistItem {
  final int? id;
  final String name;
  final bool checked;

  const ChecklistItem({this.id, required this.name, this.checked = false});

  factory ChecklistItem.fromMap(Map<String, dynamic> m) => ChecklistItem(
        id: m['id'] as int?,
        name: m['name'] as String,
        checked: (m['checked'] as int) == 1,
      );
}

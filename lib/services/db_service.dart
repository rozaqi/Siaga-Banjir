import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/flood_report.dart';

/// Penyimpanan lokal SQLite untuk laporan kejadian & checklist tas siaga.
class DbService {
  DbService._();
  static final DbService instance = DbService._();
  Database? _db;

  static const defaultChecklist = [
    'Air minum (min. 3 liter/orang)',
    'Makanan siap saji untuk 3 hari',
    'Senter + baterai cadangan',
    'Power bank terisi penuh',
    'Fotokopi dokumen penting dalam plastik kedap air',
    'Kotak P3K & obat pribadi',
    'Pakaian ganti & jas hujan',
    'Peluit untuk meminta tolong',
    'Uang tunai secukupnya',
    'Masker & hand sanitizer',
    'Radio portabel',
    'Daftar nomor darurat tertulis',
  ];

  Future<Database> get db async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'siaga_banjir.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE reports(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            location TEXT NOT NULL,
            water_level_cm INTEGER NOT NULL,
            description TEXT,
            created_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE checklist(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            checked INTEGER NOT NULL DEFAULT 0
          )''');
        await _seedChecklist(db);
      },
    );
    return _db!;
  }

  static Future<void> _seedChecklist(DatabaseExecutor db) async {
    for (final name in defaultChecklist) {
      await db.insert('checklist', {'name': name, 'checked': 0});
    }
  }

  // ---------- Laporan ----------
  Future<List<FloodReport>> getReports() async {
    final rows = await (await db).query('reports', orderBy: 'created_at DESC');
    return rows.map(FloodReport.fromMap).toList();
  }

  Future<int> insertReport(FloodReport r) async =>
      (await db).insert('reports', r.toMap());

  Future<void> updateReport(FloodReport r) async => (await db)
      .update('reports', r.toMap(), where: 'id = ?', whereArgs: [r.id]);

  Future<void> deleteReport(int id) async =>
      (await db).delete('reports', where: 'id = ?', whereArgs: [id]);

  // ---------- Checklist ----------
  Future<List<ChecklistItem>> getChecklist() async {
    final rows = await (await db).query('checklist', orderBy: 'id ASC');
    return rows.map(ChecklistItem.fromMap).toList();
  }

  Future<void> addChecklistItem(String name) async =>
      (await db).insert('checklist', {'name': name, 'checked': 0});

  Future<void> setChecked(int id, bool checked) async => (await db).update(
      'checklist', {'checked': checked ? 1 : 0},
      where: 'id = ?', whereArgs: [id]);

  Future<void> deleteChecklistItem(int id) async =>
      (await db).delete('checklist', where: 'id = ?', whereArgs: [id]);

  Future<void> resetChecklist() async =>
      (await db).update('checklist', {'checked': 0});

  /// Hak penghapusan data (UU PDP Pasal 8): hapus seluruh data lokal.
  Future<void> wipeAll() async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.delete('reports');
      await txn.delete('checklist');
      await _seedChecklist(txn);
    });
  }
}

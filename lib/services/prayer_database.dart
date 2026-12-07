import 'package:sqflite/sqflite.dart';

class PrayerDatabase {
  PrayerDatabase._();
  static final PrayerDatabase instance = PrayerDatabase._();

  Database? _database;

  Future<void> initialize() async {
    if (_database != null) return;
    final path = await getDatabasesPath();
    _database = await openDatabase(
      '$path/lailatur_qadr.db',
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE prayer_logs (
            local_date TEXT NOT NULL,
            prayer_key TEXT NOT NULL,
            completed_at TEXT NOT NULL,
            PRIMARY KEY (local_date, prayer_key)
          )
        ''');
        await db.execute('''
          CREATE TABLE settings (
            setting_key TEXT PRIMARY KEY,
            setting_value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE prayer_times (
            prayer_key TEXT PRIMARY KEY,
            start_minutes INTEGER,
            jamaat_minutes INTEGER
          )
        ''');
      },
    );
  }

  Database get db {
    final value = _database;
    if (value == null) {
      throw StateError('PrayerDatabase.initialize() must be called first.');
    }
    return value;
  }
}

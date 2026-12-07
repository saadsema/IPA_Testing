import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database manager with schema migrations and constraints.
class AppDatabase {
  static const String dbName = 'namaz_reminder.db';
  static const int currentVersion = 3;

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await open();
    return _db!;
  }

  /// Opens the database. Pass [pathOverride] (e.g. `inMemoryDatabasePath`) for tests.
  Future<Database> open({String? pathOverride}) async {
    final dbPath = pathOverride ?? p.join(await getDatabasesPath(), dbName);
    _db = await openDatabase(
      dbPath,
      version: currentVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.transaction((txn) async {
      await txn.execute('''
        CREATE TABLE app_settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE user_profile (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          name TEXT NOT NULL,
          about_me TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE prayer_settings (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          location_mode TEXT NOT NULL,
          city_name TEXT NOT NULL,
          country_name TEXT NOT NULL,
          latitude REAL NOT NULL,
          longitude REAL NOT NULL,
          timezone_id TEXT NOT NULL,
          calculation_method TEXT NOT NULL,
          madhab TEXT NOT NULL,
          fajr_offset INTEGER NOT NULL DEFAULT 0,
          sunrise_offset INTEGER NOT NULL DEFAULT 0,
          dhuhr_offset INTEGER NOT NULL DEFAULT 0,
          asr_offset INTEGER NOT NULL DEFAULT 0,
          maghrib_offset INTEGER NOT NULL DEFAULT 0,
          isha_offset INTEGER NOT NULL DEFAULT 0
        )
      ''');

      await txn.execute('''
        CREATE TABLE prayer_timings (
          date TEXT PRIMARY KEY,
          fajr TEXT NOT NULL,
          sunrise TEXT NOT NULL,
          dhuhr TEXT NOT NULL,
          asr TEXT NOT NULL,
          maghrib TEXT NOT NULL,
          isha TEXT NOT NULL,
          calculated_at TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE alarm_settings (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          enabled INTEGER NOT NULL,
          offset_minutes INTEGER NOT NULL,
          alarm_mode TEXT NOT NULL DEFAULT 'exact_fajr_time',
          manual_hour INTEGER,
          manual_minute INTEGER,
          sound_key TEXT NOT NULL,
          vibrate INTEGER NOT NULL,
          snooze_minutes INTEGER NOT NULL,
          dismissal_method TEXT NOT NULL DEFAULT 'normal',
          long_press_seconds INTEGER NOT NULL DEFAULT 5,
          math_difficulty TEXT NOT NULL DEFAULT 'easy',
          shake_count INTEGER NOT NULL DEFAULT 3
        )
      ''');

      await txn.execute('''
        CREATE TABLE notification_settings (
          prayer_type TEXT PRIMARY KEY,
          enabled INTEGER NOT NULL,
          sound_enabled INTEGER NOT NULL,
          vibrate INTEGER NOT NULL,
          pre_reminder_minutes INTEGER NOT NULL,
          at_prayer_time INTEGER NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE daily_prayer_records (
          date TEXT PRIMARY KEY,
          fajr_completed INTEGER NOT NULL DEFAULT 0,
          fajr_completed_at TEXT,
          dhuhr_completed INTEGER NOT NULL DEFAULT 0,
          dhuhr_completed_at TEXT,
          asr_completed INTEGER NOT NULL DEFAULT 0,
          asr_completed_at TEXT,
          maghrib_completed INTEGER NOT NULL DEFAULT 0,
          maghrib_completed_at TEXT,
          isha_completed INTEGER NOT NULL DEFAULT 0,
          isha_completed_at TEXT
        )
      ''');

      await txn.execute('''
        CREATE TABLE fajr_records (
          date TEXT PRIMARY KEY,
          woke_up INTEGER NOT NULL DEFAULT 0,
          wudu_completed INTEGER NOT NULL DEFAULT 0,
          mosque_attended INTEGER NOT NULL DEFAULT 0,
          salah_completed INTEGER NOT NULL DEFAULT 0,
          updated_at TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE reminder_favourites (
          reminder_id TEXT PRIMARY KEY,
          created_at TEXT NOT NULL
        )
      ''');

      await txn.execute(
        'CREATE INDEX idx_daily_records_date ON daily_prayer_records(date)',
      );
      await txn.execute(
        'CREATE INDEX idx_fajr_records_date ON fajr_records(date)',
      );
      await txn.execute(
        'CREATE INDEX idx_prayer_timings_date ON prayer_timings(date)',
      );
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.transaction((txn) async {
        await txn.execute(
          'ALTER TABLE alarm_settings ADD COLUMN alarm_mode TEXT',
        );
        await txn.execute(
          'ALTER TABLE alarm_settings ADD COLUMN manual_hour INTEGER',
        );
        await txn.execute(
          'ALTER TABLE alarm_settings ADD COLUMN manual_minute INTEGER',
        );
        await txn.execute('''
          UPDATE alarm_settings
          SET alarm_mode = CASE offset_minutes
            WHEN 60 THEN 'preset_60_minutes'
            WHEN 45 THEN 'preset_45_minutes'
            WHEN 30 THEN 'preset_30_minutes'
            WHEN 15 THEN 'preset_15_minutes'
            ELSE 'exact_fajr_time'
          END
          WHERE alarm_mode IS NULL
        ''');
      });
    }
    if (oldVersion < 3) {
      await db.transaction((txn) async {
        await txn.execute(
          "ALTER TABLE alarm_settings ADD COLUMN dismissal_method TEXT NOT NULL DEFAULT 'normal'",
        );
        await txn.execute(
          'ALTER TABLE alarm_settings ADD COLUMN long_press_seconds INTEGER NOT NULL DEFAULT 5',
        );
        await txn.execute(
          "ALTER TABLE alarm_settings ADD COLUMN math_difficulty TEXT NOT NULL DEFAULT 'easy'",
        );
        await txn.execute(
          'ALTER TABLE alarm_settings ADD COLUMN shake_count INTEGER NOT NULL DEFAULT 3',
        );
      });
    }
  }
}

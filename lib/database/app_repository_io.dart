import 'package:sqflite/sqflite.dart';
import '../models/alarm_settings.dart';
import '../models/daily_prayer_record.dart';
import '../models/notification_settings.dart';
import '../models/prayer_settings.dart';
import '../models/prayer_type.dart';
import '../models/user_profile.dart';
import 'app_database.dart';

/// Repository encapsulating all local SQLite CRUD operations and transactions.
class AppRepository {
  final AppDatabase _dbProvider;

  AppRepository(this._dbProvider);

  Future<Database> get _db => _dbProvider.database;

  // ---------------------------------------------------------------------------
  // App Settings (key-value)
  // ---------------------------------------------------------------------------

  Future<String?> getAppSetting(String key) async {
    final db = await _db;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setAppSetting(String key, String value) async {
    final db = await _db;
    await db.insert('app_settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---------------------------------------------------------------------------
  // User Profile
  // ---------------------------------------------------------------------------

  Future<UserProfile> getProfile() async {
    final db = await _db;
    final rows = await db.query('user_profile', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      final empty = UserProfile.empty();
      await saveProfile(empty);
      return empty;
    }
    return UserProfile.fromMap(rows.first);
  }

  Future<void> saveProfile(UserProfile profile) async {
    final db = await _db;
    await db.insert(
      'user_profile',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearProfile() async {
    final now = DateTime.now();
    await saveProfile(
      UserProfile(
        id: 1,
        name: '',
        aboutMe: null,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Prayer Settings
  // ---------------------------------------------------------------------------

  Future<PrayerSettings> getPrayerSettings() async {
    final db = await _db;
    final rows = await db.query('prayer_settings', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      final def = PrayerSettings.defaults();
      await savePrayerSettings(def);
      return def;
    }
    return PrayerSettings.fromMap(rows.first);
  }

  Future<void> savePrayerSettings(PrayerSettings settings) async {
    final db = await _db;
    await db.insert(
      'prayer_settings',
      settings.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // Cached Prayer Timings
  // ---------------------------------------------------------------------------

  Future<void> cachePrayerTimings({
    required String date,
    required String fajr,
    required String sunrise,
    required String dhuhr,
    required String asr,
    required String maghrib,
    required String isha,
  }) async {
    final db = await _db;
    await db.insert('prayer_timings', {
      'date': date,
      'fajr': fajr,
      'sunrise': sunrise,
      'dhuhr': dhuhr,
      'asr': asr,
      'maghrib': maghrib,
      'isha': isha,
      'calculated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---------------------------------------------------------------------------
  // Alarm Settings
  // ---------------------------------------------------------------------------

  Future<AlarmSettings> getAlarmSettings() async {
    final db = await _db;
    final rows = await db.query('alarm_settings', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      final def = AlarmSettings.defaults();
      await saveAlarmSettings(def);
      return def;
    }
    return AlarmSettings.fromMap(rows.first);
  }

  Future<void> saveAlarmSettings(AlarmSettings settings) async {
    final db = await _db;
    await db.insert(
      'alarm_settings',
      settings.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // Notification Settings
  // ---------------------------------------------------------------------------

  Future<Map<PrayerType, PrayerNotificationConfig>>
  getAllNotificationSettings() async {
    final db = await _db;
    final rows = await db.query('notification_settings');
    final result = <PrayerType, PrayerNotificationConfig>{};
    for (final row in rows) {
      final cfg = PrayerNotificationConfig.fromMap(row);
      result[cfg.prayerType] = cfg;
    }
    for (final type in PrayerType.values) {
      if (!result.containsKey(type)) {
        final def = PrayerNotificationConfig.defaultFor(type);
        await saveNotificationSetting(def);
        result[type] = def;
      }
    }
    return result;
  }

  Future<void> saveNotificationSetting(PrayerNotificationConfig config) async {
    final db = await _db;
    await db.insert(
      'notification_settings',
      config.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // Daily Prayer Records & Fajr Records
  // ---------------------------------------------------------------------------

  Future<DailyPrayerRecord> getDailyRecord(String date) async {
    final db = await _db;
    final rows = await db.query(
      'daily_prayer_records',
      where: 'date = ?',
      whereArgs: [date],
      limit: 1,
    );
    if (rows.isEmpty) {
      return DailyPrayerRecord(date: date);
    }
    return DailyPrayerRecord.fromMap(rows.first);
  }

  Future<void> saveDailyRecord(DailyPrayerRecord record) async {
    final db = await _db;
    await db.insert(
      'daily_prayer_records',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DailyPrayerRecord>> getAllDailyRecords() async {
    final db = await _db;
    final rows = await db.query('daily_prayer_records', orderBy: 'date ASC');
    return rows.map(DailyPrayerRecord.fromMap).toList();
  }

  Future<List<DailyPrayerRecord>> getDailyRecordsInRange(
    String startDate,
    String endDate,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'daily_prayer_records',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC',
    );
    return rows.map(DailyPrayerRecord.fromMap).toList();
  }

  Future<FajrRecord> getFajrRecord(String date) async {
    final db = await _db;
    final rows = await db.query(
      'fajr_records',
      where: 'date = ?',
      whereArgs: [date],
      limit: 1,
    );
    if (rows.isEmpty) {
      return FajrRecord.empty(date);
    }
    return FajrRecord.fromMap(rows.first);
  }

  Future<void> saveFajrRecord(FajrRecord record) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        'fajr_records',
        record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      // Keep daily_prayer_records.fajr_completed synchronized when user explicitly marks salahCompleted.
      final existingDaily = await txn.query(
        'daily_prayer_records',
        where: 'date = ?',
        whereArgs: [record.date],
        limit: 1,
      );
      final current = existingDaily.isEmpty
          ? DailyPrayerRecord(date: record.date)
          : DailyPrayerRecord.fromMap(existingDaily.first);
      if (current.fajrCompleted != record.salahCompleted) {
        final updated = current.withPrayerStatus(
          PrayerType.fajr,
          record.salahCompleted,
        );
        await txn.insert(
          'daily_prayer_records',
          updated.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<FajrRecord>> getAllFajrRecords() async {
    final db = await _db;
    final rows = await db.query('fajr_records', orderBy: 'date ASC');
    return rows.map(FajrRecord.fromMap).toList();
  }

  // ---------------------------------------------------------------------------
  // Reminder Favourites
  // ---------------------------------------------------------------------------

  Future<Set<String>> getFavouriteReminderIds() async {
    final db = await _db;
    final rows = await db.query('reminder_favourites');
    return rows.map((r) => r['reminder_id'] as String).toSet();
  }

  Future<void> toggleFavouriteReminder(String reminderId, bool isFav) async {
    final db = await _db;
    if (isFav) {
      await db.insert('reminder_favourites', {
        'reminder_id': reminderId,
        'created_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await db.delete(
        'reminder_favourites',
        where: 'reminder_id = ?',
        whereArgs: [reminderId],
      );
    }
  }

  // ---------------------------------------------------------------------------
  // History / Reset / Backup Transactions
  // ---------------------------------------------------------------------------

  Future<void> clearPrayerHistory() async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('daily_prayer_records');
      await txn.delete('fajr_records');
    });
  }

  Future<void> resetAllData() async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('user_profile');
      await txn.delete('prayer_settings');
      await txn.delete('prayer_timings');
      await txn.delete('alarm_settings');
      await txn.delete('notification_settings');
      await txn.delete('daily_prayer_records');
      await txn.delete('fajr_records');
      await txn.delete('reminder_favourites');
      await txn.delete('app_settings');
    });
  }

  Future<void> restoreBackupTransaction({
    required UserProfile profile,
    required PrayerSettings prayerSettings,
    required AlarmSettings alarmSettings,
    required List<PrayerNotificationConfig> notificationConfigs,
    required List<DailyPrayerRecord> dailyRecords,
    required List<FajrRecord> fajrRecords,
    required List<String> favouriteReminderIds,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        'user_profile',
        profile.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'prayer_settings',
        prayerSettings.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'alarm_settings',
        alarmSettings.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      for (final cfg in notificationConfigs) {
        await txn.insert(
          'notification_settings',
          cfg.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.delete('daily_prayer_records');
      for (final rec in dailyRecords) {
        await txn.insert(
          'daily_prayer_records',
          rec.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.delete('fajr_records');
      for (final fRec in fajrRecords) {
        await txn.insert(
          'fajr_records',
          fRec.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.delete('reminder_favourites');
      final now = DateTime.now().toIso8601String();
      for (final favId in favouriteReminderIds) {
        await txn.insert('reminder_favourites', {
          'reminder_id': favId,
          'created_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}

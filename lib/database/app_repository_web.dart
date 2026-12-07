import 'dart:convert';
import 'dart:js_interop';
import '../models/alarm_settings.dart';
import '../models/daily_prayer_record.dart';
import '../models/notification_settings.dart';
import '../models/prayer_settings.dart';
import '../models/prayer_type.dart';
import '../models/user_profile.dart';
import 'app_database.dart';

@JS('namazIdb.get')
external JSPromise<JSString?> _idbGet(JSString store, JSString key);

@JS('namazIdb.put')
external JSPromise<JSAny?> _idbPut(JSString store, JSString key, JSString val);

@JS('namazIdb.del')
external JSPromise<JSAny?> _idbDel(JSString store, JSString key);

@JS('namazIdb.getAll')
external JSPromise<JSString> _idbGetAll(JSString store);

@JS('namazIdb.clear')
external JSPromise<JSAny?> _idbClear(JSString store);

/// IndexedDB-backed repository for Flutter Web & PWA offline persistence.
class AppRepository {
  // ignore: unused_field
  final AppDatabase _dbProvider;

  AppRepository(this._dbProvider);

  Future<String?> _getRaw(String store, String key) async {
    final res = await _idbGet(store.toJS, key.toJS).toDart;
    return res?.toDart;
  }

  Future<void> _putRaw(String store, String key, String jsonVal) async {
    await _idbPut(store.toJS, key.toJS, jsonVal.toJS).toDart;
  }

  Future<void> _delRaw(String store, String key) async {
    await _idbDel(store.toJS, key.toJS).toDart;
  }

  Future<List<Map<String, dynamic>>> _getAllMaps(String store) async {
    final raw = (await _idbGetAll(store.toJS).toDart).toDart;
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => jsonDecode(e as String) as Map<String, dynamic>)
        .toList();
  }

  // ---------------------------------------------------------------------------
  // App Settings (key-value)
  // ---------------------------------------------------------------------------

  Future<String?> getAppSetting(String key) async {
    return _getRaw('kv', 'setting:$key');
  }

  Future<void> setAppSetting(String key, String value) async {
    await _putRaw('kv', 'setting:$key', value);
  }

  // ---------------------------------------------------------------------------
  // User Profile
  // ---------------------------------------------------------------------------

  Future<UserProfile> getProfile() async {
    final raw = await _getRaw('kv', 'user_profile');
    if (raw == null) {
      final empty = UserProfile.empty();
      await saveProfile(empty);
      return empty;
    }
    return UserProfile.fromMap(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _putRaw('kv', 'user_profile', jsonEncode(profile.toMap()));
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
    final raw = await _getRaw('kv', 'prayer_settings');
    if (raw == null) {
      final def = PrayerSettings.defaults();
      await savePrayerSettings(def);
      return def;
    }
    return PrayerSettings.fromMap(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> savePrayerSettings(PrayerSettings settings) async {
    await _putRaw('kv', 'prayer_settings', jsonEncode(settings.toMap()));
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
    await _putRaw(
      'kv',
      'timings:$date',
      jsonEncode({
        'date': date,
        'fajr': fajr,
        'sunrise': sunrise,
        'dhuhr': dhuhr,
        'asr': asr,
        'maghrib': maghrib,
        'isha': isha,
        'calculated_at': DateTime.now().toIso8601String(),
      }),
    );
  }

  // ---------------------------------------------------------------------------
  // Alarm Settings
  // ---------------------------------------------------------------------------

  Future<AlarmSettings> getAlarmSettings() async {
    final raw = await _getRaw('kv', 'alarm_settings');
    if (raw == null) {
      final def = AlarmSettings.defaults();
      await saveAlarmSettings(def);
      return def;
    }
    return AlarmSettings.fromMap(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveAlarmSettings(AlarmSettings settings) async {
    await _putRaw('kv', 'alarm_settings', jsonEncode(settings.toMap()));
  }

  // ---------------------------------------------------------------------------
  // Notification Settings
  // ---------------------------------------------------------------------------

  Future<Map<PrayerType, PrayerNotificationConfig>>
      getAllNotificationSettings() async {
    final result = <PrayerType, PrayerNotificationConfig>{};
    for (final type in PrayerType.values) {
      final raw = await _getRaw('kv', 'notif:${type.key}');
      if (raw != null) {
        result[type] = PrayerNotificationConfig.fromMap(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } else {
        final def = PrayerNotificationConfig.defaultFor(type);
        await saveNotificationSetting(def);
        result[type] = def;
      }
    }
    return result;
  }

  Future<void> saveNotificationSetting(PrayerNotificationConfig config) async {
    await _putRaw(
      'kv',
      'notif:${config.prayerType.key}',
      jsonEncode(config.toMap()),
    );
  }

  // ---------------------------------------------------------------------------
  // Daily Prayer Records & Fajr Records
  // ---------------------------------------------------------------------------

  Future<DailyPrayerRecord> getDailyRecord(String date) async {
    final raw = await _getRaw('daily_prayer_records', date);
    if (raw == null) return DailyPrayerRecord(date: date);
    return DailyPrayerRecord.fromMap(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveDailyRecord(DailyPrayerRecord record) async {
    await _putRaw('daily_prayer_records', record.date, jsonEncode(record.toMap()));
  }

  Future<List<DailyPrayerRecord>> getAllDailyRecords() async {
    final maps = await _getAllMaps('daily_prayer_records');
    final list = maps.map(DailyPrayerRecord.fromMap).toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  Future<List<DailyPrayerRecord>> getDailyRecordsInRange(
    String startDate,
    String endDate,
  ) async {
    final all = await getAllDailyRecords();
    return all
        .where(
          (r) => r.date.compareTo(startDate) >= 0 && r.date.compareTo(endDate) <= 0,
        )
        .toList();
  }

  Future<FajrRecord> getFajrRecord(String date) async {
    final raw = await _getRaw('fajr_records', date);
    if (raw == null) return FajrRecord.empty(date);
    return FajrRecord.fromMap(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveFajrRecord(FajrRecord record) async {
    await _putRaw('fajr_records', record.date, jsonEncode(record.toMap()));
    final current = await getDailyRecord(record.date);
    if (current.fajrCompleted != record.salahCompleted) {
      await saveDailyRecord(
        current.withPrayerStatus(PrayerType.fajr, record.salahCompleted),
      );
    }
  }

  Future<List<FajrRecord>> getAllFajrRecords() async {
    final maps = await _getAllMaps('fajr_records');
    final list = maps.map(FajrRecord.fromMap).toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  // ---------------------------------------------------------------------------
  // Reminder Favourites
  // ---------------------------------------------------------------------------

  Future<Set<String>> getFavouriteReminderIds() async {
    final maps = await _getAllMaps('reminder_favourites');
    return maps.map((m) => m['reminder_id'] as String).toSet();
  }

  Future<void> toggleFavouriteReminder(String reminderId, bool isFav) async {
    if (isFav) {
      await _putRaw(
        'reminder_favourites',
        reminderId,
        jsonEncode({
          'reminder_id': reminderId,
          'created_at': DateTime.now().toIso8601String(),
        }),
      );
    } else {
      await _delRaw('reminder_favourites', reminderId);
    }
  }

  // ---------------------------------------------------------------------------
  // History / Reset / Backup Transactions
  // ---------------------------------------------------------------------------

  Future<void> clearPrayerHistory() async {
    await _idbClear('daily_prayer_records'.toJS).toDart;
    await _idbClear('fajr_records'.toJS).toDart;
  }

  Future<void> resetAllData() async {
    await _idbClear('kv'.toJS).toDart;
    await _idbClear('daily_prayer_records'.toJS).toDart;
    await _idbClear('fajr_records'.toJS).toDart;
    await _idbClear('reminder_favourites'.toJS).toDart;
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
    await saveProfile(profile);
    await savePrayerSettings(prayerSettings);
    await saveAlarmSettings(alarmSettings);
    for (final cfg in notificationConfigs) {
      await saveNotificationSetting(cfg);
    }
    await _idbClear('daily_prayer_records'.toJS).toDart;
    for (final rec in dailyRecords) {
      await saveDailyRecord(rec);
    }
    await _idbClear('fajr_records'.toJS).toDart;
    for (final fRec in fajrRecords) {
      await _putRaw('fajr_records', fRec.date, jsonEncode(fRec.toMap()));
    }
    await _idbClear('reminder_favourites'.toJS).toDart;
    for (final favId in favouriteReminderIds) {
      await toggleFavouriteReminder(favId, true);
    }
  }
}

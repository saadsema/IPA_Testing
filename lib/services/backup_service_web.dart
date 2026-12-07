import 'dart:convert';
import 'dart:js_interop';
import 'package:intl/intl.dart';
import '../app/app_config.dart';
import '../database/app_repository.dart';
import '../models/alarm_settings.dart';
import '../models/daily_prayer_record.dart';
import '../models/notification_settings.dart';
import '../models/prayer_settings.dart';
import '../models/user_profile.dart';

@JS('namazWebDownload')
external void _webDownload(JSString filename, JSString content);

@JS('namazWebPickJson')
external JSPromise<JSString?> _webPickJson();

class BackupPreview {
  final int schemaVersion;
  final DateTime exportedAt;
  final UserProfile profile;
  final PrayerSettings prayerSettings;
  final AlarmSettings alarmSettings;
  final List<PrayerNotificationConfig> notificationConfigs;
  final List<DailyPrayerRecord> dailyRecords;
  final List<FajrRecord> fajrRecords;
  final List<String> favouriteReminderIds;

  const BackupPreview({
    required this.schemaVersion,
    required this.exportedAt,
    required this.profile,
    required this.prayerSettings,
    required this.alarmSettings,
    required this.notificationConfigs,
    required this.dailyRecords,
    required this.fajrRecords,
    required this.favouriteReminderIds,
  });
}

class BackupException implements Exception {
  final String message;
  const BackupException(this.message);
  @override
  String toString() => message;
}

/// Web-compatible JSON backup export (browser download) and validated import.
class BackupService {
  final AppRepository _repo;

  BackupService(this._repo);

  Future<String> buildBackupJson() async {
    final profile = await _repo.getProfile();
    final prayerSettings = await _repo.getPrayerSettings();
    final alarmSettings = await _repo.getAlarmSettings();
    final notifications = await _repo.getAllNotificationSettings();
    final dailyRecords = await _repo.getAllDailyRecords();
    final fajrRecords = await _repo.getAllFajrRecords();
    final favs = await _repo.getFavouriteReminderIds();

    final payload = {
      'app': AppConfig.appName,
      'schemaVersion': AppConfig.backupSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': profile.toMap(),
      'prayerSettings': prayerSettings.toMap(),
      'alarmSettings': alarmSettings.toMap(),
      'notificationSettings': notifications.values.map((e) => e.toMap()).toList(),
      'dailyPrayerRecords': dailyRecords.map((e) => e.toMap()).toList(),
      'fajrRecords': fajrRecords.map((e) => e.toMap()).toList(),
      'favouriteReminderIds': favs.toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<String> exportAndShareBackup() async {
    final jsonStr = await buildBackupJson();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final filename = 'namaz_reminder_backup_$stamp.json';
    _webDownload(filename.toJS, jsonStr.toJS);
    return filename;
  }

  Future<BackupPreview?> pickAndValidateBackup() async {
    final res = await _webPickJson().toDart;
    final content = res?.toDart;
    if (content == null || content.isEmpty) return null;
    return parseAndValidateJson(content);
  }

  BackupPreview parseAndValidateJson(String rawJson) {
    dynamic decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      throw const BackupException('Selected file is not valid JSON.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupException('Invalid backup file structure.');
    }

    final schemaVersion = decoded['schemaVersion'];
    if (schemaVersion is! int ||
        schemaVersion < 1 ||
        schemaVersion > AppConfig.backupSchemaVersion) {
      throw const BackupException(
        'Unsupported or missing backup version. Please select a valid Namaz Reminder backup.',
      );
    }

    final exportedAt = DateTime.tryParse(decoded['exportedAt'] as String? ?? '');
    if (exportedAt == null) {
      throw const BackupException('Backup timestamp is missing or invalid.');
    }

    final profileMap = decoded['profile'];
    final prayerMap = decoded['prayerSettings'];
    final alarmMap = decoded['alarmSettings'];
    final notifList = decoded['notificationSettings'];
    final dailyList = decoded['dailyPrayerRecords'];
    final fajrList = decoded['fajrRecords'];
    final favList = decoded['favouriteReminderIds'];

    if (profileMap is! Map<String, dynamic> ||
        prayerMap is! Map<String, dynamic> ||
        alarmMap is! Map<String, dynamic> ||
        notifList is! List ||
        dailyList is! List ||
        fajrList is! List ||
        favList is! List) {
      throw const BackupException('Backup file is missing required sections.');
    }

    try {
      return BackupPreview(
        schemaVersion: schemaVersion,
        exportedAt: exportedAt,
        profile: UserProfile.fromMap(profileMap),
        prayerSettings: PrayerSettings.fromMap(prayerMap),
        alarmSettings: AlarmSettings.fromMap(alarmMap),
        notificationConfigs: notifList
            .map((e) => PrayerNotificationConfig.fromMap(e as Map<String, dynamic>))
            .toList(),
        dailyRecords: dailyList
            .map((e) => DailyPrayerRecord.fromMap(e as Map<String, dynamic>))
            .toList(),
        fajrRecords: fajrList
            .map((e) => FajrRecord.fromMap(e as Map<String, dynamic>))
            .toList(),
        favouriteReminderIds: favList.map((e) => e.toString()).toList(),
      );
    } catch (_) {
      throw const BackupException(
        'Backup data could not be parsed. The file may be corrupted.',
      );
    }
  }

  Future<void> applyRestore(BackupPreview preview) async {
    await _repo.restoreBackupTransaction(
      profile: preview.profile,
      prayerSettings: preview.prayerSettings,
      alarmSettings: preview.alarmSettings,
      notificationConfigs: preview.notificationConfigs,
      dailyRecords: preview.dailyRecords,
      fajrRecords: preview.fajrRecords,
      favouriteReminderIds: preview.favouriteReminderIds,
    );
  }
}

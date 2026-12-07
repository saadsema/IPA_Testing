import '../models/alarm_settings.dart';
import '../models/prayer_settings.dart';
import 'notification_service.dart';
import 'prayer_time_service.dart';

class AlarmPermissionStatus {
  final bool exactAlarms;
  final bool fullScreenIntent;
  final bool ignoringBatteryOptimizations;

  const AlarmPermissionStatus({
    required this.exactAlarms,
    required this.fullScreenIntent,
    required this.ignoringBatteryOptimizations,
  });
}

/// Web-compatible AlarmService.
/// Web browsers cannot invoke Android AlarmManager or ring reliably when closed;
/// preserves all Fajr alarm settings, in-app countdowns, and challenge previews.
class AlarmService {
  // ignore: unused_field
  final PrayerTimeService _prayerTimeService;
  final NotificationService _notificationService;

  AlarmService(this._prayerTimeService, this._notificationService);

  void setOnAlarmRinging(void Function(Map<String, dynamic> payload) cb) {}

  Future<AlarmPermissionStatus> checkPermissions() async {
    final enabled = await _notificationService.areNotificationsEnabled();
    return AlarmPermissionStatus(
      exactAlarms: enabled,
      fullScreenIntent: false,
      ignoringBatteryOptimizations: false,
    );
  }

  Future<void> openExactAlarmSettings() async {}
  Future<void> openFullScreenIntentSettings() async {}
  Future<void> openBatteryOptimizationSettings() async {}

  Future<Map<String, dynamic>?> getActiveAlarmPayload() async => null;
  Future<void> dismissActiveAlarm() async {}
  Future<void> snoozeActiveAlarm(int snoozeMinutes) async {}

  Future<String> syncFajrAlarm({
    required AlarmSettings alarmSettings,
    required PrayerSettings prayerSettings,
  }) async {
    if (!alarmSettings.enabled) return 'disabled';
    return 'web_browser_reminder';
  }

  Future<void> cancelFajrAlarm() async {}

  Future<String> triggerTestAlarm(AlarmSettings alarmSettings) async {
    await _notificationService.scheduleDelayedTestNotification(delaySeconds: 5);
    return 'Browser test reminder scheduled for 5 seconds (keep app open).';
  }
}

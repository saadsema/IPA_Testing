import 'dart:io';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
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

/// Bridges Flutter with the native Android AlarmManager & AlarmActivity engine,
/// and provides a time-sensitive local notification fallback on iOS.
class AlarmService {
  static const _channel = MethodChannel(
    'com.motataiwadyouth.namaz_reminder/alarm',
  );
  static const _iosChannel = MethodChannel(
    'com.motataiwadyouth.namaz_reminder/ios_alarm',
  );

  final PrayerTimeService _prayerTimeService;
  final NotificationService _notificationService;

  AlarmService(this._prayerTimeService, this._notificationService);

  Future<AlarmPermissionStatus> checkPermissions() async {
    if (!Platform.isAndroid) {
      return const AlarmPermissionStatus(
        exactAlarms: false,
        fullScreenIntent: false,
        ignoringBatteryOptimizations: true,
      );
    }
    try {
      final exact =
          await _channel.invokeMethod<bool>('canScheduleExactAlarms') ?? false;
      final fullScreen =
          await _channel.invokeMethod<bool>('canUseFullScreenIntent') ?? false;
      final battery =
          await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations') ??
          false;
      return AlarmPermissionStatus(
        exactAlarms: exact,
        fullScreenIntent: fullScreen,
        ignoringBatteryOptimizations: battery,
      );
    } catch (_) {
      return const AlarmPermissionStatus(
        exactAlarms: false,
        fullScreenIntent: false,
        ignoringBatteryOptimizations: false,
      );
    }
  }

  Future<void> openExactAlarmSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openExactAlarmSettings');
    } catch (_) {}
  }

  Future<void> openFullScreenIntentSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openFullScreenIntentSettings');
    } catch (_) {}
  }

  Future<void> openBatteryOptimizationSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openBatteryOptimizationSettings');
    } catch (_) {}
  }

  void setOnAlarmRinging(void Function(Map<String, dynamic> payload) callback) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAlarmRinging' && call.arguments is Map) {
        callback(Map<String, dynamic>.from(call.arguments as Map));
      }
    });
  }

  Future<Map<String, dynamic>?> getActiveAlarmPayload() async {
    if (!Platform.isAndroid) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getActiveAlarmPayload',
      );
      return raw;
    } catch (_) {
      return null;
    }
  }

  Future<void> dismissActiveAlarm() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('dismissActiveAlarm');
    } catch (_) {}
  }

  Future<void> snoozeActiveAlarm(int snoozeMinutes) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('snoozeActiveAlarm', {
        'snoozeMinutes': snoozeMinutes,
      });
    } catch (_) {}
  }

  /// Schedules the next upcoming Fajr alarm on Android, or time-sensitive notification on iOS.
  /// Returns `'exact'`, `'inexact'`, `'ios_notification'`, or `'disabled'`.
  Future<String> syncFajrAlarm({
    required AlarmSettings alarmSettings,
    required PrayerSettings prayerSettings,
  }) async {
    if (!alarmSettings.enabled) {
      await cancelFajrAlarm();
      return 'disabled';
    }

    if (Platform.isIOS) {
      final now = DateTime.now();
      final todaySchedule = _prayerTimeService.calculateForDate(
        now,
        prayerSettings,
      );
      final tomorrowSchedule = _prayerTimeService.calculateForDate(
        now.add(const Duration(days: 1)),
        prayerSettings,
      );
      final todayAlarm = alarmSettings.resolveTriggerForSchedule(todaySchedule);
      final tomorrowAlarm = alarmSettings.resolveTriggerForSchedule(
        tomorrowSchedule,
      );
      final primaryTrigger =
          (todayAlarm != null && todayAlarm.isAfter(now))
          ? todayAlarm
          : tomorrowAlarm;

      if (primaryTrigger != null) {
        try {
          await _iosChannel.invokeMethod('scheduleFajrAlarm', {
            'triggerAtMillis': primaryTrigger.millisecondsSinceEpoch,
            'title': 'Fajr Wake-Up Alarm',
            'body': 'It is time to wake up for Fajr Salah.',
            'snoozeMinutes': alarmSettings.snoozeMinutes,
          });
        } catch (_) {}
      }
      await _notificationService.syncIosFajrFallback(
        alarmSettings: alarmSettings,
        prayerSettings: prayerSettings,
      );
      return 'ios_notification';
    }

    if (!Platform.isAndroid) return 'disabled';

    final now = DateTime.now();
    final todaySchedule = _prayerTimeService.calculateForDate(
      now,
      prayerSettings,
    );
    final tomorrow = now.add(const Duration(days: 1));
    final tomorrowSchedule = _prayerTimeService.calculateForDate(
      tomorrow,
      prayerSettings,
    );
    final dayAfter = now.add(const Duration(days: 2));
    final dayAfterSchedule = _prayerTimeService.calculateForDate(
      dayAfter,
      prayerSettings,
    );

    final todayAlarm = alarmSettings.resolveTriggerForSchedule(todaySchedule);
    final tomorrowAlarm = alarmSettings.resolveTriggerForSchedule(
      tomorrowSchedule,
    );
    final dayAfterAlarm = alarmSettings.resolveTriggerForSchedule(
      dayAfterSchedule,
    );

    final useToday = todayAlarm != null && todayAlarm.isAfter(now);
    final primaryTrigger = useToday ? todayAlarm : tomorrowAlarm;
    final nextTrigger = useToday ? tomorrowAlarm : dayAfterAlarm;

    if (primaryTrigger == null) {
      await cancelFajrAlarm();
      return 'invalid_manual_window';
    }

    final primaryFajrTime = useToday
        ? todaySchedule.fajr
        : tomorrowSchedule.fajr;
    final nextFajrTime = useToday
        ? tomorrowSchedule.fajr
        : dayAfterSchedule.fajr;

    final fmt = DateFormat.jm();

    try {
      final result = await _channel.invokeMethod<String>('scheduleFajrAlarm', {
        'triggerAtMillis': primaryTrigger.millisecondsSinceEpoch,
        'nextTriggerAtMillis':
            (nextTrigger ?? primaryTrigger.add(const Duration(days: 1)))
                .millisecondsSinceEpoch,
        'fajrTimeText': fmt.format(primaryFajrTime.toLocal()),
        'nextFajrTimeText': fmt.format(nextFajrTime.toLocal()),
        'soundKey': alarmSettings.soundKey,
        'vibrate': alarmSettings.vibrate,
        'snoozeMinutes': alarmSettings.snoozeMinutes,
        'dismissalMethod': alarmSettings.dismissalMethod.key,
        'longPressSeconds': alarmSettings.longPressSeconds,
        'mathDifficulty': alarmSettings.mathDifficulty.key,
        'shakeCount': alarmSettings.shakeCount,
      });
      return result ?? 'inexact';
    } catch (_) {
      return 'error';
    }
  }

  Future<void> cancelFajrAlarm() async {
    if (Platform.isIOS) {
      try {
        await _iosChannel.invokeMethod('cancelFajrAlarm');
      } catch (_) {}
      await _notificationService.syncIosFajrFallback(
        alarmSettings: AlarmSettings.defaults().copyWith(enabled: false),
        prayerSettings: PrayerSettings.defaults(),
      );
      return;
    }
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('cancelFajrAlarm');
    } catch (_) {}
  }

  Future<String> triggerTestAlarm(AlarmSettings alarmSettings) async {
    if (Platform.isIOS) {
      try {
        final res = await _iosChannel.invokeMethod<String>('triggerTestAlarm');
        return res ?? 'ios_notification';
      } catch (_) {
        return 'ios_notification';
      }
    }
    if (!Platform.isAndroid) return 'ios_notification';
    try {
      final result = await _channel.invokeMethod<String>('triggerTestAlarm', {
        'fajrTimeText': 'Test Fajr (05:30 AM)',
        'soundKey': alarmSettings.soundKey,
        'vibrate': alarmSettings.vibrate,
        'snoozeMinutes': alarmSettings.snoozeMinutes,
        'dismissalMethod': alarmSettings.dismissalMethod.key,
        'longPressSeconds': alarmSettings.longPressSeconds,
        'mathDifficulty': alarmSettings.mathDifficulty.key,
        'shakeCount': alarmSettings.shakeCount,
      });
      return result ?? 'exact';
    } catch (_) {
      return 'error';
    }
  }
}

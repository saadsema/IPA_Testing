import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;
import '../models/alarm_settings.dart';
import '../models/notification_settings.dart';
import '../models/prayer_settings.dart';
import '../models/prayer_type.dart';
import 'hadith_service.dart';
import 'prayer_time_service.dart';
import 'timezone_service.dart';

enum NotificationReadiness {
  enabled,
  permissionRequired,
  exactAlarmRequired,
  disabled,
  error,
}

class ScheduledPrayerEntry {
  final int id;
  final PrayerType prayerType;
  final String title;
  final String body;
  final String expandedText;
  final String reference;
  final String hadithId;
  final DateTime scheduledAt;
  final bool soundEnabled;
  final bool vibrate;
  final bool isPreReminder;

  const ScheduledPrayerEntry({
    required this.id,
    required this.prayerType,
    required this.title,
    required this.body,
    required this.expandedText,
    required this.reference,
    required this.hadithId,
    required this.scheduledAt,
    required this.soundEnabled,
    required this.vibrate,
    required this.isPreReminder,
  });

  Map<String, dynamic> toNativeMap() => {
    'id': id,
    'prayerKey': prayerType.key,
    'title': title,
    'body': body,
    'expandedText': expandedText,
    'reference': reference,
    'hadithId': hadithId,
    'triggerAtMillis': scheduledAt.millisecondsSinceEpoch,
    'sound': soundEnabled,
    'vibrate': vibrate,
  };
}

class NotificationSyncResult {
  final NotificationReadiness readiness;
  final int scheduledCount;
  final bool notificationsEnabled;
  final bool exactAlarms;
  final String? errorMessage;

  const NotificationSyncResult({
    required this.readiness,
    required this.scheduledCount,
    required this.notificationsEnabled,
    required this.exactAlarms,
    this.errorMessage,
  });
}

class NotificationDiagnostics {
  final bool notificationsEnabled;
  final bool exactAlarms;
  final String timezoneId;
  final String locationLabel;
  final int upcomingCount;
  final List<String> upcomingSummaries;

  const NotificationDiagnostics({
    required this.notificationsEnabled,
    required this.exactAlarms,
    required this.timezoneId,
    required this.locationLabel,
    required this.upcomingCount,
    required this.upcomingSummaries,
  });
}

/// Centralized coordinator for daily 5-prayer notifications with authentic Hadith rotation.
class NotificationService {
  static const _channel = MethodChannel(
    'com.motataiwadyouth.namaz_reminder/notifications',
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final PrayerTimeService _prayerTimeService;
  final HadithService _hadithService;
  bool _initialized = false;
  final List<String> _diagnosticLogs = [];
  void Function(String hadithId, String prayerKey)? _onTap;

  NotificationService(this._prayerTimeService, this._hadithService);

  List<String> get diagnosticLogs => List.unmodifiable(_diagnosticLogs);

  void _log(String line) {
    if (kDebugMode) {
      debugPrint('[NamazNotif] $line');
    }
    _diagnosticLogs.add(line);
    if (_diagnosticLogs.length > 60) {
      _diagnosticLogs.removeAt(0);
    }
  }

  void setOnNotificationTap(
    void Function(String hadithId, String prayerKey) callback,
  ) {
    _onTap = callback;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings('ic_stat_namaz');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );
    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (resp) {
        final payload = resp.payload;
        if (payload != null && payload.isNotEmpty) {
          final parts = payload.split('|');
          _onTap?.call(parts.first, parts.length > 1 ? parts[1] : '');
        }
      },
    );

    if (Platform.isAndroid) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onNotificationTap') {
          final map = Map<String, dynamic>.from(call.arguments as Map);
          final hadithId = (map['hadithId'] as String?) ?? '';
          final prayerKey = (map['prayerKey'] as String?) ?? '';
          if (hadithId.isNotEmpty) {
            _onTap?.call(hadithId, prayerKey);
          }
        }
      });
    }
    _initialized = true;
  }

  Future<void> checkInitialNotificationTap() async {
    await initialize();
    if (Platform.isAndroid) {
      try {
        final map = await _channel.invokeMapMethod<String, dynamic>(
          'getInitialNotificationPayload',
        );
        final hadithId = map?['hadithId'] as String?;
        final prayerKey = (map?['prayerKey'] as String?) ?? '';
        if (hadithId != null && hadithId.isNotEmpty) {
          _onTap?.call(hadithId, prayerKey);
        }
      } catch (_) {}
      return;
    }

    final details = await _plugin.getNotificationAppLaunchDetails();
    final payload = details?.notificationResponse?.payload;
    if (details?.didNotificationLaunchApp == true &&
        payload != null &&
        payload.isNotEmpty) {
      final parts = payload.split('|');
      _onTap?.call(parts.first, parts.length > 1 ? parts[1] : '');
    }
  }

  Future<bool> requestPermission() async {
    await initialize();
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return false;
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }
    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios == null) return false;
      final granted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    return false;
  }

  Future<bool> areNotificationsEnabled() async {
    await initialize();
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return false;
      return (await android.areNotificationsEnabled()) ?? false;
    }
    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios == null) return false;
      final perms = await ios.checkPermissions();
      return perms?.isEnabled ?? false;
    }
    return false;
  }

  Future<void> openNotificationSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openNotificationSettings');
    } catch (_) {}
  }

  /// Pure builder for upcoming prayer & pre-prayer notifications with rotated Hadiths.
  Future<List<ScheduledPrayerEntry>> buildScheduleEntries({
    required PrayerSettings prayerSettings,
    required Map<PrayerType, PrayerNotificationConfig> configs,
    DateTime? nowOverride,
    int days = 5,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final fmt = DateFormat.jm();
    final entries = <ScheduledPrayerEntry>[];

    for (int dayOffset = 0; dayOffset < days; dayOffset++) {
      final date = now.add(Duration(days: dayOffset));
      final schedule = _prayerTimeService.calculateForDate(
        date,
        prayerSettings,
      );

      for (final type in PrayerType.values) {
        final cfg = configs[type];
        if (cfg == null || !cfg.enabled) continue;

        final prayerTime = schedule.timeFor(type);
        final timeStr = fmt.format(prayerTime.toLocal());
        final hadith = await _hadithService.selectForPrayerAndDate(type, date);

        if (cfg.preReminderMinutes > 0) {
          final preTime = prayerTime.subtract(
            Duration(minutes: cfg.preReminderMinutes),
          );
          if (preTime.isAfter(now)) {
            final preBody =
                '${type.displayName} begins at $timeStr. Prepare with Wudu.';
            entries.add(
              ScheduledPrayerEntry(
                id: 4000 + (dayOffset * 10) + type.index,
                prayerType: type,
                title:
                    '${type.displayName} in ${cfg.preReminderMinutes} minutes',
                body: preBody,
                expandedText: preBody,
                reference: '',
                hadithId: hadith?.id ?? '',
                scheduledAt: preTime,
                soundEnabled: cfg.soundEnabled,
                vibrate: cfg.vibrate,
                isPreReminder: true,
              ),
            );
          }
        }

        if (cfg.atPrayerTime && prayerTime.isAfter(now)) {
          final shortBody = _bodyForPrayer(type);
          final expanded = hadith != null
              ? '$shortBody\n\nHadith of the Day:\n"${hadith.english}"\n\n— ${hadith.reference}'
              : shortBody;

          entries.add(
            ScheduledPrayerEntry(
              id: 3000 + (dayOffset * 10) + type.index,
              prayerType: type,
              title: '${type.displayName} Salah Time ($timeStr)',
              body: shortBody,
              expandedText: expanded,
              reference: hadith?.reference ?? '',
              hadithId: hadith?.id ?? '',
              scheduledAt: prayerTime,
              soundEnabled: cfg.soundEnabled,
              vibrate: cfg.vibrate,
              isPreReminder: false,
            ),
          );
        }
      }
    }
    return entries;
  }

  String _bodyForPrayer(PrayerType type) {
    switch (type) {
      case PrayerType.fajr:
        return 'It is time for Fajr. Begin your day with Salah.';
      case PrayerType.dhuhr:
        return 'Pause your work and give time to your Salah.';
      case PrayerType.asr:
        return 'Protect your Asr prayer. Take a moment for Salah.';
      case PrayerType.maghrib:
        return 'It is time for Maghrib Salah.';
      case PrayerType.isha:
        return 'Complete your day with Isha Salah.';
    }
  }

  /// Synchronizes all enabled 5-prayer notifications without touching Fajr Wake-Up Alarm.
  Future<NotificationSyncResult> syncPrayerNotifications({
    required PrayerSettings prayerSettings,
    required Map<PrayerType, PrayerNotificationConfig> configs,
  }) async {
    await initialize();
    _diagnosticLogs.clear();

    final anyEnabled = configs.values.any((c) => c.enabled);
    final entries = await buildScheduleEntries(
      prayerSettings: prayerSettings,
      configs: configs,
      days: 5,
    );

    if (Platform.isAndroid) {
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>(
          'syncPrayerNotifications',
          {'entries': entries.map((e) => e.toNativeMap()).toList()},
        );

        final notifEnabled = (raw?['notificationsEnabled'] as bool?) ?? false;
        final exactAlarms = (raw?['exactAlarms'] as bool?) ?? false;
        final count = (raw?['scheduledCount'] as int?) ?? 0;

        for (final e in entries) {
          _log(
            'Prayer=${e.prayerType.displayName} id=${e.id} '
            'hadith=${e.hadithId} '
            'time=${DateFormat('yyyy-MM-dd hh:mm a').format(e.scheduledAt.toLocal())} '
            'tz=${prayerSettings.timezoneId} exact=$exactAlarms',
          );
        }

        if (!notifEnabled) {
          return NotificationSyncResult(
            readiness: NotificationReadiness.permissionRequired,
            scheduledCount: count,
            notificationsEnabled: false,
            exactAlarms: exactAlarms,
          );
        }
        if (!anyEnabled) {
          return NotificationSyncResult(
            readiness: NotificationReadiness.disabled,
            scheduledCount: 0,
            notificationsEnabled: true,
            exactAlarms: exactAlarms,
          );
        }
        if (!exactAlarms) {
          return NotificationSyncResult(
            readiness: NotificationReadiness.exactAlarmRequired,
            scheduledCount: count,
            notificationsEnabled: true,
            exactAlarms: false,
          );
        }
        return NotificationSyncResult(
          readiness: NotificationReadiness.enabled,
          scheduledCount: count,
          notificationsEnabled: true,
          exactAlarms: true,
        );
      } catch (e) {
        _log('Android sync error: $e');
        return NotificationSyncResult(
          readiness: NotificationReadiness.error,
          scheduledCount: 0,
          notificationsEnabled: await areNotificationsEnabled(),
          exactAlarms: false,
          errorMessage: e.toString(),
        );
      }
    }

    // iOS rolling 5-day window via UNUserNotificationCenter
    for (int dayOffset = 0; dayOffset < 5; dayOffset++) {
      for (final type in PrayerType.values) {
        await _plugin.cancel(id: 3000 + (dayOffset * 10) + type.index);
        await _plugin.cancel(id: 4000 + (dayOffset * 10) + type.index);
      }
    }

    final notifEnabled = await areNotificationsEnabled();
    final location = TimezoneService.locationOrLocal(prayerSettings.timezoneId);

    for (final e in entries) {
      final iosBody = e.reference.isNotEmpty
          ? '${e.body}\n${e.reference} — Tap to read Hadith.'
          : e.body;
      await _scheduleFlutterLocal(
        id: e.id,
        title: e.title,
        body: iosBody,
        scheduledAt: tz.TZDateTime.from(e.scheduledAt.toUtc(), location),
        soundEnabled: e.soundEnabled,
        vibrate: e.vibrate,
        payload: e.hadithId.isNotEmpty
            ? '${e.hadithId}|${e.prayerType.key}'
            : null,
      );
      _log(
        'iOS Prayer=${e.prayerType.displayName} id=${e.id} hadith=${e.hadithId}',
      );
    }

    return NotificationSyncResult(
      readiness: !notifEnabled
          ? NotificationReadiness.permissionRequired
          : !anyEnabled
          ? NotificationReadiness.disabled
          : NotificationReadiness.enabled,
      scheduledCount: entries.length,
      notificationsEnabled: notifEnabled,
      exactAlarms: true,
    );
  }

  /// Schedules iOS time-sensitive Fajr wake-up notifications (IDs 5000..5002).
  Future<void> syncIosFajrFallback({
    required AlarmSettings alarmSettings,
    required PrayerSettings prayerSettings,
  }) async {
    await initialize();
    for (int i = 0; i < 3; i++) {
      await _plugin.cancel(id: 5000 + i);
    }
    if (!alarmSettings.enabled) return;

    final now = DateTime.now();
    final location = TimezoneService.locationOrLocal(prayerSettings.timezoneId);
    final fmt = DateFormat.jm();

    for (int i = 0; i < 3; i++) {
      final date = now.add(Duration(days: i));
      final schedule = _prayerTimeService.calculateForDate(
        date,
        prayerSettings,
      );
      final wakeTime = alarmSettings.resolveTriggerForSchedule(schedule);
      if (wakeTime != null && wakeTime.isAfter(now)) {
        await _scheduleFlutterLocal(
          id: 5000 + i,
          title: 'Fajr Wake-Up Reminder',
          body:
              'Fajr is at ${fmt.format(schedule.fajr.toLocal())}. Rise for Wudu and Fajr Salah.',
          scheduledAt: tz.TZDateTime.from(wakeTime.toUtc(), location),
          soundEnabled: true,
          vibrate: alarmSettings.vibrate,
          timeSensitive: true,
          payload: 'fajr_alarm_challenge|fajr',
        );
      }
    }
  }

  /// Displays an immediate real test notification with expanded Hadith (does not mark Salah completed).
  Future<bool> sendImmediateTestNotification() async {
    await initialize();
    final permitted = await areNotificationsEnabled();
    if (!permitted) return false;

    final hadith = await _hadithService.selectForPrayerAndDate(
      PrayerType.fajr,
      DateTime.now(),
    );
    const shortBody = 'It is time for Fajr. Begin your day with Salah.';
    final expanded = hadith != null
        ? '$shortBody\n\nHadith of the Day:\n"${hadith.english}"\n\n— ${hadith.reference}'
        : shortBody;

    final androidDetails = AndroidNotificationDetails(
      'daily_prayer_sound_vibrate',
      'Daily Prayer Notifications',
      channelDescription: 'Daily Salah time notifications',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_namaz',
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(
        expanded,
        contentTitle: 'Fajr Salah Time — Test',
        summaryText: hadith?.reference ?? 'Namaz Reminder',
      ),
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _plugin.show(
      id: 9900,
      title: 'Fajr Salah Time — Test',
      body: shortBody,
      notificationDetails: NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      ),
      payload: hadith != null ? '${hadith.id}|fajr' : 'fajr_muslim_657|fajr',
    );
    return true;
  }

  /// Schedules a real background test notification [delaySeconds] from now.
  Future<String> scheduleDelayedTestNotification({
    int delaySeconds = 10,
  }) async {
    await initialize();
    final permitted = await areNotificationsEnabled();
    if (!permitted) return 'permission_required';

    if (Platform.isAndroid) {
      try {
        final mode = await _channel.invokeMethod<String>(
          'scheduleDelayedTestNotification',
          {'delaySeconds': delaySeconds},
        );
        return mode ?? 'inexact';
      } catch (_) {
        return 'error';
      }
    }

    final scheduled = tz.TZDateTime.now(
      tz.local,
    ).add(Duration(seconds: delaySeconds));
    await _scheduleFlutterLocal(
      id: 9901,
      title: 'Fajr Salah Time — Background Test',
      body:
          'Whoever prays the morning prayer (Fajr) is under the protection of Allah. (Sahih Muslim 657)',
      scheduledAt: scheduled,
      soundEnabled: true,
      vibrate: true,
      payload: 'fajr_muslim_657|fajr',
    );
    return 'scheduled';
  }

  Future<NotificationDiagnostics> getDiagnostics(
    PrayerSettings prayerSettings,
  ) async {
    await initialize();
    if (Platform.isAndroid) {
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>(
          'getNotificationDiagnostics',
        );
        final upcoming = (raw?['upcoming'] as List<dynamic>? ?? []).map((e) {
          final m = Map<String, dynamic>.from(e as Map);
          final dt = DateTime.fromMillisecondsSinceEpoch(
            (m['triggerAtMillis'] as num).toInt(),
          );
          return '${m['title']} • ${DateFormat('EEE d MMM, hh:mm a').format(dt)}';
        }).toList();

        return NotificationDiagnostics(
          notificationsEnabled:
              (raw?['notificationsEnabled'] as bool?) ?? false,
          exactAlarms: (raw?['exactAlarms'] as bool?) ?? false,
          timezoneId: prayerSettings.timezoneId,
          locationLabel:
              '${prayerSettings.cityName}${prayerSettings.countryName.isNotEmpty ? ', ${prayerSettings.countryName}' : ''}',
          upcomingCount: (raw?['upcomingCount'] as int?) ?? 0,
          upcomingSummaries: upcoming,
        );
      } catch (_) {}
    }

    final pending = await _plugin.pendingNotificationRequests();
    return NotificationDiagnostics(
      notificationsEnabled: await areNotificationsEnabled(),
      exactAlarms: true,
      timezoneId: prayerSettings.timezoneId,
      locationLabel:
          '${prayerSettings.cityName}${prayerSettings.countryName.isNotEmpty ? ', ${prayerSettings.countryName}' : ''}',
      upcomingCount: pending.length,
      upcomingSummaries: pending
          .map((p) => '${p.title ?? 'Prayer'} (id=${p.id})')
          .toList(),
    );
  }

  Future<void> _scheduleFlutterLocal({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledAt,
    required bool soundEnabled,
    required bool vibrate,
    bool timeSensitive = false,
    String? payload,
  }) async {
    final iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: soundEnabled,
      interruptionLevel: timeSensitive
          ? InterruptionLevel.timeSensitive
          : InterruptionLevel.active,
    );

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledAt,
      notificationDetails: NotificationDetails(iOS: iosDetails),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }
}

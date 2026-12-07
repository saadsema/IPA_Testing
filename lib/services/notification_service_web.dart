import 'dart:async';
import 'dart:js_interop';
import 'package:intl/intl.dart';
import '../models/alarm_settings.dart';
import '../models/notification_settings.dart';
import '../models/prayer_settings.dart';
import '../models/prayer_type.dart';
import 'hadith_service.dart';
import 'prayer_time_service.dart';

@JS('namazWebNotif.requestPermission')
external JSPromise<JSBoolean> _reqNotifPerm();

@JS('namazWebNotif.isGranted')
external JSBoolean _isNotifGranted();

@JS('namazWebNotif.show')
external JSPromise<JSBoolean> _showNotif(JSString title, JSString body);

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

/// Web Notification API & in-session prayer reminder coordinator for PWA.
class NotificationService {
  final PrayerTimeService _prayerTimeService;
  final HadithService _hadithService;
  final List<Timer> _sessionTimers = [];
  final List<String> _diagnosticLogs = [];

  NotificationService(this._prayerTimeService, this._hadithService);

  void setOnNotificationTap(
    void Function(String hadithId, String prayerKey) cb,
  ) {}

  List<String> get diagnosticLogs => List.unmodifiable(_diagnosticLogs);

  void _log(String line) {
    _diagnosticLogs.add(line);
    if (_diagnosticLogs.length > 40) _diagnosticLogs.removeAt(0);
  }

  Future<void> initialize({
    void Function(String hadithId, String prayerKey)? onNotificationTap,
  }) async {
    _log('Web NotificationService initialized.');
  }

  Future<void> checkInitialNotificationTap() async {}

  Future<bool> requestPermission() async {
    try {
      final granted = (await _reqNotifPerm().toDart).toDart;
      _log('Web notification permission: $granted');
      return granted;
    } catch (e) {
      _log('Web notification permission error: $e');
      return false;
    }
  }

  Future<bool> areNotificationsEnabled() async {
    try {
      return _isNotifGranted().toDart;
    } catch (_) {
      return false;
    }
  }

  Future<void> openNotificationSettings() async {}

  Future<List<ScheduledPrayerEntry>> buildScheduleEntries({
    required PrayerSettings prayerSettings,
    required Map<PrayerType, PrayerNotificationConfig> configs,
    DateTime? nowOverride,
    int days = 2,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final fmt = DateFormat.jm();
    final entries = <ScheduledPrayerEntry>[];
    for (int d = 0; d < days; d++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: d));
      final pt = _prayerTimeService.calculateForDate(day, prayerSettings);
      for (final type in PrayerType.values) {
        final cfg = configs[type] ?? PrayerNotificationConfig.defaultFor(type);
        if (!cfg.enabled) continue;
        final t = pt.timeFor(type);
        final timeStr = fmt.format(t.toLocal());
        final hadith = await _hadithService.selectForPrayerAndDate(type, day);
        if (cfg.atPrayerTime && t.isAfter(now)) {
          final body = 'It is time for ${type.displayName} Salah.';
          final expanded = hadith != null
              ? '$body\n\n"${hadith.english}"\n— ${hadith.reference}'
              : body;
          entries.add(ScheduledPrayerEntry(
            id: 3000 + d * 10 + type.index,
            prayerType: type,
            title: '${type.displayName} Salah Time ($timeStr)',
            body: body,
            expandedText: expanded,
            reference: hadith?.reference ?? '',
            hadithId: hadith?.id ?? '',
            scheduledAt: t,
            soundEnabled: cfg.soundEnabled,
            vibrate: cfg.vibrate,
            isPreReminder: false,
          ));
        }
      }
    }
    return entries;
  }

  Future<NotificationSyncResult> syncPrayerNotifications({
    required PrayerSettings prayerSettings,
    required Map<PrayerType, PrayerNotificationConfig> configs,
    bool allowPermissionPrompt = false,
  }) async {
    for (final t in _sessionTimers) {
      t.cancel();
    }
    _sessionTimers.clear();

    var granted = await areNotificationsEnabled();
    if (!granted && allowPermissionPrompt) {
      granted = await requestPermission();
    }
    if (!granted) {
      return const NotificationSyncResult(
        readiness: NotificationReadiness.permissionRequired,
        scheduledCount: 0,
        notificationsEnabled: false,
        exactAlarms: false,
      );
    }

    final entries = await buildScheduleEntries(
      prayerSettings: prayerSettings,
      configs: configs,
    );
    final now = DateTime.now();
    for (final e in entries) {
      final diff = e.scheduledAt.difference(now);
      if (diff.inSeconds > 0 && diff.inHours < 24) {
        _sessionTimers.add(Timer(diff, () {
          _showNotif(e.title.toJS, e.body.toJS);
        }));
      }
    }
    return NotificationSyncResult(
      readiness: NotificationReadiness.enabled,
      scheduledCount: entries.length,
      notificationsEnabled: true,
      exactAlarms: false,
    );
  }

  Future<void> syncIosFajrFallback({
    required AlarmSettings alarmSettings,
    required PrayerSettings prayerSettings,
  }) async {}

  Future<bool> sendImmediateTestNotification() async {
    final granted = await areNotificationsEnabled() || await requestPermission();
    if (!granted) return false;
    return (await _showNotif(
      'Namaz Reminder • Test Notification'.toJS,
      'Notifications are enabled in this browser while the PWA is open.'.toJS,
    ).toDart).toDart;
  }

  Future<String> scheduleDelayedTestNotification({int delaySeconds = 10}) async {
    final granted = await areNotificationsEnabled() || await requestPermission();
    if (!granted) return 'permission_required';
    Timer(Duration(seconds: delaySeconds), () {
      _showNotif(
        'Namaz Reminder • Scheduled Test'.toJS,
        'Your ${delaySeconds}s web reminder fired successfully.'.toJS,
      );
    });
    return 'scheduled';
  }

  Future<NotificationDiagnostics> getDiagnostics(
    PrayerSettings prayerSettings,
  ) async {
    final enabled = await areNotificationsEnabled();
    final locLabel = prayerSettings.countryName.isNotEmpty
        ? '${prayerSettings.cityName}, ${prayerSettings.countryName}'
        : prayerSettings.cityName;
    return NotificationDiagnostics(
      notificationsEnabled: enabled,
      exactAlarms: false,
      timezoneId: prayerSettings.timezoneId,
      locationLabel: locLabel,
      upcomingCount: _sessionTimers.length,
      upcomingSummaries: _diagnosticLogs.reversed.take(5).toList(),
    );
  }
}

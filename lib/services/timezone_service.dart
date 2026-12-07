import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Initializes and manages timezone database for accurate offline scheduling.
class TimezoneService {
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fallback to UTC if device timezone lookup fails in test or restricted env
      tz.setLocalLocation(tz.UTC);
    }
    _initialized = true;
  }

  static tz.Location locationOrLocal(String timezoneId) {
    if (!_initialized) {
      tz_data.initializeTimeZones();
      _initialized = true;
    }
    try {
      return tz.getLocation(timezoneId);
    } catch (_) {
      return tz.local;
    }
  }

  static Future<String> getDeviceTimezoneId() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      return info.identifier;
    } catch (_) {
      return 'UTC';
    }
  }
}

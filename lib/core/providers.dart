import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../database/app_repository.dart';
import '../models/alarm_settings.dart';
import '../models/daily_prayer_record.dart';
import '../models/islamic_reminder.dart';
import '../models/notification_settings.dart';
import '../models/prayer_settings.dart';
import '../models/prayer_type.dart';
import '../models/user_profile.dart';
import '../services/alarm_service.dart';
import '../services/backup_service.dart';
import '../services/hadith_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/prayer_time_service.dart';
import '../services/reminder_service.dart';
import '../services/statistics_service.dart';
import '../services/timezone_service.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) => AppDatabase());

final appRepositoryProvider = Provider<AppRepository>(
  (ref) => AppRepository(ref.watch(appDatabaseProvider)),
);

final prayerTimeServiceProvider = Provider<PrayerTimeService>(
  (ref) => PrayerTimeService(),
);

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(),
);

final alarmServiceProvider = Provider<AlarmService>(
  (ref) => AlarmService(
    ref.watch(prayerTimeServiceProvider),
    ref.watch(notificationServiceProvider),
  ),
);

final hadithServiceProvider = Provider<HadithService>((ref) => HadithService());

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(
    ref.watch(prayerTimeServiceProvider),
    ref.watch(hadithServiceProvider),
  ),
);

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(),
);

final statisticsServiceProvider = Provider<StatisticsService>(
  (ref) => StatisticsService(),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(appRepositoryProvider)),
);

class AppDataState {
  final bool onboardingCompleted;
  final ThemeMode themeMode;
  final UserProfile profile;
  final PrayerSettings prayerSettings;
  final AlarmSettings alarmSettings;
  final Map<PrayerType, PrayerNotificationConfig> notificationConfigs;
  final DailyPrayerRecord todayRecord;
  final FajrRecord todayFajrRecord;
  final List<DailyPrayerRecord> allRecords;
  final List<FajrRecord> allFajrRecords;
  final Set<String> favouriteReminderIds;
  final List<IslamicReminder> reminders;
  final DailyPrayerSchedule todaySchedule;
  final String alarmScheduleStatus;
  final AlarmPermissionStatus alarmPermissions;
  final bool notificationsPermitted;
  final NotificationSyncResult notificationSyncResult;

  const AppDataState({
    required this.onboardingCompleted,
    required this.themeMode,
    required this.profile,
    required this.prayerSettings,
    required this.alarmSettings,
    required this.notificationConfigs,
    required this.todayRecord,
    required this.todayFajrRecord,
    required this.allRecords,
    required this.allFajrRecords,
    required this.favouriteReminderIds,
    required this.reminders,
    required this.todaySchedule,
    required this.alarmScheduleStatus,
    required this.alarmPermissions,
    required this.notificationsPermitted,
    required this.notificationSyncResult,
  });

  AppDataState copyWith({
    bool? onboardingCompleted,
    ThemeMode? themeMode,
    UserProfile? profile,
    PrayerSettings? prayerSettings,
    AlarmSettings? alarmSettings,
    Map<PrayerType, PrayerNotificationConfig>? notificationConfigs,
    DailyPrayerRecord? todayRecord,
    FajrRecord? todayFajrRecord,
    List<DailyPrayerRecord>? allRecords,
    List<FajrRecord>? allFajrRecords,
    Set<String>? favouriteReminderIds,
    List<IslamicReminder>? reminders,
    DailyPrayerSchedule? todaySchedule,
    String? alarmScheduleStatus,
    AlarmPermissionStatus? alarmPermissions,
    bool? notificationsPermitted,
    NotificationSyncResult? notificationSyncResult,
  }) {
    return AppDataState(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      themeMode: themeMode ?? this.themeMode,
      profile: profile ?? this.profile,
      prayerSettings: prayerSettings ?? this.prayerSettings,
      alarmSettings: alarmSettings ?? this.alarmSettings,
      notificationConfigs: notificationConfigs ?? this.notificationConfigs,
      todayRecord: todayRecord ?? this.todayRecord,
      todayFajrRecord: todayFajrRecord ?? this.todayFajrRecord,
      allRecords: allRecords ?? this.allRecords,
      allFajrRecords: allFajrRecords ?? this.allFajrRecords,
      favouriteReminderIds: favouriteReminderIds ?? this.favouriteReminderIds,
      reminders: reminders ?? this.reminders,
      todaySchedule: todaySchedule ?? this.todaySchedule,
      alarmScheduleStatus: alarmScheduleStatus ?? this.alarmScheduleStatus,
      alarmPermissions: alarmPermissions ?? this.alarmPermissions,
      notificationsPermitted:
          notificationsPermitted ?? this.notificationsPermitted,
      notificationSyncResult:
          notificationSyncResult ?? this.notificationSyncResult,
    );
  }
}

final appControllerProvider =
    StateNotifierProvider<AppController, AsyncValue<AppDataState>>((ref) {
      return AppController(ref);
    });

class AppController extends StateNotifier<AsyncValue<AppDataState>> {
  final Ref _ref;

  AppController(this._ref) : super(const AsyncValue.loading()) {
    initialize();
  }

  static const _prefOnboardingKey = 'onboarding_completed';
  static const _prefThemeModeKey = 'theme_mode';

  Future<void> initialize() async {
    try {
      await TimezoneService.initialize();
      final prefs = await SharedPreferences.getInstance();
      final onboardingDone = prefs.getBool(_prefOnboardingKey) ?? false;
      final themeStr = prefs.getString(_prefThemeModeKey) ?? 'system';
      final themeMode = _parseThemeMode(themeStr);

      final repo = _ref.read(appRepositoryProvider);
      final profile = await repo.getProfile();
      final prayerSettings = await repo.getPrayerSettings();
      final alarmSettings = await repo.getAlarmSettings();
      final notifConfigs = await repo.getAllNotificationSettings();
      final todayKey = StatisticsService.formatDateKey(DateTime.now());
      final todayRecord = await repo.getDailyRecord(todayKey);
      final todayFajrRecord = await repo.getFajrRecord(todayKey);
      final allRecords = await repo.getAllDailyRecords();
      final allFajrRecords = await repo.getAllFajrRecords();
      final favIds = await repo.getFavouriteReminderIds();

      final rawReminders = await _ref.read(reminderServiceProvider).loadAll();
      final reminders = rawReminders
          .map((r) => r.copyWith(isFavourite: favIds.contains(r.id)))
          .toList();

      final prayerTimeSvc = _ref.read(prayerTimeServiceProvider);
      final schedule = prayerTimeSvc.calculateForDate(
        DateTime.now(),
        prayerSettings,
      );

      final alarmSvc = _ref.read(alarmServiceProvider);
      final notifSvc = _ref.read(notificationServiceProvider);
      await notifSvc.initialize();

      final alarmPerms = await alarmSvc.checkPermissions();
      final notifPermitted = await notifSvc.areNotificationsEnabled();

      String alarmStatus = 'disabled';
      NotificationSyncResult notifSync = NotificationSyncResult(
        readiness: notifPermitted
            ? NotificationReadiness.disabled
            : NotificationReadiness.permissionRequired,
        scheduledCount: 0,
        notificationsEnabled: notifPermitted,
        exactAlarms: alarmPerms.exactAlarms,
      );
      if (onboardingDone) {
        alarmStatus = await alarmSvc.syncFajrAlarm(
          alarmSettings: alarmSettings,
          prayerSettings: prayerSettings,
        );
        notifSync = await notifSvc.syncPrayerNotifications(
          prayerSettings: prayerSettings,
          configs: notifConfigs,
        );
      }

      state = AsyncValue.data(
        AppDataState(
          onboardingCompleted: onboardingDone,
          themeMode: themeMode,
          profile: profile,
          prayerSettings: prayerSettings,
          alarmSettings: alarmSettings,
          notificationConfigs: notifConfigs,
          todayRecord: todayRecord,
          todayFajrRecord: todayFajrRecord,
          allRecords: allRecords,
          allFajrRecords: allFajrRecords,
          favouriteReminderIds: favIds,
          reminders: reminders,
          todaySchedule: schedule,
          alarmScheduleStatus: alarmStatus,
          alarmPermissions: alarmPerms,
          notificationsPermitted: notifPermitted,
          notificationSyncResult: notifSync,
        ),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  ThemeMode _parseThemeMode(String v) {
    switch (v) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    final str = mode == ThemeMode.light
        ? 'light'
        : mode == ThemeMode.dark
        ? 'dark'
        : 'system';
    await prefs.setString(_prefThemeModeKey, str);
    state.whenData((data) {
      state = AsyncValue.data(data.copyWith(themeMode: mode));
    });
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefOnboardingKey, true);
    final current = state.valueOrNull;
    if (current == null) return;
    final alarmStatus = await _ref
        .read(alarmServiceProvider)
        .syncFajrAlarm(
          alarmSettings: current.alarmSettings,
          prayerSettings: current.prayerSettings,
        );
    final notifSync = await _ref
        .read(notificationServiceProvider)
        .syncPrayerNotifications(
          prayerSettings: current.prayerSettings,
          configs: current.notificationConfigs,
        );
    state = AsyncValue.data(
      current.copyWith(
        onboardingCompleted: true,
        alarmScheduleStatus: alarmStatus,
        notificationSyncResult: notifSync,
      ),
    );
  }

  Future<void> refreshPermissions() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final alarmPerms = await _ref.read(alarmServiceProvider).checkPermissions();
    final notifPermitted = await _ref
        .read(notificationServiceProvider)
        .areNotificationsEnabled();

    String alarmStatus = current.alarmScheduleStatus;
    NotificationSyncResult notifSync = current.notificationSyncResult;
    if (current.onboardingCompleted) {
      alarmStatus = await _ref
          .read(alarmServiceProvider)
          .syncFajrAlarm(
            alarmSettings: current.alarmSettings,
            prayerSettings: current.prayerSettings,
          );
      notifSync = await _ref
          .read(notificationServiceProvider)
          .syncPrayerNotifications(
            prayerSettings: current.prayerSettings,
            configs: current.notificationConfigs,
          );
    }

    state = AsyncValue.data(
      current.copyWith(
        alarmPermissions: alarmPerms,
        notificationsPermitted: notifPermitted,
        alarmScheduleStatus: alarmStatus,
        notificationSyncResult: notifSync,
      ),
    );
  }

  Future<void> onAppResumed() async {
    final current = state.valueOrNull;
    if (current == null || !current.onboardingCompleted) return;
    await TimezoneService.initialize();
    final now = DateTime.now();
    final schedule = _ref
        .read(prayerTimeServiceProvider)
        .calculateForDate(now, current.prayerSettings);
    final alarmPerms = await _ref.read(alarmServiceProvider).checkPermissions();
    final notifPermitted = await _ref
        .read(notificationServiceProvider)
        .areNotificationsEnabled();
    final alarmStatus = await _ref
        .read(alarmServiceProvider)
        .syncFajrAlarm(
          alarmSettings: current.alarmSettings,
          prayerSettings: current.prayerSettings,
        );
    final notifSync = await _ref
        .read(notificationServiceProvider)
        .syncPrayerNotifications(
          prayerSettings: current.prayerSettings,
          configs: current.notificationConfigs,
        );
    state = AsyncValue.data(
      current.copyWith(
        todaySchedule: schedule,
        alarmPermissions: alarmPerms,
        notificationsPermitted: notifPermitted,
        alarmScheduleStatus: alarmStatus,
        notificationSyncResult: notifSync,
      ),
    );
  }

  Future<void> updateProfile(UserProfile profile) async {
    await _ref.read(appRepositoryProvider).saveProfile(profile);
    state.whenData((data) {
      state = AsyncValue.data(data.copyWith(profile: profile));
    });
  }

  Future<void> clearProfile() async {
    await _ref.read(appRepositoryProvider).clearProfile();
    final empty = await _ref.read(appRepositoryProvider).getProfile();
    state.whenData((data) {
      state = AsyncValue.data(data.copyWith(profile: empty));
    });
  }

  Future<void> updatePrayerSettings(PrayerSettings settings) async {
    final repo = _ref.read(appRepositoryProvider);
    await repo.savePrayerSettings(settings);

    final schedule = _ref
        .read(prayerTimeServiceProvider)
        .calculateForDate(DateTime.now(), settings);

    final current = state.valueOrNull;
    if (current == null) return;

    final alarmStatus = await _ref
        .read(alarmServiceProvider)
        .syncFajrAlarm(
          alarmSettings: current.alarmSettings,
          prayerSettings: settings,
        );
    final notifSync = await _ref
        .read(notificationServiceProvider)
        .syncPrayerNotifications(
          prayerSettings: settings,
          configs: current.notificationConfigs,
        );

    state = AsyncValue.data(
      current.copyWith(
        prayerSettings: settings,
        todaySchedule: schedule,
        alarmScheduleStatus: alarmStatus,
        notificationSyncResult: notifSync,
      ),
    );
  }

  Future<void> updateAlarmSettings(AlarmSettings settings) async {
    await _ref.read(appRepositoryProvider).saveAlarmSettings(settings);
    final current = state.valueOrNull;
    if (current == null) return;
    final alarmStatus = await _ref
        .read(alarmServiceProvider)
        .syncFajrAlarm(
          alarmSettings: settings,
          prayerSettings: current.prayerSettings,
        );
    state = AsyncValue.data(
      current.copyWith(
        alarmSettings: settings,
        alarmScheduleStatus: alarmStatus,
      ),
    );
  }

  Future<void> updateNotificationConfig(PrayerNotificationConfig config) async {
    await _ref.read(appRepositoryProvider).saveNotificationSetting(config);
    final current = state.valueOrNull;
    if (current == null) return;
    final updatedMap = Map<PrayerType, PrayerNotificationConfig>.from(
      current.notificationConfigs,
    )..[config.prayerType] = config;

    final notifSync = await _ref
        .read(notificationServiceProvider)
        .syncPrayerNotifications(
          prayerSettings: current.prayerSettings,
          configs: updatedMap,
        );

    state = AsyncValue.data(
      current.copyWith(
        notificationConfigs: updatedMap,
        notificationSyncResult: notifSync,
      ),
    );
  }

  Future<void> togglePrayerCompleted(
    String dateKey,
    PrayerType type,
    bool completed,
  ) async {
    final repo = _ref.read(appRepositoryProvider);
    final existing = await repo.getDailyRecord(dateKey);
    final updated = existing.withPrayerStatus(type, completed);
    await repo.saveDailyRecord(updated);

    if (type == PrayerType.fajr) {
      final fajrRec = await repo.getFajrRecord(dateKey);
      await repo.saveFajrRecord(fajrRec.copyWith(salahCompleted: completed));
    }

    await _reloadRecords();
  }

  Future<void> updateFajrChecklist(FajrRecord record) async {
    await _ref.read(appRepositoryProvider).saveFajrRecord(record);
    await _reloadRecords();
  }

  Future<void> _reloadRecords() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final repo = _ref.read(appRepositoryProvider);
    final todayKey = StatisticsService.formatDateKey(DateTime.now());
    final todayRecord = await repo.getDailyRecord(todayKey);
    final todayFajr = await repo.getFajrRecord(todayKey);
    final allRecords = await repo.getAllDailyRecords();
    final allFajr = await repo.getAllFajrRecords();

    state = AsyncValue.data(
      current.copyWith(
        todayRecord: todayRecord,
        todayFajrRecord: todayFajr,
        allRecords: allRecords,
        allFajrRecords: allFajr,
      ),
    );
  }

  Future<void> toggleReminderFavourite(String reminderId) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final isFav = !current.favouriteReminderIds.contains(reminderId);
    await _ref
        .read(appRepositoryProvider)
        .toggleFavouriteReminder(reminderId, isFav);

    final newFavs = Set<String>.from(current.favouriteReminderIds);
    if (isFav) {
      newFavs.add(reminderId);
    } else {
      newFavs.remove(reminderId);
    }

    final updatedReminders = current.reminders
        .map((r) => r.id == reminderId ? r.copyWith(isFavourite: isFav) : r)
        .toList();

    state = AsyncValue.data(
      current.copyWith(
        favouriteReminderIds: newFavs,
        reminders: updatedReminders,
      ),
    );
  }

  Future<void> clearHistory() async {
    await _ref.read(appRepositoryProvider).clearPrayerHistory();
    await _reloadRecords();
  }

  Future<void> resetApplication() async {
    await _ref.read(alarmServiceProvider).cancelFajrAlarm();
    await _ref.read(appRepositoryProvider).resetAllData();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await initialize();
  }

  Future<void> restoreBackup(BackupPreview preview) async {
    await _ref.read(backupServiceProvider).applyRestore(preview);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefOnboardingKey, true);
    await initialize();
  }
}

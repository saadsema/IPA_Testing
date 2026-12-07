import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import '../features/alarm/alarm_challenge_screen.dart';
import '../features/home/home_dashboard_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/reminders/hadith_detail_screen.dart';
import '../features/salah_tracker/salah_tracker_screen.dart';
import '../features/settings/settings_screen.dart';
import '../models/alarm_settings.dart';
import '../models/prayer_type.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  int _index = 0;
  bool _alarmChallengeOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final notifSvc = ref.read(notificationServiceProvider);
    final alarmSvc = ref.read(alarmServiceProvider);
    notifSvc.setOnNotificationTap(_openFromNotification);
    alarmSvc.setOnAlarmRinging(_openChallengeFromPayload);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await notifSvc.checkInitialNotificationTap();
      final active = await alarmSvc.getActiveAlarmPayload();
      if (active != null) {
        await _openChallengeFromPayload(active);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(appControllerProvider.notifier).onAppResumed();
      ref.read(alarmServiceProvider).getActiveAlarmPayload().then((active) {
        if (active != null && mounted) {
          _openChallengeFromPayload(active);
        }
      });
    }
  }

  Future<void> _openChallengeFromPayload(Map<String, dynamic> payload) async {
    if (_alarmChallengeOpen || !mounted) return;
    _alarmChallengeOpen = true;
    final alarmSvc = ref.read(alarmServiceProvider);
    final method = AlarmDismissalMethod.fromKey(
      payload['dismissalMethod'] as String?,
    );
    final fajrTimeText = (payload['fajrTimeText'] as String?) ?? '';
    final snoozeMinutes = (payload['snoozeMinutes'] as int?) ?? 10;
    final longPressSeconds = (payload['longPressSeconds'] as int?) ?? 5;
    final mathDifficulty = MathDifficulty.fromKey(
      payload['mathDifficulty'] as String?,
    );
    final shakeCount = (payload['shakeCount'] as int?) ?? 3;

    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => AlarmChallengeScreen(
          method: method,
          fajrTimeText: fajrTimeText,
          snoozeMinutes: snoozeMinutes,
          longPressSeconds: longPressSeconds,
          mathDifficulty: mathDifficulty,
          shakeCount: shakeCount,
          onDismissed: () => alarmSvc.dismissActiveAlarm(),
          onSnoozed: () => alarmSvc.snoozeActiveAlarm(snoozeMinutes),
        ),
      ),
    );
    _alarmChallengeOpen = false;
  }

  Future<void> _openFromNotification(String hadithId, String prayerKey) async {
    if (hadithId == 'fajr_alarm_challenge') {
      final settings = ref
          .read(appControllerProvider)
          .valueOrNull
          ?.alarmSettings;
      if (settings != null && mounted) {
        await _openChallengeFromPayload({
          'dismissalMethod': settings.dismissalMethod.key,
          'fajrTimeText': '',
          'snoozeMinutes': settings.snoozeMinutes,
          'longPressSeconds': settings.longPressSeconds,
          'mathDifficulty': settings.mathDifficulty.key,
          'shakeCount': settings.shakeCount,
        });
      }
      return;
    }

    final hadithSvc = ref.read(hadithServiceProvider);
    var hadith = await hadithSvc.findById(hadithId);
    if (hadith == null && prayerKey.isNotEmpty) {
      hadith = await hadithSvc.selectForPrayerAndDate(
        PrayerType.fromKey(prayerKey),
        DateTime.now(),
      );
    }
    if (hadith == null || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => HadithDetailScreen(hadith: hadith!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeDashboardScreen(onOpenSalahTab: () => setState(() => _index = 1)),
      const SalahTrackerScreen(),
      const ProgressScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: 'My Salah',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

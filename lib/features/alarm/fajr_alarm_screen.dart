import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../core/providers.dart';
import '../../models/alarm_settings.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_scaffold.dart';
import 'alarm_challenge_screen.dart';

class FajrAlarmScreen extends ConsumerStatefulWidget {
  const FajrAlarmScreen({super.key});

  @override
  ConsumerState<FajrAlarmScreen> createState() => _FajrAlarmScreenState();
}

class _FajrAlarmScreenState extends ConsumerState<FajrAlarmScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(appControllerProvider.notifier).refreshPermissions();
    }
  }

  IconData _iconForMethod(AlarmDismissalMethod method) {
    switch (method) {
      case AlarmDismissalMethod.normal:
        return Icons.alarm_off_outlined;
      case AlarmDismissalMethod.longPress:
        return Icons.touch_app_outlined;
      case AlarmDismissalMethod.tap:
        return Icons.ads_click_outlined;
      case AlarmDismissalMethod.swipe:
        return Icons.swipe_right_outlined;
      case AlarmDismissalMethod.quickMath:
        return Icons.calculate_outlined;
      case AlarmDismissalMethod.shake:
        return Icons.vibration_outlined;
    }
  }

  String _formatLocalTime(BuildContext context, DateTime dt) {
    final use24 = MediaQuery.alwaysUse24HourFormatOf(context);
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(dt.toLocal()),
      alwaysUse24HourFormat: use24,
    );
  }

  Future<void> _pickManualTime(
    BuildContext context,
    AlarmSettings alarm,
    DateTime fajr,
    DateTime sunrise,
    dynamic schedule,
  ) async {
    final initial = (alarm.manualHour != null && alarm.manualMinute != null)
        ? TimeOfDay(hour: alarm.manualHour!, minute: alarm.manualMinute!)
        : TimeOfDay.fromDateTime(fajr.toLocal());

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'Select Manual Fajr Alarm Time',
    );
    if (picked == null || !context.mounted) return;

    if (!AlarmSettings.isWithinFajrWindow(
      schedule,
      picked.hour,
      picked.minute,
    )) {
      final fajrStr = _formatLocalTime(context, fajr);
      final sunriseStr = _formatLocalTime(context, sunrise);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please choose a time between $fajrStr and before $sunriseStr (Sunrise).',
          ),
        ),
      );
      return;
    }

    await ref
        .read(appControllerProvider.notifier)
        .updateAlarmSettings(
          alarm.copyWith(
            mode: FajrAlarmMode.manual,
            manualHour: picked.hour,
            manualMinute: picked.minute,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final alarm = data.alarmSettings;
    final schedule = data.todaySchedule;
    final ctrl = ref.read(appControllerProvider.notifier);
    final alarmSvc = ref.read(alarmServiceProvider);

    final now = DateTime.now();
    final tomorrowSchedule = ref
        .read(prayerTimeServiceProvider)
        .calculateForDate(
          now.add(const Duration(days: 1)),
          data.prayerSettings,
        );

    final todayWake = alarm.resolveTriggerForSchedule(schedule);
    final tomorrowWake = alarm.resolveTriggerForSchedule(tomorrowSchedule);
    final useToday = todayWake != null && todayWake.isAfter(now);
    final nextWake = useToday ? todayWake : tomorrowWake;
    final nextFajr = useToday ? schedule.fajr : tomorrowSchedule.fajr;

    final fajrStr = _formatLocalTime(context, schedule.fajr);
    final sunriseStr = _formatLocalTime(context, schedule.sunrise);
    final bool isManualInvalid =
        alarm.isManual &&
        (alarm.manualHour == null ||
            alarm.manualMinute == null ||
            !AlarmSettings.isWithinFajrWindow(
              schedule,
              alarm.manualHour!,
              alarm.manualMinute!,
            ));

    return AppScaffold(
      title: 'Fajr Wake-Up Alarm',
      backgroundAsset: 'assets/images/dawn_sky.jpg',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                Image.asset(
                  'assets/images/dawn_sky.jpg',
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.midnightTeal.withValues(alpha: 0.3),
                          AppColors.midnightTeal.withValues(alpha: 0.88),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            !alarm.enabled
                                ? 'Alarm Disabled'
                                : nextWake != null
                                ? 'Next Alarm: ${_formatLocalTime(context, nextWake)}'
                                : 'Set Valid Manual Fajr Time',
                            style: const TextStyle(
                              color: AppColors.lightIvoryText,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Fajr at ${_formatLocalTime(context, nextFajr)} • ${alarm.offsetLabel}',
                            style: const TextStyle(
                              color: AppColors.champagneGold,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Switch(
                        value: alarm.enabled,
                        onChanged: (v) => ctrl.updateAlarmSettings(
                          alarm.copyWith(enabled: v),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (!kIsWeb &&
              defaultTargetPlatform == TargetPlatform.android &&
              alarm.enabled &&
              !data.alarmPermissions.exactAlarms)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: AppCard(
                color: AppColors.warning.withValues(alpha: 0.14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.warning,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Exact Alarm Permission Denied',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Without exact alarm permission on Android, exact alarm delivery cannot be guaranteed and may be delayed by battery optimizations.',
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: alarmSvc.openExactAlarmSettings,
                      child: const Text('Grant Exact Alarm Permission'),
                    ),
                  ],
                ),
              ),
            ),

          if (!kIsWeb &&
              defaultTargetPlatform == TargetPlatform.android &&
              alarm.enabled &&
              !data.alarmPermissions.fullScreenIntent)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.fullscreen, color: AppColors.champagneGold),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Full-Screen Intent Restricted',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Full-screen launch over the lock screen is not permitted. A high-priority alarm notification with Snooze & Dismiss actions will be shown instead.',
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: alarmSvc.openFullScreenIntentSettings,
                      child: const Text('Allow Full-Screen Alarms'),
                    ),
                  ],
                ),
              ),
            ),

          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alarm Configuration',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<FajrAlarmMode>(
                  initialValue: alarm.mode,
                  decoration: const InputDecoration(
                    labelText: 'Fajr Alarm Mode',
                  ),
                  items: FajrAlarmMode.values
                      .map(
                        (m) => DropdownMenuItem(value: m, child: Text(m.label)),
                      )
                      .toList(),
                  onChanged: (v) async {
                    if (v == null) return;
                    if (v == FajrAlarmMode.manual) {
                      await ctrl.updateAlarmSettings(
                        alarm.copyWith(mode: FajrAlarmMode.manual),
                      );
                      if (context.mounted &&
                          (alarm.manualHour == null ||
                              alarm.manualMinute == null)) {
                        await _pickManualTime(
                          context,
                          alarm.copyWith(mode: FajrAlarmMode.manual),
                          schedule.fajr,
                          schedule.sunrise,
                          schedule,
                        );
                      }
                    } else {
                      await ctrl.updateAlarmSettings(alarm.copyWith(mode: v));
                    }
                  },
                ),
                if (alarm.isManual) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isManualInvalid
                            ? AppColors.warning
                            : AppColors.champagneGold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Manual Fajr Alarm',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    alarm.manualHour != null &&
                                            alarm.manualMinute != null
                                        ? 'Selected time: ${MaterialLocalizations.of(context).formatTimeOfDay(
                                            TimeOfDay(hour: alarm.manualHour!, minute: alarm.manualMinute!),
                                            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
                                          )}'
                                        : 'Selected time: Not set',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _pickManualTime(
                                context,
                                alarm,
                                schedule.fajr,
                                schedule.sunrise,
                                schedule,
                              ),
                              icon: const Icon(Icons.access_time, size: 18),
                              label: Text(
                                alarm.manualHour == null
                                    ? 'Select Time'
                                    : 'Change',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Allowed time: $fajrStr – $sunriseStr (before sunrise)',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (isManualInvalid) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Please choose a time inside today\'s Fajr window ($fajrStr to before $sunriseStr). No alarm is scheduled outside this range.',
                            style: TextStyle(
                              color: AppColors.warning,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: alarm.soundKey,
                  decoration: const InputDecoration(labelText: 'Alarm Sound'),
                  items: const [
                    DropdownMenuItem(
                      value: 'default_alarm',
                      child: Text('System Alarm Tone'),
                    ),
                    DropdownMenuItem(
                      value: 'gentle_chime',
                      child: Text('Gentle Notification Tone'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      ctrl.updateAlarmSettings(alarm.copyWith(soundKey: v));
                    }
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: alarm.snoozeMinutes,
                  decoration: const InputDecoration(
                    labelText: 'Snooze Duration',
                  ),
                  items: const [5, 10, 15]
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text('$m minutes'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      ctrl.updateAlarmSettings(
                        alarm.copyWith(snoozeMinutes: v),
                      );
                    }
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Vibrate with Alarm'),
                  value: alarm.vibrate,
                  onChanged: (v) =>
                      ctrl.updateAlarmSettings(alarm.copyWith(vibrate: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Dismiss Alarm With
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dismiss Alarm With',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose how you want to turn off your Fajr alarm.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                ...AlarmDismissalMethod.values.map((m) {
                  final selected = alarm.dismissalMethod == m;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => ctrl.updateAlarmSettings(
                        alarm.copyWith(dismissalMethod: m),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: selected
                              ? AppColors.champagneGold.withValues(alpha: 0.14)
                              : Colors.transparent,
                          border: Border.all(
                            color: selected
                                ? AppColors.champagneGold
                                : Theme.of(context).colorScheme.outlineVariant,
                            width: selected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _iconForMethod(m),
                              color: selected
                                  ? AppColors.champagneGold
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.label,
                                    style: TextStyle(
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    m.description,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              selected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: selected
                                  ? AppColors.champagneGold
                                  : Theme.of(context).colorScheme.outline,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                // Task-specific configuration
                if (alarm.dismissalMethod ==
                    AlarmDismissalMethod.longPress) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: alarm.longPressSeconds,
                    decoration: const InputDecoration(
                      labelText: 'Hold Duration',
                    ),
                    items: AlarmSettings.allowedLongPressDurations
                        .map(
                          (sec) => DropdownMenuItem(
                            value: sec,
                            child: Text('$sec seconds'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        ctrl.updateAlarmSettings(
                          alarm.copyWith(longPressSeconds: v),
                        );
                      }
                    },
                  ),
                ] else if (alarm.dismissalMethod ==
                    AlarmDismissalMethod.quickMath) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<MathDifficulty>(
                    initialValue: alarm.mathDifficulty,
                    decoration: const InputDecoration(
                      labelText: 'Math Difficulty',
                    ),
                    items: MathDifficulty.values
                        .map(
                          (d) =>
                              DropdownMenuItem(value: d, child: Text(d.label)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        ctrl.updateAlarmSettings(
                          alarm.copyWith(mathDifficulty: v),
                        );
                      }
                    },
                  ),
                ] else if (alarm.dismissalMethod ==
                    AlarmDismissalMethod.shake) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: alarm.shakeCount,
                    decoration: const InputDecoration(
                      labelText: 'Required Shakes',
                    ),
                    items: AlarmSettings.allowedShakeCounts
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text('$c shakes'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        ctrl.updateAlarmSettings(alarm.copyWith(shakeCount: v));
                      }
                    },
                  ),
                ],

                if (alarm.dismissalMethod != AlarmDismissalMethod.normal) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            fullscreenDialog: true,
                            builder: (_) => AlarmChallengeScreen(
                              method: alarm.dismissalMethod,
                              fajrTimeText: _formatLocalTime(context, nextFajr),
                              snoozeMinutes: alarm.snoozeMinutes,
                              longPressSeconds: alarm.longPressSeconds,
                              mathDifficulty: alarm.mathDifficulty,
                              shakeCount: alarm.shakeCount,
                              isPreview: true,
                              onDismissed: () async {},
                              onSnoozed: () async {},
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.play_arrow_outlined, size: 18),
                      label: const Text('Preview Challenge'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Device Reliability & Battery',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data.alarmPermissions.ignoringBatteryOptimizations
                        ? 'Battery optimization is exempted for Namaz Reminder.'
                        : 'Some manufacturers (Xiaomi, Samsung, Oppo, Vivo) may delay background alarms under strict battery saver modes.',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: alarmSvc.openBatteryOptimizationSettings,
                          child: const Text('Battery Settings'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            await alarmSvc.triggerTestAlarm(alarm);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Test alarm scheduled for 5 seconds from now.',
                                  ),
                                ),
                              );
                            }
                          },
                          child: const Text('Test Alarm (5s)'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'iOS Reminder Behavior',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'iOS does not allow third-party apps to launch a full-screen background alarm over the lock screen. '
                    'Namaz Reminder schedules a time-sensitive local notification for your Fajr wake-up time. '
                    'Delivery and sound depend on iOS Notification and Focus/Mute settings.',
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

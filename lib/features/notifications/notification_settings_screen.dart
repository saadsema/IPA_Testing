import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../core/providers.dart';
import '../../models/prayer_type.dart';
import '../../services/notification_service.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/section_banner.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen>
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

  Future<void> _showDiagnosticsSheet(
    BuildContext context,
    NotificationDiagnostics diag,
    List<String> logs,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Notification Setup Check',
              style: Theme.of(
                ctx,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            _DiagRow(
              'Notifications Permitted',
              diag.notificationsEnabled ? 'Yes' : 'No',
            ),
            if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
              _DiagRow(
                'Exact Alarms Permitted',
                diag.exactAlarms ? 'Yes' : 'No (Inexact fallback)',
              ),
            _DiagRow('Location', diag.locationLabel),
            _DiagRow('Timezone', diag.timezoneId),
            _DiagRow(
              'Scheduled Upcoming',
              '${diag.upcomingCount} notification(s)',
            ),
            const Divider(height: 24),
            Text(
              'Upcoming Scheduled Prayer Alerts',
              style: Theme.of(
                ctx,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (diag.upcomingSummaries.isEmpty)
              const Text('No upcoming notifications currently scheduled.')
            else
              ...diag.upcomingSummaries
                  .take(15)
                  .map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('• $s', style: const TextStyle(fontSize: 13)),
                    ),
                  ),
            if (logs.isNotEmpty) ...[
              const Divider(height: 24),
              Text(
                'Recent Scheduling Log',
                style: Theme.of(
                  ctx,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...logs
                  .take(10)
                  .map(
                    (l) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(l, style: const TextStyle(fontSize: 11.5)),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final ctrl = ref.read(appControllerProvider.notifier);
    final notifSvc = ref.read(notificationServiceProvider);
    final alarmSvc = ref.read(alarmServiceProvider);
    final sync = data.notificationSyncResult;

    final (
      statusTitle,
      statusDesc,
      statusColor,
      statusIcon,
    ) = switch (sync.readiness) {
      NotificationReadiness.enabled => (
        'Notifications enabled',
        '${sync.scheduledCount} upcoming prayer alert(s) scheduled for ${data.prayerSettings.cityName}.',
        AppColors.success,
        Icons.check_circle_outline,
      ),
      NotificationReadiness.permissionRequired => (
        'Permission required',
        'Notification permission is denied. Enable notifications in system settings so Salah reminders can appear.',
        AppColors.warning,
        Icons.notifications_off_outlined,
      ),
      NotificationReadiness.exactAlarmRequired => (
        'Exact alarm permission required',
        '${sync.scheduledCount} notification(s) scheduled in inexact mode. Grant Exact Alarm permission for on-time delivery.',
        AppColors.warning,
        Icons.alarm_outlined,
      ),
      NotificationReadiness.disabled => (
        'Notifications disabled',
        'All five daily prayer notifications are currently turned off.',
        Theme.of(context).colorScheme.onSurfaceVariant,
        Icons.notifications_paused_outlined,
      ),
      NotificationReadiness.error => (
        'Scheduling error',
        sync.errorMessage ?? 'Unable to schedule prayer notifications.',
        AppColors.error,
        Icons.error_outline,
      ),
    };

    return AppScaffold(
      title: 'Prayer Notifications',
      backgroundAsset: 'assets/images/carved_detail.jpg',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionBanner(
            imageAsset: 'assets/images/carved_detail.jpg',
            title: 'Daily Salah Reminders',
            subtitle: 'Authentic Hadith alerts for all five prayers',
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(statusIcon, color: statusColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Notification Status: $statusTitle',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(statusDesc),
                if (sync.readiness ==
                    NotificationReadiness.permissionRequired) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton(
                        onPressed: () async {
                          await notifSvc.requestPermission();
                          await ctrl.refreshPermissions();
                        },
                        child: const Text('Allow Notifications'),
                      ),
                      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
                        OutlinedButton(
                          onPressed: notifSvc.openNotificationSettings,
                          child: const Text('Open App Settings'),
                        ),
                    ],
                  ),
                ],
                if (!kIsWeb &&
                    defaultTargetPlatform == TargetPlatform.android &&
                    sync.readiness ==
                        NotificationReadiness.exactAlarmRequired) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: alarmSvc.openExactAlarmSettings,
                    child: const Text('Grant Exact Alarm Permission'),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final ok = await notifSvc
                            .sendImmediateTestNotification();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Test notification sent.'
                                  : 'Permission required: please allow notifications first.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                        size: 18,
                      ),
                      label: const Text('Test Notification'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res = await notifSvc
                            .scheduleDelayedTestNotification(delaySeconds: 10);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              res == 'permission_required'
                                  ? 'Permission required: please allow notifications first.'
                                  : 'Background test scheduled for 10 seconds ($res). You can lock the screen or close the app.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.schedule_send_outlined, size: 18),
                      label: const Text('Test Background (10s)'),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final diag = await notifSvc.getDiagnostics(
                          data.prayerSettings,
                        );
                        if (!context.mounted) return;
                        await _showDiagnosticsSheet(
                          context,
                          diag,
                          notifSvc.diagnosticLogs,
                        );
                      },
                      icon: const Icon(Icons.fact_check_outlined, size: 18),
                      label: const Text('Check Notification Setup'),
                    ),
                  ],
                ),
                if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Note: Android channel settings, Force Stop, or strict OEM battery savers can block notifications until the app is opened again.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...PrayerType.values.map((type) {
            final cfg = data.notificationConfigs[type]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        type.displayName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      value: cfg.enabled,
                      onChanged: (v) => ctrl.updateNotificationConfig(
                        cfg.copyWith(enabled: v),
                      ),
                    ),
                    if (cfg.enabled) ...[
                      const Divider(),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Notify at prayer time'),
                        value: cfg.atPrayerTime,
                        onChanged: (v) => ctrl.updateNotificationConfig(
                          cfg.copyWith(atPrayerTime: v),
                        ),
                      ),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Sound'),
                        value: cfg.soundEnabled,
                        onChanged: (v) => ctrl.updateNotificationConfig(
                          cfg.copyWith(soundEnabled: v),
                        ),
                      ),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Vibrate'),
                        value: cfg.vibrate,
                        onChanged: (v) => ctrl.updateNotificationConfig(
                          cfg.copyWith(vibrate: v),
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        initialValue: cfg.preReminderMinutes,
                        decoration: const InputDecoration(
                          labelText: 'Reminder Before Prayer',
                        ),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('Off')),
                          DropdownMenuItem(
                            value: 5,
                            child: Text('5 minutes before'),
                          ),
                          DropdownMenuItem(
                            value: 10,
                            child: Text('10 minutes before'),
                          ),
                          DropdownMenuItem(
                            value: 15,
                            child: Text('15 minutes before'),
                          ),
                          DropdownMenuItem(
                            value: 30,
                            child: Text('30 minutes before'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            ctrl.updateNotificationConfig(
                              cfg.copyWith(preReminderMinutes: v),
                            );
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _DiagRow extends StatelessWidget {
  final String label;
  final String value;
  const _DiagRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

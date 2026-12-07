import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../app/app_config.dart';
import '../../app/theme/app_colors.dart';
import '../../core/providers.dart';
import '../../services/backup_service.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/section_banner.dart';
import '../about/about_screen.dart';
import '../alarm/fajr_alarm_screen.dart';
import '../notifications/notification_settings_screen.dart';
import '../prayer_times/prayer_settings_screen.dart';
import '../profile/profile_screen.dart';
import '../reminders/reminders_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(backupServiceProvider).exportAndShareBackup();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Backup export failed: $e')));
      }
    }
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    try {
      final preview = await ref
          .read(backupServiceProvider)
          .pickAndValidateBackup();
      if (preview == null || !context.mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Restore Backup?'),
          content: Text(
            'Exported: ${DateFormat.yMMMd().add_jm().format(preview.exportedAt.toLocal())}\n'
            'Daily records: ${preview.dailyRecords.length}\n'
            'Fajr records: ${preview.fajrRecords.length}\n'
            'Favourites: ${preview.favouriteReminderIds.length}\n\n'
            'This will replace your current local data and recalculate alarms for your current timezone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        await ref.read(appControllerProvider.notifier).restoreBackup(preview);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Backup restored and alarms rescheduled.'),
            ),
          );
        }
      }
    } on BackupException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Restore failed: $e')));
      }
    }
  }

  Future<void> _confirmAction({
    required BuildContext context,
    required String title,
    required String body,
    required String confirmLabel,
    required Future<void> Function() onConfirm,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (ok == true) {
      await onConfirm();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final ctrl = ref.read(appControllerProvider.notifier);

    return AppScaffold(
      title: 'Settings',
      backgroundAsset: 'assets/images/stone_texture.jpg',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionBanner(
            imageAsset: 'assets/images/stone_texture.jpg',
            title: AppConfig.appName,
            subtitle: AppConfig.attribution,
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Prayer & Location Settings'),
                  subtitle: Text(
                    '${data.prayerSettings.cityName} • ${data.prayerSettings.madhab.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PrayerSettingsScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.alarm_outlined),
                  title: const Text('Fajr Wake-Up Alarm'),
                  subtitle: Text(
                    data.alarmSettings.enabled
                        ? data.alarmSettings.offsetLabel
                        : 'Disabled',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FajrAlarmScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Prayer Notifications'),
                  subtitle: const Text(
                    'Per-prayer sound, vibration & reminders',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationSettingsScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: const Text('Islamic Reminders Library'),
                  subtitle: const Text('Quran, Hadith & favourites'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RemindersScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Appearance
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appearance',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                    ),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  selected: {data.themeMode},
                  onSelectionChanged: (s) => ctrl.setThemeMode(s.first),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Profile & Data
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Local Profile'),
                  subtitle: Text(
                    data.profile.name.isEmpty
                        ? 'Optional local name & notes'
                        : data.profile.name,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text('Export JSON Backup'),
                  subtitle: const Text('Save local settings and Salah records'),
                  onTap: () => _exportBackup(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Restore from JSON Backup'),
                  subtitle: const Text('Validate and import a backup file'),
                  onTap: () => _importBackup(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.delete_sweep_outlined,
                    color: AppColors.warning,
                  ),
                  title: const Text('Clear Salah History'),
                  onTap: () => _confirmAction(
                    context: context,
                    title: 'Clear Salah History?',
                    body:
                        'This will delete all recorded daily prayers and Fajr checklists. Settings will be kept.',
                    confirmLabel: 'Clear History',
                    onConfirm: () async {
                      await ctrl.clearHistory();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Salah history cleared.'),
                          ),
                        );
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.restart_alt,
                    color: AppColors.error,
                  ),
                  title: const Text('Reset Application'),
                  onTap: () => _confirmAction(
                    context: context,
                    title: 'Reset Application?',
                    body:
                        'This will erase all local data, cancel scheduled alarms, and return to first-time setup.',
                    confirmLabel: 'Reset All',
                    onConfirm: ctrl.resetApplication,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // About
          AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About ${AppConfig.appName}'),
              subtitle: const Text(AppConfig.attribution),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const AboutScreen())),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/app_config.dart';
import '../../app/theme/app_colors.dart';
import '../../core/providers.dart';
import '../../models/alarm_settings.dart';
import '../../models/prayer_settings.dart';
import '../../services/location_service.dart';
import '../../shared/widgets/aiya_logo.dart';
import '../../shared/widgets/app_card.dart';
import '../prayer_times/city_picker_sheet.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();
  int _step = 0;
  bool _locating = false;
  String? _locationFeedback;

  static const int _totalSteps = 5;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _next() {
    if (_step < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _back() {
    if (_step > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _useCurrentLocation(PrayerSettings current) async {
    setState(() {
      _locating = true;
      _locationFeedback = null;
    });
    final res = await ref
        .read(locationServiceProvider)
        .acquireCurrentLocation();
    if (!mounted) return;
    setState(() => _locating = false);

    if (res.status == LocationAcquireStatus.success &&
        res.latitude != null &&
        res.longitude != null) {
      final updated = current.copyWith(
        locationMode: 'auto',
        cityName: res.nearestCityName ?? 'Current Location',
        countryName: res.nearestCountry ?? '',
        latitude: res.latitude,
        longitude: res.longitude,
        timezoneId: res.timezoneId ?? current.timezoneId,
      );
      await ref
          .read(appControllerProvider.notifier)
          .updatePrayerSettings(updated);
      setState(() {
        _locationFeedback =
            'Location set: ${updated.cityName} (${updated.latitude.toStringAsFixed(2)}, ${updated.longitude.toStringAsFixed(2)})';
      });
    } else {
      setState(() {
        _locationFeedback = res.errorMessage;
      });
    }
  }

  Future<void> _pickCity(PrayerSettings current) async {
    final city = await CityPickerSheet.show(context);
    if (city == null) return;
    final updated = current.copyWith(
      locationMode: 'manual',
      cityName: city.name,
      countryName: city.country,
      latitude: city.latitude,
      longitude: city.longitude,
      timezoneId: city.timezone,
    );
    await ref
        .read(appControllerProvider.notifier)
        .updatePrayerSettings(updated);
    setState(() {
      _locationFeedback = 'Selected ${city.name}, ${city.country}';
    });
  }

  Future<void> _finishOnboarding() async {
    final name = _nameController.text.trim();
    final ctrl = ref.read(appControllerProvider.notifier);
    if (name.isNotEmpty) {
      final currentProfile = ref
          .read(appControllerProvider)
          .valueOrNull
          ?.profile;
      if (currentProfile != null) {
        await ctrl.updateProfile(currentProfile.copyWith(name: name));
      }
    }
    await ctrl.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(appControllerProvider);
    final data = asyncState.valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  if (_step > 0)
                    IconButton(
                      onPressed: _back,
                      icon: const Icon(Icons.arrow_back),
                    )
                  else
                    const SizedBox(width: 48),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (_step + 1) / _totalSteps,
                        minHeight: 6,
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.champagneGold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_step + 1}/$_totalSteps',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
            ),

            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _step = i),
                children: [
                  _buildWelcomeStep(context),
                  _buildLocationStep(context, data.prayerSettings),
                  _buildCalculationStep(context, data.prayerSettings),
                  _buildPermissionsStep(context, data),
                  _buildAlarmStep(context, data.alarmSettings),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeStep(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                Image.asset(
                  'assets/images/mosque_courtyard.jpg',
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: const AiyaLogo(size: 52),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Assalamu Alaikum',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Welcome to ${AppConfig.appName} — a calm, private, offline-first companion for your daily Salah and Fajr wake-up.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _BulletRow(
                  icon: Icons.lock_outline,
                  text: '100% local & private — no login, no cloud tracking.',
                ),
                SizedBox(height: 8),
                _BulletRow(
                  icon: Icons.wifi_off_outlined,
                  text:
                      'Works offline — prayer times calculated on your device.',
                ),
                SizedBox(height: 8),
                _BulletRow(
                  icon: Icons.alarm_on_outlined,
                  text: 'Dedicated native Fajr alarm & daily Salah tracker.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Your Name (Optional)',
              hintText: 'Used only for your personal greeting',
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _next,
              child: const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationStep(BuildContext context, PrayerSettings settings) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Location',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Accurate prayer times depend on your latitude and longitude. Your coordinates are stored only on this device.',
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.champagneGold,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${settings.cityName}${settings.countryName.isNotEmpty ? ', ${settings.countryName}' : ''}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Timezone: ${settings.timezoneId}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _locating ? null : () => _useCurrentLocation(settings),
              icon: _locating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: Text(
                _locating ? 'Detecting Location...' : 'Use Device Location',
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _pickCity(settings),
              icon: const Icon(Icons.search),
              label: const Text('Select City Manually'),
            ),
          ),
          if (_locationFeedback != null) ...[
            const SizedBox(height: 14),
            AppCard(
              child: Text(
                _locationFeedback!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _next,
              child: const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculationStep(BuildContext context, PrayerSettings settings) {
    final ctrl = ref.read(appControllerProvider.notifier);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Prayer Calculation',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose the calculation authority and Asr juristic method used in your region. You can change this anytime in Settings.',
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<PrayerCalcMethod>(
            initialValue: settings.calculationMethod,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Calculation Method'),
            items: PrayerCalcMethod.values
                .map(
                  (m) => DropdownMenuItem(
                    value: m,
                    child: Text(m.label, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) {
                ctrl.updatePrayerSettings(
                  settings.copyWith(calculationMethod: val),
                );
              }
            },
          ),
          const SizedBox(height: 18),
          Text(
            'Asr Madhab',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          RadioGroup<MadhabPreference>(
            groupValue: settings.madhab,
            onChanged: (val) {
              if (val != null) {
                ctrl.updatePrayerSettings(settings.copyWith(madhab: val));
              }
            },
            child: Column(
              children: MadhabPreference.values
                  .map(
                    (m) => RadioListTile<MadhabPreference>(
                      title: Text(m.label),
                      value: m,
                      contentPadding: EdgeInsets.zero,
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _next,
              child: const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionsStep(BuildContext context, AppDataState data) {
    final alarmSvc = ref.read(alarmServiceProvider);
    final notifSvc = ref.read(notificationServiceProvider);
    final ctrl = ref.read(appControllerProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Permissions & Reliability',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Android restricts background alarms and notifications unless permitted. Grant only what you want — you can skip any step.',
          ),
          const SizedBox(height: 18),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.notifications_active_outlined),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Prayer Notifications',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Icon(
                      data.notificationsPermitted
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: data.notificationsPermitted
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Needed to alert you at prayer times and show the Fajr alarm fallback notification.',
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () async {
                    await notifSvc.requestPermission();
                    await ctrl.refreshPermissions();
                  },
                  child: Text(
                    data.notificationsPermitted
                        ? 'Permission Granted'
                        : 'Allow Notifications',
                  ),
                ),
              ],
            ),
          ),
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.alarm_outlined),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Exact Alarms (Fajr Wake-Up)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Icon(
                        data.alarmPermissions.exactAlarms
                            ? Icons.check_circle
                            : Icons.info_outline,
                        color: data.alarmPermissions.exactAlarms
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Allows the Fajr alarm to fire at the exact scheduled minute even in Doze mode.',
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () async {
                      await alarmSvc.openExactAlarmSettings();
                      await ctrl.refreshPermissions();
                    },
                    child: Text(
                      data.alarmPermissions.exactAlarms
                          ? 'Exact Alarms Allowed'
                          : 'Open Exact Alarm Settings',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.fullscreen),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Full-Screen Alarm Display',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Icon(
                        data.alarmPermissions.fullScreenIntent
                            ? Icons.check_circle
                            : Icons.info_outline,
                        color: data.alarmPermissions.fullScreenIntent
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Allows the Fajr alarm screen to appear over the lock screen. If denied, a high-priority alarm notification is shown instead.',
                  ),
                  if (!data.alarmPermissions.fullScreenIntent) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () async {
                        await alarmSvc.openFullScreenIntentSettings();
                        await ctrl.refreshPermissions();
                      },
                      child: const Text('Open Full-Screen Settings'),
                    ),
                  ],
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 14),
            AppCard(
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'iOS Fajr Reminders',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'On iOS, Fajr wake-up reminders are delivered as time-sensitive local notifications. Please allow notifications above for reliable alerts.',
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _next,
              child: const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmStep(BuildContext context, AlarmSettings alarmSettings) {
    final ctrl = ref.read(appControllerProvider.notifier);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              'assets/images/dawn_sky.jpg',
              height: 140,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Fajr Wake-Up Alarm',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Set how early you want to wake up before Fajr so you have time for Wudu and preparation.',
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Enable Daily Fajr Alarm',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  value: alarmSettings.enabled,
                  onChanged: (v) => ctrl.updateAlarmSettings(
                    alarmSettings.copyWith(enabled: v),
                  ),
                ),
                if (alarmSettings.enabled) ...[
                  const Divider(),
                  DropdownButtonFormField<FajrAlarmMode>(
                    initialValue: alarmSettings.mode,
                    decoration: const InputDecoration(
                      labelText: 'Wake-Up Option',
                    ),
                    items: FajrAlarmMode.values
                        .where((m) => m != FajrAlarmMode.manual)
                        .map(
                          (m) =>
                              DropdownMenuItem(value: m, child: Text(m.label)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        ctrl.updateAlarmSettings(
                          alarmSettings.copyWith(mode: v),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _finishOnboarding,
              child: const Text('Start Using Namaz Reminder'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _BulletRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.champagneGold),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../models/prayer_settings.dart';
import '../../services/location_service.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_scaffold.dart';
import 'city_picker_sheet.dart';

class PrayerSettingsScreen extends ConsumerStatefulWidget {
  const PrayerSettingsScreen({super.key});

  @override
  ConsumerState<PrayerSettingsScreen> createState() =>
      _PrayerSettingsScreenState();
}

class _PrayerSettingsScreenState extends ConsumerState<PrayerSettingsScreen> {
  bool _locating = false;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final settings = data.prayerSettings;
    final ctrl = ref.read(appControllerProvider.notifier);

    return AppScaffold(
      title: 'Prayer & Location Settings',
      backgroundAsset: 'assets/images/city_horizon.jpg',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Location',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${settings.cityName}${settings.countryName.isNotEmpty ? ', ${settings.countryName}' : ''}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                Text(
                  'Lat: ${settings.latitude.toStringAsFixed(4)}, Lon: ${settings.longitude.toStringAsFixed(4)} • ${settings.timezoneId}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final city = await CityPickerSheet.show(context);
                          if (city != null) {
                            await ctrl.updatePrayerSettings(
                              settings.copyWith(
                                locationMode: 'manual',
                                cityName: city.name,
                                countryName: city.country,
                                latitude: city.latitude,
                                longitude: city.longitude,
                                timezoneId: city.timezone,
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.search),
                        label: const Text('Choose City'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _locating
                            ? null
                            : () async {
                                setState(() => _locating = true);
                                final res = await ref
                                    .read(locationServiceProvider)
                                    .acquireCurrentLocation();
                                if (!context.mounted) return;
                                setState(() => _locating = false);
                                if (res.status ==
                                        LocationAcquireStatus.success &&
                                    res.latitude != null &&
                                    res.longitude != null) {
                                  await ctrl.updatePrayerSettings(
                                    settings.copyWith(
                                      locationMode: 'auto',
                                      cityName:
                                          res.nearestCityName ??
                                          'Current Location',
                                      countryName: res.nearestCountry ?? '',
                                      latitude: res.latitude,
                                      longitude: res.longitude,
                                      timezoneId:
                                          res.timezoneId ?? settings.timezoneId,
                                    ),
                                  );
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        res.errorMessage ??
                                            'Location unavailable.',
                                      ),
                                    ),
                                  );
                                }
                              },
                        icon: const Icon(Icons.my_location),
                        label: Text(_locating ? 'Locating...' : 'Use GPS'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Calculation Preferences',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<PrayerCalcMethod>(
                  initialValue: settings.calculationMethod,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Calculation Method',
                  ),
                  items: PrayerCalcMethod.values
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(m.label, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      ctrl.updatePrayerSettings(
                        settings.copyWith(calculationMethod: v),
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<MadhabPreference>(
                  initialValue: settings.madhab,
                  decoration: const InputDecoration(labelText: 'Asr Madhab'),
                  items: MadhabPreference.values
                      .map(
                        (m) => DropdownMenuItem(value: m, child: Text(m.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      ctrl.updatePrayerSettings(settings.copyWith(madhab: v));
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manual Minute Adjustments',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Fine-tune calculated timings by -30 to +30 minutes if your local masjid uses a slight offset.',
                ),
                const SizedBox(height: 10),
                _OffsetStepper(
                  label: 'Fajr',
                  value: settings.fajrOffset,
                  onChanged: (v) => ctrl.updatePrayerSettings(
                    settings.copyWith(fajrOffset: v),
                  ),
                ),
                _OffsetStepper(
                  label: 'Sunrise',
                  value: settings.sunriseOffset,
                  onChanged: (v) => ctrl.updatePrayerSettings(
                    settings.copyWith(sunriseOffset: v),
                  ),
                ),
                _OffsetStepper(
                  label: 'Dhuhr',
                  value: settings.dhuhrOffset,
                  onChanged: (v) => ctrl.updatePrayerSettings(
                    settings.copyWith(dhuhrOffset: v),
                  ),
                ),
                _OffsetStepper(
                  label: 'Asr',
                  value: settings.asrOffset,
                  onChanged: (v) => ctrl.updatePrayerSettings(
                    settings.copyWith(asrOffset: v),
                  ),
                ),
                _OffsetStepper(
                  label: 'Maghrib',
                  value: settings.maghribOffset,
                  onChanged: (v) => ctrl.updatePrayerSettings(
                    settings.copyWith(maghribOffset: v),
                  ),
                ),
                _OffsetStepper(
                  label: 'Isha',
                  value: settings.ishaOffset,
                  onChanged: (v) => ctrl.updatePrayerSettings(
                    settings.copyWith(ishaOffset: v),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OffsetStepper extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  const _OffsetStepper({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value > -30 ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 52,
          child: Text(
            '${value > 0 ? '+' : ''}$value m',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value < 30 ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}

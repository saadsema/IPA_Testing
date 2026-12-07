enum PrayerCalcMethod {
  karachi('karachi', 'University of Islamic Sciences, Karachi'),
  mwl('muslim_world_league', 'Muslim World League'),
  isna('north_america', 'ISNA (North America)'),
  egyptian('egyptian', 'Egyptian General Authority'),
  ummAlQura('umm_al_qura', 'Umm Al-Qura, Makkah'),
  dubai('dubai', 'Dubai'),
  singapore('singapore', 'Singapore (MUIS)'),
  turkey('turkey', 'Diyanet, Turkey'),
  kuwait('kuwait', 'Kuwait'),
  qatar('qatar', 'Qatar');

  final String key;
  final String label;

  const PrayerCalcMethod(this.key, this.label);

  static PrayerCalcMethod fromKey(String key) {
    return PrayerCalcMethod.values.firstWhere(
      (m) => m.key == key,
      orElse: () => PrayerCalcMethod.karachi,
    );
  }
}

enum MadhabPreference {
  hanafi('hanafi', 'Hanafi (Later Asr)'),
  shafi('shafi', 'Shafi / Standard (Earlier Asr)');

  final String key;
  final String label;

  const MadhabPreference(this.key, this.label);

  static MadhabPreference fromKey(String key) {
    return MadhabPreference.values.firstWhere(
      (m) => m.key == key,
      orElse: () => MadhabPreference.hanafi,
    );
  }
}

class PrayerSettings {
  final int id;
  final String locationMode; // 'auto' or 'manual'
  final String cityName;
  final String countryName;
  final double latitude;
  final double longitude;
  final String timezoneId;
  final PrayerCalcMethod calculationMethod;
  final MadhabPreference madhab;
  final int fajrOffset;
  final int sunriseOffset;
  final int dhuhrOffset;
  final int asrOffset;
  final int maghribOffset;
  final int ishaOffset;

  const PrayerSettings({
    this.id = 1,
    required this.locationMode,
    required this.cityName,
    required this.countryName,
    required this.latitude,
    required this.longitude,
    required this.timezoneId,
    required this.calculationMethod,
    required this.madhab,
    this.fajrOffset = 0,
    this.sunriseOffset = 0,
    this.dhuhrOffset = 0,
    this.asrOffset = 0,
    this.maghribOffset = 0,
    this.ishaOffset = 0,
  });

  factory PrayerSettings.defaults() {
    return const PrayerSettings(
      id: 1,
      locationMode: 'manual',
      cityName: 'Surat',
      countryName: 'India',
      latitude: 21.1702,
      longitude: 72.8311,
      timezoneId: 'Asia/Kolkata',
      calculationMethod: PrayerCalcMethod.karachi,
      madhab: MadhabPreference.hanafi,
    );
  }

  PrayerSettings copyWith({
    String? locationMode,
    String? cityName,
    String? countryName,
    double? latitude,
    double? longitude,
    String? timezoneId,
    PrayerCalcMethod? calculationMethod,
    MadhabPreference? madhab,
    int? fajrOffset,
    int? sunriseOffset,
    int? dhuhrOffset,
    int? asrOffset,
    int? maghribOffset,
    int? ishaOffset,
  }) {
    return PrayerSettings(
      id: id,
      locationMode: locationMode ?? this.locationMode,
      cityName: cityName ?? this.cityName,
      countryName: countryName ?? this.countryName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timezoneId: timezoneId ?? this.timezoneId,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      madhab: madhab ?? this.madhab,
      fajrOffset: fajrOffset ?? this.fajrOffset,
      sunriseOffset: sunriseOffset ?? this.sunriseOffset,
      dhuhrOffset: dhuhrOffset ?? this.dhuhrOffset,
      asrOffset: asrOffset ?? this.asrOffset,
      maghribOffset: maghribOffset ?? this.maghribOffset,
      ishaOffset: ishaOffset ?? this.ishaOffset,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'location_mode': locationMode,
    'city_name': cityName,
    'country_name': countryName,
    'latitude': latitude,
    'longitude': longitude,
    'timezone_id': timezoneId,
    'calculation_method': calculationMethod.key,
    'madhab': madhab.key,
    'fajr_offset': fajrOffset,
    'sunrise_offset': sunriseOffset,
    'dhuhr_offset': dhuhrOffset,
    'asr_offset': asrOffset,
    'maghrib_offset': maghribOffset,
    'isha_offset': ishaOffset,
  };

  factory PrayerSettings.fromMap(Map<String, dynamic> map) {
    return PrayerSettings(
      id: (map['id'] as int?) ?? 1,
      locationMode: (map['location_mode'] as String?) ?? 'manual',
      cityName: (map['city_name'] as String?) ?? 'Surat',
      countryName: (map['country_name'] as String?) ?? 'India',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 21.1702,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 72.8311,
      timezoneId: (map['timezone_id'] as String?) ?? 'Asia/Kolkata',
      calculationMethod: PrayerCalcMethod.fromKey(
        (map['calculation_method'] as String?) ?? 'karachi',
      ),
      madhab: MadhabPreference.fromKey((map['madhab'] as String?) ?? 'hanafi'),
      fajrOffset: (map['fajr_offset'] as int?) ?? 0,
      sunriseOffset: (map['sunrise_offset'] as int?) ?? 0,
      dhuhrOffset: (map['dhuhr_offset'] as int?) ?? 0,
      asrOffset: (map['asr_offset'] as int?) ?? 0,
      maghribOffset: (map['maghrib_offset'] as int?) ?? 0,
      ishaOffset: (map['isha_offset'] as int?) ?? 0,
    );
  }
}

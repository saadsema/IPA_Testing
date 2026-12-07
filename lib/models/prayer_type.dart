/// The five daily obligatory prayers.
enum PrayerType {
  fajr('fajr', 'Fajr'),
  dhuhr('dhuhr', 'Dhuhr'),
  asr('asr', 'Asr'),
  maghrib('maghrib', 'Maghrib'),
  isha('isha', 'Isha');

  final String key;
  final String displayName;

  const PrayerType(this.key, this.displayName);

  static PrayerType fromKey(String key) {
    return PrayerType.values.firstWhere(
      (e) => e.key == key,
      orElse: () => PrayerType.fajr,
    );
  }
}

import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/prayer_hadith.dart';
import '../models/prayer_type.dart';

/// Loads verified local Hadith narrations and rotates them deterministically per prayer & day.
class HadithService {
  List<PrayerHadith>? _cached;

  Future<List<PrayerHadith>> loadAll() async {
    if (_cached != null) return _cached!;
    final raw = await rootBundle.loadString('assets/data/prayer_hadiths.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _cached = list
        .map((e) => PrayerHadith.fromJson(e as Map<String, dynamic>))
        .toList();
    return _cached!;
  }

  Future<List<PrayerHadith>> forPrayer(PrayerType prayer) async {
    final all = await loadAll();
    return all.where((h) => h.prayer == prayer).toList();
  }

  /// Deterministic daily rotation so consecutive days show different verified narrations.
  Future<PrayerHadith?> selectForPrayerAndDate(
    PrayerType prayer,
    DateTime date,
  ) async {
    final list = await forPrayer(prayer);
    if (list.isEmpty) return null;
    final dayIndex = date.difference(DateTime(date.year, 1, 1)).inDays;
    return list[dayIndex % list.length];
  }

  Future<PrayerHadith?> findById(String id) async {
    final all = await loadAll();
    for (final h in all) {
      if (h.id == id) return h;
    }
    return null;
  }
}

import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/islamic_reminder.dart';

/// Loads bundled offline Quran, Hadith, and Motivational reminders.
class ReminderService {
  List<IslamicReminder>? _cached;

  Future<List<IslamicReminder>> loadAll() async {
    if (_cached != null) return _cached!;
    final raw = await rootBundle.loadString('assets/data/reminders.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _cached = list
        .map((e) => IslamicReminder.fromJson(e as Map<String, dynamic>))
        .toList();
    return _cached!;
  }

  Future<IslamicReminder?> getDailyReminder(DateTime date) async {
    final all = await loadAll();
    if (all.isEmpty) return null;
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays;
    return all[dayOfYear % all.length];
  }
}

import 'prayer_type.dart';

class DailyPrayerRecord {
  final String date; // YYYY-MM-DD
  final bool fajrCompleted;
  final DateTime? fajrCompletedAt;
  final bool dhuhrCompleted;
  final DateTime? dhuhrCompletedAt;
  final bool asrCompleted;
  final DateTime? asrCompletedAt;
  final bool maghribCompleted;
  final DateTime? maghribCompletedAt;
  final bool ishaCompleted;
  final DateTime? ishaCompletedAt;

  const DailyPrayerRecord({
    required this.date,
    this.fajrCompleted = false,
    this.fajrCompletedAt,
    this.dhuhrCompleted = false,
    this.dhuhrCompletedAt,
    this.asrCompleted = false,
    this.asrCompletedAt,
    this.maghribCompleted = false,
    this.maghribCompletedAt,
    this.ishaCompleted = false,
    this.ishaCompletedAt,
  });

  int get completedCount {
    int count = 0;
    if (fajrCompleted) count++;
    if (dhuhrCompleted) count++;
    if (asrCompleted) count++;
    if (maghribCompleted) count++;
    if (ishaCompleted) count++;
    return count;
  }

  bool get isComplete => completedCount == 5;

  bool isPrayerCompleted(PrayerType type) {
    switch (type) {
      case PrayerType.fajr:
        return fajrCompleted;
      case PrayerType.dhuhr:
        return dhuhrCompleted;
      case PrayerType.asr:
        return asrCompleted;
      case PrayerType.maghrib:
        return maghribCompleted;
      case PrayerType.isha:
        return ishaCompleted;
    }
  }

  DateTime? completedAtFor(PrayerType type) {
    switch (type) {
      case PrayerType.fajr:
        return fajrCompletedAt;
      case PrayerType.dhuhr:
        return dhuhrCompletedAt;
      case PrayerType.asr:
        return asrCompletedAt;
      case PrayerType.maghrib:
        return maghribCompletedAt;
      case PrayerType.isha:
        return ishaCompletedAt;
    }
  }

  DailyPrayerRecord withPrayerStatus(PrayerType type, bool completed) {
    final now = completed ? DateTime.now() : null;
    return DailyPrayerRecord(
      date: date,
      fajrCompleted: type == PrayerType.fajr ? completed : fajrCompleted,
      fajrCompletedAt: type == PrayerType.fajr ? now : fajrCompletedAt,
      dhuhrCompleted: type == PrayerType.dhuhr ? completed : dhuhrCompleted,
      dhuhrCompletedAt: type == PrayerType.dhuhr ? now : dhuhrCompletedAt,
      asrCompleted: type == PrayerType.asr ? completed : asrCompleted,
      asrCompletedAt: type == PrayerType.asr ? now : asrCompletedAt,
      maghribCompleted: type == PrayerType.maghrib
          ? completed
          : maghribCompleted,
      maghribCompletedAt: type == PrayerType.maghrib ? now : maghribCompletedAt,
      ishaCompleted: type == PrayerType.isha ? completed : ishaCompleted,
      ishaCompletedAt: type == PrayerType.isha ? now : ishaCompletedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'date': date,
    'fajr_completed': fajrCompleted ? 1 : 0,
    'fajr_completed_at': fajrCompletedAt?.toIso8601String(),
    'dhuhr_completed': dhuhrCompleted ? 1 : 0,
    'dhuhr_completed_at': dhuhrCompletedAt?.toIso8601String(),
    'asr_completed': asrCompleted ? 1 : 0,
    'asr_completed_at': asrCompletedAt?.toIso8601String(),
    'maghrib_completed': maghribCompleted ? 1 : 0,
    'maghrib_completed_at': maghribCompletedAt?.toIso8601String(),
    'isha_completed': ishaCompleted ? 1 : 0,
    'isha_completed_at': ishaCompletedAt?.toIso8601String(),
  };

  factory DailyPrayerRecord.fromMap(Map<String, dynamic> map) {
    DateTime? parseOpt(dynamic v) =>
        v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;

    return DailyPrayerRecord(
      date: map['date'] as String,
      fajrCompleted: ((map['fajr_completed'] as int?) ?? 0) == 1,
      fajrCompletedAt: parseOpt(map['fajr_completed_at']),
      dhuhrCompleted: ((map['dhuhr_completed'] as int?) ?? 0) == 1,
      dhuhrCompletedAt: parseOpt(map['dhuhr_completed_at']),
      asrCompleted: ((map['asr_completed'] as int?) ?? 0) == 1,
      asrCompletedAt: parseOpt(map['asr_completed_at']),
      maghribCompleted: ((map['maghrib_completed'] as int?) ?? 0) == 1,
      maghribCompletedAt: parseOpt(map['maghrib_completed_at']),
      ishaCompleted: ((map['isha_completed'] as int?) ?? 0) == 1,
      ishaCompletedAt: parseOpt(map['isha_completed_at']),
    );
  }
}

class FajrRecord {
  final String date; // YYYY-MM-DD
  final bool wokeUp;
  final bool wuduCompleted;
  final bool mosqueAttended;
  final bool salahCompleted;
  final DateTime updatedAt;

  const FajrRecord({
    required this.date,
    this.wokeUp = false,
    this.wuduCompleted = false,
    this.mosqueAttended = false,
    this.salahCompleted = false,
    required this.updatedAt,
  });

  factory FajrRecord.empty(String date) =>
      FajrRecord(date: date, updatedAt: DateTime.now());

  FajrRecord copyWith({
    bool? wokeUp,
    bool? wuduCompleted,
    bool? mosqueAttended,
    bool? salahCompleted,
    DateTime? updatedAt,
  }) {
    return FajrRecord(
      date: date,
      wokeUp: wokeUp ?? this.wokeUp,
      wuduCompleted: wuduCompleted ?? this.wuduCompleted,
      mosqueAttended: mosqueAttended ?? this.mosqueAttended,
      salahCompleted: salahCompleted ?? this.salahCompleted,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'date': date,
    'woke_up': wokeUp ? 1 : 0,
    'wudu_completed': wuduCompleted ? 1 : 0,
    'mosque_attended': mosqueAttended ? 1 : 0,
    'salah_completed': salahCompleted ? 1 : 0,
    'updated_at': updatedAt.toIso8601String(),
  };

  factory FajrRecord.fromMap(Map<String, dynamic> map) {
    return FajrRecord(
      date: map['date'] as String,
      wokeUp: ((map['woke_up'] as int?) ?? 0) == 1,
      wuduCompleted: ((map['wudu_completed'] as int?) ?? 0) == 1,
      mosqueAttended: ((map['mosque_attended'] as int?) ?? 0) == 1,
      salahCompleted: ((map['salah_completed'] as int?) ?? 0) == 1,
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

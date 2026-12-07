import 'prayer_type.dart';

class PrayerHadith {
  final String id;
  final PrayerType prayer;
  final String scopeLabel;
  final String arabic;
  final String english;
  final String? romanUrdu;
  final String narrator;
  final String collection;
  final String reference;
  final String authenticity;

  const PrayerHadith({
    required this.id,
    required this.prayer,
    required this.scopeLabel,
    required this.arabic,
    required this.english,
    this.romanUrdu,
    required this.narrator,
    required this.collection,
    required this.reference,
    required this.authenticity,
  });

  factory PrayerHadith.fromJson(Map<String, dynamic> json) {
    return PrayerHadith(
      id: json['id'] as String,
      prayer: PrayerType.fromKey(json['prayer'] as String),
      scopeLabel: json['scopeLabel'] as String,
      arabic: json['arabic'] as String,
      english: json['english'] as String,
      romanUrdu: json['romanUrdu'] as String?,
      narrator: json['narrator'] as String,
      collection: json['collection'] as String,
      reference: json['reference'] as String,
      authenticity: json['authenticity'] as String,
    );
  }
}

class IslamicReminder {
  final String id;
  final String category; // 'quran', 'hadith', 'motivational'
  final String title;
  final String? arabic;
  final String english;
  final String? romanUrdu;
  final String reference;
  final bool isFavourite;

  const IslamicReminder({
    required this.id,
    required this.category,
    required this.title,
    this.arabic,
    required this.english,
    this.romanUrdu,
    required this.reference,
    this.isFavourite = false,
  });

  IslamicReminder copyWith({bool? isFavourite}) {
    return IslamicReminder(
      id: id,
      category: category,
      title: title,
      arabic: arabic,
      english: english,
      romanUrdu: romanUrdu,
      reference: reference,
      isFavourite: isFavourite ?? this.isFavourite,
    );
  }

  factory IslamicReminder.fromJson(Map<String, dynamic> json) {
    return IslamicReminder(
      id: json['id'] as String,
      category: json['category'] as String,
      title: json['title'] as String,
      arabic: json['arabic'] as String?,
      english: json['english'] as String,
      romanUrdu: json['romanUrdu'] as String?,
      reference: json['reference'] as String,
    );
  }
}

class CityLocation {
  final String name;
  final String? state;
  final String country;
  final double latitude;
  final double longitude;
  final String timezone;

  const CityLocation({
    required this.name,
    this.state,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.timezone,
  });

  String get regionSubtitle {
    final parts = <String>[
      if (state != null && state!.trim().isNotEmpty) state!.trim(),
      if (country.trim().isNotEmpty) country.trim(),
    ];
    return parts.join(', ');
  }

  factory CityLocation.fromJson(Map<String, dynamic> json) {
    return CityLocation(
      name: json['name'] as String,
      state: json['state'] as String?,
      country: json['country'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timezone: json['timezone'] as String,
    );
  }
}

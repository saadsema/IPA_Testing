class UserProfile {
  final int id;
  final String name;
  final String? aboutMe;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserProfile({
    this.id = 1,
    required this.name,
    this.aboutMe,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserProfile.empty() {
    final now = DateTime.now();
    return UserProfile(
      id: 1,
      name: '',
      aboutMe: null,
      createdAt: now,
      updatedAt: now,
    );
  }

  UserProfile copyWith({
    String? name,
    String? aboutMe,
    bool clearAboutMe = false,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      aboutMe: clearAboutMe ? null : (aboutMe ?? this.aboutMe),
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'about_me': aboutMe,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: (map['id'] as int?) ?? 1,
      name: (map['name'] as String?) ?? '',
      aboutMe: map['about_me'] as String?,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

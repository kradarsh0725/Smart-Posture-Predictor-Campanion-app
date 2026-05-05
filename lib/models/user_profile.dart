/// UserProfile Model
/// Stores personalization data for the app user.
/// Persisted in SharedPreferences for permanent device-level storage.

/// Holds all user profile information.
/// 
/// Fields are optional except [name] which defaults to empty string.
/// Stored as individual SharedPreferences keys for simplicity.
class UserProfile {
  /// User's display name
  final String name;

  /// User's age (optional)
  final int? age;

  /// User's phone number (optional)
  final String? phone;

  /// Path to locally selected profile photo
  final String? photoPath;

  const UserProfile({
    this.name = '',
    this.age,
    this.phone,
    this.photoPath,
  });

  /// Returns initials (up to 2 chars) for the avatar fallback.
  String get initials {
    if (name.trim().isEmpty) return 'PC';
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length == 1) return words[0].substring(0, words[0].length.clamp(1, 2)).toUpperCase();
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  /// Creates a copy of this profile with optional overrides.
  UserProfile copyWith({
    String? name,
    int? age,
    String? phone,
    String? photoPath,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      phone: phone ?? this.phone,
      photoPath: photoPath ?? this.photoPath,
    );
  }
}

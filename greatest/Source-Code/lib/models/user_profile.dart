/// Offline local profile storing editable household and personal details.
class UserProfile {
  const UserProfile({
    this.displayName = 'RainWater Planner',
    this.householdName = '',
    this.location = '',
    this.householdSize = 4,
    this.dailyTargetLiters = 135,
    this.bio = '',
  });

  final String displayName;
  final String householdName;
  final String location;
  final int householdSize;
  final double dailyTargetLiters;
  final String bio;

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'RW';
    }
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? displayName,
    String? householdName,
    String? location,
    int? householdSize,
    double? dailyTargetLiters,
    String? bio,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      householdName: householdName ?? this.householdName,
      location: location ?? this.location,
      householdSize: householdSize ?? this.householdSize,
      dailyTargetLiters: dailyTargetLiters ?? this.dailyTargetLiters,
      bio: bio ?? this.bio,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'displayName': displayName,
      'householdName': householdName,
      'location': location,
      'householdSize': householdSize,
      'dailyTargetLiters': dailyTargetLiters,
      'bio': bio,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawName = json['displayName'];
    final rawSize = (json['householdSize'] as num?)?.toInt();
    final rawTarget = (json['dailyTargetLiters'] as num?)?.toDouble();

    return UserProfile(
      displayName: (rawName is String && rawName.trim().isNotEmpty)
          ? rawName.trim()
          : 'RainWater Planner',
      householdName: (json['householdName'] as String?) ?? '',
      location: (json['location'] as String?) ?? '',
      householdSize: (rawSize != null && rawSize > 0) ? rawSize : 4,
      dailyTargetLiters:
          (rawTarget != null && rawTarget > 0) ? rawTarget : 135,
      bio: (json['bio'] as String?) ?? '',
    );
  }
}

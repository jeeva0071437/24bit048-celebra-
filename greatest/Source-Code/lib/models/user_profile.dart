/// Offline local profile storing editable personal and celebration details.
class UserProfile {
  const UserProfile({
    this.displayName = 'Celebra Host',
    this.familyGroup = '',
    this.location = '',
    this.defaultLeadDays = 3,
    this.bio = '',
  });

  final String displayName;
  final String familyGroup;
  final String location;
  final int defaultLeadDays;
  final String bio;

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'CH';
    }
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? displayName,
    String? familyGroup,
    String? location,
    int? defaultLeadDays,
    String? bio,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      familyGroup: familyGroup ?? this.familyGroup,
      location: location ?? this.location,
      defaultLeadDays: defaultLeadDays ?? this.defaultLeadDays,
      bio: bio ?? this.bio,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'displayName': displayName,
      'familyGroup': familyGroup,
      'location': location,
      'defaultLeadDays': defaultLeadDays,
      'bio': bio,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawName = json['displayName'];
    final rawLead = (json['defaultLeadDays'] as num?)?.toInt();

    return UserProfile(
      displayName: (rawName is String && rawName.trim().isNotEmpty)
          ? rawName.trim()
          : 'Celebra Host',
      familyGroup: (json['familyGroup'] as String?) ?? '',
      location: (json['location'] as String?) ?? '',
      defaultLeadDays: (rawLead != null && rawLead > 0) ? rawLead : 3,
      bio: (json['bio'] as String?) ?? '',
    );
  }
}

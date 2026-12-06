class DiscoverFilters {
  final String? gender;
  final String? country;
  final bool onlineNow;      // VIP: show only "Available to Chat" users
  final bool verifiedOnly;   // VIP: show only VIP-verified users
  final String? interestTag; // VIP: filter by interest tag

  const DiscoverFilters({
    this.gender,
    this.country,
    this.onlineNow = false,
    this.verifiedOnly = false,
    this.interestTag,
  });

  bool get isActive =>
      gender != null ||
      country != null ||
      onlineNow ||
      verifiedOnly ||
      interestTag != null;

  bool get hasVipFilter => onlineNow || verifiedOnly || interestTag != null;

  DiscoverFilters copyWith({
    Object? gender = _sentinel,
    Object? country = _sentinel,
    bool? onlineNow,
    bool? verifiedOnly,
    Object? interestTag = _sentinel,
  }) {
    return DiscoverFilters(
      gender: gender == _sentinel ? this.gender : gender as String?,
      country: country == _sentinel ? this.country : country as String?,
      onlineNow: onlineNow ?? this.onlineNow,
      verifiedOnly: verifiedOnly ?? this.verifiedOnly,
      interestTag:
          interestTag == _sentinel ? this.interestTag : interestTag as String?,
    );
  }
}

const _sentinel = Object();

class DiscoverFilters {
  final String? gender;   // 'Male' | 'Female' | null = any
  final String? country;  // exact country name | null = any

  const DiscoverFilters({this.gender, this.country});

  bool get isActive => gender != null || country != null;

  DiscoverFilters copyWith({Object? gender = _sentinel, Object? country = _sentinel}) {
    return DiscoverFilters(
      gender: gender == _sentinel ? this.gender : gender as String?,
      country: country == _sentinel ? this.country : country as String?,
    );
  }
}

const _sentinel = Object();

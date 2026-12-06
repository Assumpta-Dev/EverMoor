import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String photoUrl;
  final String bio;
  final int? age;
  final String occupation;
  final String sex;
  final String city;
  final String country;
  final String zip;
  final String hobby;
  final String habit;
  final String status;
  final int likesCount;
  final int followersCount;
  final int followingCount;
  final DateTime? createdAt;
  final DateTime? lastSeenLikesAt;
  final DateTime? lastSeenFollowersAt;
  final bool isAdmin;
  final DateTime? lastLoginAt;
  final bool isActive;
  // VIP / monetization fields
  final bool isVip;
  final DateTime? vipExpiresAt;
  final bool isAvailableToChat;
  final DateTime? availableUntil;
  final List<String> interestTags;
  final bool isBoosted;
  final DateTime? boostExpiresAt;

  const AppUser({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.email,
    this.photoUrl = '',
    this.bio = '',
    this.age,
    this.occupation = '',
    this.sex = '',
    this.city = '',
    this.country = '',
    this.zip = '',
    this.hobby = '',
    this.habit = '',
    this.status = '',
    this.likesCount = 0,
    this.followersCount = 0,
    this.followingCount = 0,
    this.createdAt,
    this.lastSeenLikesAt,
    this.lastSeenFollowersAt,
    this.isAdmin = false,
    this.lastLoginAt,
    this.isActive = true,
    this.isVip = false,
    this.vipExpiresAt,
    this.isAvailableToChat = false,
    this.availableUntil,
    this.interestTags = const [],
    this.isBoosted = false,
    this.boostExpiresAt,
  });

  String get fullName => '$firstName $lastName'.trim();

  bool get isVipActive =>
      isVip && (vipExpiresAt == null || vipExpiresAt!.isAfter(DateTime.now()));

  bool get isAvailableNow =>
      isAvailableToChat &&
      (availableUntil == null || availableUntil!.isAfter(DateTime.now()));

  bool get isBoostedNow =>
      isBoosted &&
      (boostExpiresAt == null || boostExpiresAt!.isAfter(DateTime.now()));

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      firstName: map['firstName'] ?? '',
      lastName: map['lastName'] ?? '',
      username: map['username'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      bio: map['bio'] ?? '',
      age: map['age'],
      occupation: map['occupation'] ?? '',
      sex: map['sex'] ?? '',
      city: map['city'] ?? '',
      country: map['country'] ?? '',
      zip: map['zip'] ?? '',
      hobby: map['hobby'] ?? '',
      habit: map['habit'] ?? '',
      status: map['status'] ?? '',
      likesCount: map['likesCount'] ?? 0,
      followersCount: map['followersCount'] ?? 0,
      followingCount: map['followingCount'] ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      lastSeenLikesAt: (map['lastSeenLikesAt'] as Timestamp?)?.toDate(),
      lastSeenFollowersAt: (map['lastSeenFollowersAt'] as Timestamp?)?.toDate(),
      isAdmin: map['isAdmin'] ?? false,
      lastLoginAt: (map['lastLoginAt'] as Timestamp?)?.toDate(),
      isActive: map['isActive'] ?? true,
      isVip: map['isVip'] ?? false,
      vipExpiresAt: (map['vipExpiresAt'] as Timestamp?)?.toDate(),
      isAvailableToChat: map['isAvailableToChat'] ?? false,
      availableUntil: (map['availableUntil'] as Timestamp?)?.toDate(),
      interestTags: List<String>.from(map['interestTags'] ?? []),
      isBoosted: map['isBoosted'] ?? false,
      boostExpiresAt: (map['boostExpiresAt'] as Timestamp?)?.toDate(),
    );
  }

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return AppUser.fromMap(doc.id, doc.data() ?? {});
  }

  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'username': username,
      'email': email,
      'photoUrl': photoUrl,
      'bio': bio,
      'age': age,
      'occupation': occupation,
      'sex': sex,
      'city': city,
      'country': country,
      'zip': zip,
      'hobby': hobby,
      'habit': habit,
      'status': status,
      'likesCount': likesCount,
      'followersCount': followersCount,
      'followingCount': followingCount,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      if (isAdmin) 'isAdmin': isAdmin,
      if (lastLoginAt != null) 'lastLoginAt': Timestamp.fromDate(lastLoginAt!),
      if (!isActive) 'isActive': isActive,
      if (isVip) 'isVip': isVip,
      if (vipExpiresAt != null) 'vipExpiresAt': Timestamp.fromDate(vipExpiresAt!),
      'isAvailableToChat': isAvailableToChat,
      if (availableUntil != null) 'availableUntil': Timestamp.fromDate(availableUntil!),
      'interestTags': interestTags,
      if (isBoosted) 'isBoosted': isBoosted,
      if (boostExpiresAt != null) 'boostExpiresAt': Timestamp.fromDate(boostExpiresAt!),
    };
  }

  AppUser copyWith({
    String? firstName,
    String? lastName,
    String? username,
    String? photoUrl,
    String? bio,
    int? age,
    String? occupation,
    String? sex,
    String? city,
    String? country,
    String? zip,
    String? hobby,
    String? habit,
    String? status,
    bool? isVip,
    DateTime? vipExpiresAt,
    bool? isAvailableToChat,
    DateTime? availableUntil,
    List<String>? interestTags,
    bool? isBoosted,
    DateTime? boostExpiresAt,
  }) {
    return AppUser(
      uid: uid,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      username: username ?? this.username,
      email: email,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      age: age ?? this.age,
      occupation: occupation ?? this.occupation,
      sex: sex ?? this.sex,
      city: city ?? this.city,
      country: country ?? this.country,
      zip: zip ?? this.zip,
      hobby: hobby ?? this.hobby,
      habit: habit ?? this.habit,
      status: status ?? this.status,
      likesCount: likesCount,
      followersCount: followersCount,
      followingCount: followingCount,
      createdAt: createdAt,
      isAdmin: isAdmin,
      lastLoginAt: lastLoginAt,
      isActive: isActive,
      isVip: isVip ?? this.isVip,
      vipExpiresAt: vipExpiresAt ?? this.vipExpiresAt,
      isAvailableToChat: isAvailableToChat ?? this.isAvailableToChat,
      availableUntil: availableUntil ?? this.availableUntil,
      interestTags: interestTags ?? this.interestTags,
      isBoosted: isBoosted ?? this.isBoosted,
      boostExpiresAt: boostExpiresAt ?? this.boostExpiresAt,
    );
  }
}

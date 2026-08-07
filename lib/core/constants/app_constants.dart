/// App-wide configuration.
class AppConfig {
  AppConfig._();

  /// The email of the application administrator. This account is recognized
  /// as admin both in the server-side Firestore rules (authoritative) and by
  /// the client for routing to the admin dashboard.
  static const String adminEmail = 'assumptaumarii@gmail.com';

  /// Number of days without a login after which a user is considered
  /// "inactive".
  static const int inactiveAfterDays = 30;
}

/// Firestore collection & subcollection names, centralized so a rename
/// only ever happens in one place.
class FirestoreCollections {
  FirestoreCollections._();

  static const String users = 'users';
  static const String chats = 'chats';
  static const String messages = 'messages';
  static const String likes =
      'likes'; // sub-collection under users/{uid} — who I liked
  static const String likedBy =
      'likedBy'; // sub-collection under users/{uid} — who liked me
  static const String followers =
      'followers'; // sub-collection under users/{uid}
  static const String following =
      'following'; // sub-collection under users/{uid}
  static const String friends = 'friends'; // sub-collection under users/{uid}
  static const String deletedUsers =
      'deletedUsers'; // {uid} -> marker for accounts the admin deleted
  static const String admins =
      'admins'; // {uid} -> admin designation (server-side authority)
}

/// Dropdown option lists, ported straight from Profile.html.
class ProfileOptions {
  ProfileOptions._();

  static const List<String> sex = ['Male', 'Female'];

  static const List<String> hobbies = [
    'Travelling',
    'Cooking',
    'Reading',
    'Gaming',
    'Sports',
    'Music',
    'Art',
    'Photography',
    'Writing',
    'Gardening',
    'Crafting',
    'Fitness',
    'Volunteering',
    'None',
  ];

  static const List<String> habits = [
    'Smoking',
    'Drinking',
    'Smoking and Drinking',
    'None',
  ];

  static const List<String> statuses = [
    'Single',
    'Married',
    'Divorced',
    'Widowed',
    'Separated',
    'In a relationship',
  ];
}

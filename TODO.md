# Admin Dashboard Implementation Steps

## Backend-integrated admin (Firestore-based, no hardcoding, Spark plan)

1. [x] Remove hardcoded admin email from the client (`app_constants.dart`, `auth_service.dart`).
2. [x] Add `admins/{uid}` collection constant to `app_constants.dart`.
3. [x] Client reads admin status from Firestore `admins/{uid}` (not from user profile).
4. [x] Update `auth_provider.dart` to watch admin status from Firestore.
5. [x] Update Firestore rules so `isAdmin()` checks `admins/{auth.uid}` (server-side), and only admins can delete users / write to `deletedUsers`.
6. [x] Keep `isAdmin` on the user profile for display only (never trusted for authorization).
7. [x] Ensure regular (non-admin) user login is unaffected.
8. [x] Verify `flutter analyze` passes — **No issues found**.

## Deployment steps remaining (user actions)

- [ ] Create the admin document in Firestore: `admins/<admin-uid>` = `{ email: "assumptaumarii@gmail.com" }` (one-time).
- [ ] `firebase deploy --only firestore:rules`
- [ ] Deploy the Flutter web app to Netlify (`git push` triggers `build.sh`).

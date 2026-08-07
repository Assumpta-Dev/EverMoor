import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/app_user.dart';

/// Whether [email] matches the configured application administrator.
bool isAdminEmail(String? email) {
  return email != null &&
      email.trim().toLowerCase() == AppConfig.adminEmail.toLowerCase();
}

/// Wraps FirebaseAuth. This is the "Signin.html / Signup.html" logic,
/// re-implemented with real authentication instead of localStorage.
///
/// Admin status is NOT decided by the client. It is stored server-side in the
/// `admins/{uid}` collection (see firestore.rules) so a regular user can never
/// promote themselves. The `isAdmin` field on a user profile is display-only
/// and is never trusted for authorization.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  /// Emits whenever the auth state changes (login/logout) — used by the
  /// AuthGate widget to decide whether to show the sign-in flow or the app.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Signup.html -> creates the Firebase Auth account, then writes the
  /// matching profile document to Firestore at users/{uid}.
  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final uid = credential.user!.uid;
    final username = email.trim().split('@').first;

    final newUser = AppUser(
      uid: uid,
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      username: username,
      email: email.trim(),
    );

    await _db
        .collection(FirestoreCollections.users)
        .doc(uid)
        .set(newUser.toMap());
  }

  /// Signin.html -> straightforward email/password sign in.
  Future<void> signIn({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = credential.user!.uid;

    // If an admin previously deleted this account, block the sign-in:
    // immediately sign them back out and throw a clear error.
    final deletedDoc = await _db
        .collection(FirestoreCollections.deletedUsers)
        .doc(uid)
        .get();
    if (deletedDoc.exists) {
      await _auth.signOut();
      throw FirebaseAuthException(
        code: 'account-disabled',
        message: 'This account has been deleted and can no longer be used.',
      );
    }
  }

  /// Emits whether the user is an admin. Admin status is the presence of a
  /// `admins/{uid}` document in Firestore OR the configured admin email —
  /// mirroring the server-side rules' `isAdmin()` so routing stays consistent
  /// with what the backend actually authorizes.
  Stream<bool> watchAdmin(String uid, {String? email}) {
    return _db
        .collection(FirestoreCollections.admins)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists || isAdminEmail(email));
  }

  /// Ensures the signed-in user has a Firestore profile document. Creates it
  /// if it does not exist (e.g. the account was created in the Firebase
  /// console rather than via the app), and records the last login time.
  Future<void> ensureProfileExists(String uid, String email) async {
    final docRef = _db.collection(FirestoreCollections.users).doc(uid);
    final doc = await docRef.get();
    if (!doc.exists) {
      final username = email.trim().split('@').first;
      final newUser = AppUser(
        uid: uid,
        firstName: '',
        lastName: '',
        username: username,
        email: email.trim(),
      );
      await docRef.set(newUser.toMap());
    } else {
      await docRef.update({'lastLoginAt': FieldValue.serverTimestamp()});
    }
  }

  /// Returns true if a Firestore profile exists for [email].
  /// Checks the users collection directly — no side effects, no deprecated APIs.
  Future<bool> emailExists(String email) async {
    try {
      final snap = await _db
          .collection(FirestoreCollections.users)
          .where('email', isEqualTo: email.trim().toLowerCase())
          .limit(1)
          .get();
      return snap.docs.isNotEmpty;
    } catch (_) {
      // On any error, fall back to a generic message rather than mislead.
      return true;
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }
}

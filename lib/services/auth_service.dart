import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/app_user.dart';

/// Wraps FirebaseAuth. This is the "Signin.html / Signup.html" logic,
/// re-implemented with real authentication instead of localStorage.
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
    // Ensure Firestore document exists — creates it if the user signed up
    // before the profile write was in place.
    final uid = credential.user!.uid;
    final doc = await _db.collection(FirestoreCollections.users).doc(uid).get();
    if (!doc.exists) {
      final username = email.trim().split('@').first;
      final newUser = AppUser(
        uid: uid,
        firstName: '',
        lastName: '',
        username: username,
        email: email.trim(),
      );
      await _db.collection(FirestoreCollections.users).doc(uid).set(newUser.toMap());
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }
}

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

/// Holds the signed-in Firebase [User] and the matching Firestore [AppUser]
/// profile, and exposes both to the whole app via Provider.
///
/// Admin status is read from the server-side `admins/{uid}` document, NOT from
/// the user's profile, so a regular user can never forge admin access.
class AppAuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  User? _firebaseUser;
  AppUser? _profile;
  bool _isAdmin = false;
  bool _loading = true;
  StreamSubscription<AppUser?>? _profileSub;
  StreamSubscription<bool>? _adminSub;

  AppAuthProvider() {
    // Immediately restore the persisted session — currentUser is available
    // synchronously from Firebase Auth's local cache on app start.
    final existing = _authService.currentUser;
    if (existing != null) {
      _firebaseUser = existing;
      // Don't release _loading yet — still need profile + admin streams.
      // But kick off the full auth flow right away.
      _onAuthChanged(existing);
    } else {
      // No persisted session — nothing to wait for.
      _loading = false;
    }
    // Keep listening for future auth state changes (sign in / sign out).
    _authService.authStateChanges.listen(_onAuthChanged);
  }

  User? get firebaseUser => _firebaseUser;
  AppUser? get profile => _profile;
  bool get isLoggedIn => _firebaseUser != null;
  bool get loading => _loading;

  /// Whether the signed-in user holds the admin role (from Firestore `admins`).
  bool get isAdmin => _isAdmin;
  AuthService get authService => _authService;

  Future<void> _onAuthChanged(User? user) async {
    // Avoid re-running the full setup if the same user is already loaded.
    if (user?.uid == _firebaseUser?.uid && !_loading && _profile != null) return;

    await _profileSub?.cancel();
    _profileSub = null;
    await _adminSub?.cancel();
    _adminSub = null;
    _firebaseUser = user;
    if (user == null) {
      _profile = null;
      _isAdmin = false;
      _loading = false;
      notifyListeners();
      return;
    }

    // Ensure the user has a profile document (creates it if missing and
    // records last login). This preserves login for all existing users.
    _loading = true;
    notifyListeners();
    try {
      await _authService.ensureProfileExists(user.uid, user.email ?? '');
    } catch (e) {
      debugPrint('ensureProfileExists ERROR: $e');
    }

    // Fallback: if streams don't emit within 8 seconds, release loading state.
    Future.delayed(const Duration(seconds: 8), () {
      if (_loading) {
        debugPrint('Auth streams timed out — releasing loading state.');
        _notifyProfileReady();
      }
    });

    // Watch the server-side admin designation so the AuthGate routes admins
    // to the dashboard without flashing the regular app shell.
    _adminSub = _authService
        .watchAdmin(user.uid, email: user.email)
        .listen(
          (isAdmin) {
            _isAdmin = isAdmin;
            _notifyProfileReady();
          },
          onError: (Object e) {
            debugPrint('watchAdmin ERROR: $e');
            _isAdmin = false;
            _notifyProfileReady();
          },
        );

    // Watch the user's own profile for routing to the regular app shell.
    _profileSub = _firestoreService
        .watchUser(user.uid)
        .listen(
          (profile) {
            _profile = profile;
            _notifyProfileReady();
          },
          onError: (Object e) {
            debugPrint('watchUser ERROR: $e');
            _notifyProfileReady();
          },
        );
  }

  void _notifyProfileReady() {
    _loading = false;
    notifyListeners();
  }

  Future<void> signOut() => _authService.signOut();
}

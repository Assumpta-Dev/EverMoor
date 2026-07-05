import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

/// Holds the signed-in Firebase [User] and the matching Firestore [AppUser]
/// profile, and exposes both to the whole app via Provider.
class AppAuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  User? _firebaseUser;
  AppUser? _profile;
  bool _loading = true;
  StreamSubscription<AppUser?>? _profileSub;

  AppAuthProvider() {
    _authService.authStateChanges.listen(_onAuthChanged);
  }

  User? get firebaseUser => _firebaseUser;
  AppUser? get profile => _profile;
  bool get isLoggedIn => _firebaseUser != null;
  bool get loading => _loading;
  AuthService get authService => _authService;

  Future<void> _onAuthChanged(User? user) async {
    await _profileSub?.cancel();
    _profileSub = null;
    _firebaseUser = user;
    if (user == null) {
      _profile = null;
      _loading = false;
      notifyListeners();
      return;
    }
    _loading = false;
    notifyListeners();
    _profileSub = _firestoreService.watchUser(user.uid).listen((profile) {
      _profile = profile;
      notifyListeners();
    });
  }

  Future<void> signOut() => _authService.signOut();
}

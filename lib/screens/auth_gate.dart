import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import 'admin/admin_dashboard_screen.dart';
import 'auth/signin_screen.dart';
import 'home/app_shell.dart';

/// The single source of truth for "which screen should be visible".
/// Wraps main.js's `localStorage.getItem('isLoggedIn')` check, but backed
/// by real Firebase session state instead of localStorage.
///
/// - Signed out          -> SigninScreen
/// - Signed in as admin  -> AdminDashboardScreen
/// - Signed in (regular) -> AppShell
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();

    if (auth.loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.pink)),
      );
    }

    if (!auth.isLoggedIn) return const SigninScreen();

    return auth.isAdmin ? const AdminDashboardScreen() : const AppShell();
  }
}

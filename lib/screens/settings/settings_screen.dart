import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';

/// Replaces Settings.html. Password change is delegated to Firebase's
/// "send password reset email" flow, which is the safe way to do it
/// without re-prompting for the current password.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final email = auth.firebaseUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ListTile(
            leading: const Icon(Icons.email_outlined, color: AppColors.maroon),
            title: const Text('Email'),
            subtitle: Text(email),
          ),
          const Divider(),
          SwitchListTile(
            value: _notifications,
            onChanged: (v) => setState(() => _notifications = v),
            activeThumbColor: AppColors.pink,
            title: const Text('Enable notifications'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.lock_reset_outlined, color: AppColors.maroon),
            title: const Text('Reset password'),
            subtitle: const Text('Sends a reset link to your email'),
            onTap: () async {
              await auth.authService.sendPasswordReset(email);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password reset email sent.')),
                );
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: () => auth.signOut(),
          ),
        ],
      ),
    );
  }
}

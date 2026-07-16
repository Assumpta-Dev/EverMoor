import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/primary_button.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _user = FirebaseAuth.instance.currentUser!;
  Timer? _timer;
  bool _resending = false;

  @override
  void initState() {
    super.initState();
    // Poll every 3 s — once verified, AuthGate will redirect automatically.
    _timer = Timer.periodic(const Duration(seconds: 3), (_) async {
      await _user.reload();
      if (_user.emailVerified && mounted) _timer?.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    await _user.sendEmailVerification();
    if (mounted) setState(() => _resending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.maroon, Color(0xFF6B0040), Color(0xFF3D0027)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Row(children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                    onPressed: () {
                      _timer?.cancel();
                      FirebaseAuth.instance.signOut();
                      Navigator.pop(context);
                    },
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              const Icon(Icons.mark_email_unread_outlined, color: AppColors.pink, size: 52),
              const SizedBox(height: 8),
              const Text('Verify your email',
                  style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 28),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 36, 28, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'A verification link was sent to\n${_user.email}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.mutedText, fontSize: 14, height: 1.5),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Open your email and tap the link to activate your account. This page will update automatically.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  "Can't find it? Check your Spam or Junk folder — it may have landed there.",
                                  style: TextStyle(color: Colors.orange, fontSize: 13, height: 1.4),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),
                        PrimaryButton(
                            label: 'Resend Verification Email',
                            loading: _resending,
                            onPressed: _resend),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

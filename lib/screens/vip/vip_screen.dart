import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/vip_service.dart';

class VipScreen extends StatefulWidget {
  const VipScreen({super.key});

  @override
  State<VipScreen> createState() => _VipScreenState();
}

class _VipScreenState extends State<VipScreen> {
  final _vipService = VipService();
  List<ProductDetails> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final myUid = context.read<AppAuthProvider>().firebaseUser!.uid;
    _vipService.init(myUid);
    _loadProducts();
  }

  @override
  void dispose() {
    _vipService.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    final products = await _vipService.loadProducts();
    if (mounted) setState(() { _products = products; _loading = false; });
  }

  ProductDetails? _find(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AppAuthProvider>().profile;
    final isVip = profile?.isVipActive ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('VIP Membership')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.pink))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(isVip),
                  const SizedBox(height: 24),
                  _featureRow(Icons.bolt_rounded, 'Profile Spotlight',
                      'Pin your profile to the top of the feed for 24 hours — get 10x more views.'),
                  _featureRow(Icons.visibility_rounded, 'See Who Liked You',
                      'Unlock the full list of people who liked your profile.'),
                  _featureRow(Icons.send_rounded, 'Message Anyone',
                      'Send direct messages to any user, not just mutual followers.'),
                  _featureRow(Icons.tune_rounded, 'Advanced Filters',
                      'Filter by "Online Now", "Verified Only", or specific interest tags.'),
                  _featureRow(Icons.done_all_rounded, 'Read Receipts',
                      'See when your messages have been read.'),
                  const SizedBox(height: 28),
                  if (!isVip) ...[
                    _buyButton(
                      label: 'Get VIP — Monthly',
                      subtitle: _find(VipProducts.vipMonthly)?.price ?? 'Loading…',
                      onTap: () {
                        final p = _find(VipProducts.vipMonthly);
                        if (p != null) _vipService.buy(p);
                      },
                      primary: true,
                    ),
                    const SizedBox(height: 12),
                  ],
                  _buyButton(
                    label: 'Boost Profile (24h)',
                    subtitle: _find(VipProducts.boostSpotlight)?.price ?? 'Loading…',
                    onTap: () {
                      final p = _find(VipProducts.boostSpotlight);
                      if (p != null) _vipService.buy(p);
                    },
                    primary: false,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Payments are processed securely by Google Play.\nSubscriptions renew automatically. Cancel anytime.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.mutedText, fontSize: 11),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _header(bool isVip) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.maroon, Color(0xFF6B0040)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: glowShadow(blur: 20),
      ),
      child: Column(
        children: [
          const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 48),
          const SizedBox(height: 12),
          Text(
            isVip ? 'You are VIP ✨' : 'Unlock VIP',
            style: const TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            isVip
                ? 'Enjoy all premium features'
                : 'More connections, more visibility, more control',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _featureRow(IconData icon, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.pink.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.pink, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.maroon,
                        fontSize: 14)),
                const SizedBox(height: 2),
                Text(desc,
                    style: const TextStyle(
                        color: AppColors.mutedText, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buyButton({
    required String label,
    required String subtitle,
    required VoidCallback onTap,
    required bool primary,
  }) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: primary ? AppColors.maroon : Colors.white,
        foregroundColor: primary ? Colors.white : AppColors.maroon,
        side: primary ? null : const BorderSide(color: AppColors.maroon),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      child: Column(
        children: [
          Text(label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          Text(subtitle,
              style: TextStyle(
                  fontSize: 12,
                  color: primary ? Colors.white70 : AppColors.mutedText)),
        ],
      ),
    );
  }
}

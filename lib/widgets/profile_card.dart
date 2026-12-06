import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../data/countries.dart';
import '../models/app_user.dart';

class ProfileCard extends StatelessWidget {
  final AppUser user;
  final VoidCallback onTap;
  final VoidCallback onLike;
  final VoidCallback onFollow;
  final VoidCallback onMessage;
  final bool isLiked;
  final bool isFollowing;

  const ProfileCard({
    super.key,
    required this.user,
    required this.onTap,
    required this.onLike,
    required this.onFollow,
    required this.onMessage,
    required this.isLiked,
    required this.isFollowing,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: AppColors.maroon.withValues(alpha: 0.30),
              blurRadius: 30,
              spreadRadius: 2,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: AppColors.pink.withValues(alpha: 0.20),
              blurRadius: 20,
              spreadRadius: -4,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── Photo ──────────────────────────────────────────────
              user.photoUrl.isNotEmpty
                  ? Image.network(
                      user.photoUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) => progress == null
                          ? child
                          : Container(
                              color: AppColors.maroon.withValues(alpha: 0.12),
                              child: const Center(
                                  child: CircularProgressIndicator(color: AppColors.pink, strokeWidth: 2)),
                            ),
                    )
                  : Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.maroon, Color(0xFF6B0040)],
                        ),
                      ),
                      child: const Icon(Icons.person_rounded, size: 100, color: Colors.white24),
                    ),

              // ── Top gradient (subtle darkening for top buttons) ────
              Positioned(
                top: 0, left: 0, right: 0,
                height: 120,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black.withValues(alpha: 0.35), Colors.transparent],
                    ),
                  ),
                ),
              ),

              // ── Bottom gradient ────────────────────────────────────
              Positioned(
                bottom: 0, left: 0, right: 0,
                height: 260,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        AppColors.maroon.withValues(alpha: 0.95),
                        AppColors.maroon.withValues(alpha: 0.6),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),

              // ── Top-right glass button ─────────────────────────────
              Positioned(
                top: 16, right: 16,
                child: _glassCircle(
                  icon: Icons.refresh_rounded,
                  onTap: onFollow,
                  active: isFollowing,
                ),
              ),

              // ── Bottom info + actions ──────────────────────────────
              Positioned(
                left: 22, right: 22, bottom: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Badges row
                    if (user.status.isNotEmpty || user.isAvailableNow || user.isVipActive || user.isBoostedNow)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (user.isBoostedNow)
                              _badge('⚡ Boosted', const Color(0xFFFF9800)),
                            if (user.isVipActive)
                              _badge('⭐ VIP', Colors.amber),
                            if (user.isAvailableNow)
                              _badge('🟢 Available', const Color(0xFF2ECC71)),
                            if (user.status.isNotEmpty)
                              _badge(user.status, AppColors.pink),
                          ],
                        ),
                      ),

                    // Name + country flag
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            user.fullName.isNotEmpty ? user.fullName : user.username,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              height: 1.1,
                              shadows: [Shadow(blurRadius: 12, color: Colors.black45)],
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (user.country.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              flagForCountry(user.country),
                              style: const TextStyle(fontSize: 18),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Age + city + country row
                    Row(
                      children: [
                        if (user.age != null) ...[
                          const Icon(Icons.cake_outlined, color: Colors.white70, size: 14),
                          const SizedBox(width: 4),
                          Text('${user.age} yrs',
                              style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          const SizedBox(width: 14),
                        ],
                        if (user.city.isNotEmpty) ...[
                          const Icon(Icons.location_on_outlined, color: Colors.white70, size: 14),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              user.country.isNotEmpty
                                  ? '${user.city}, ${user.country}'
                                  : user.city,
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ] else if (user.country.isNotEmpty) ...[
                          const Icon(Icons.location_on_outlined, color: Colors.white70, size: 14),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${flagForCountry(user.country)}  ${user.country}',
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Action buttons row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _sideBtn(
                          icon: isFollowing ? Icons.person_remove_rounded : Icons.person_add_rounded,
                          onTap: onFollow,
                        ),
                        _heartBtn(),
                        _sideBtn(
                          icon: Icons.chat_bubble_rounded,
                          onTap: onMessage,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heartBtn() {
    return GestureDetector(
      onTap: onLike,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isLiked ? AppColors.pink : Colors.white,
          boxShadow: [
            BoxShadow(
              color: AppColors.pink.withValues(alpha: isLiked ? 0.7 : 0.4),
              blurRadius: 20,
              spreadRadius: isLiked ? 3 : 1,
            ),
          ],
        ),
        child: Icon(
          isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: isLiked ? Colors.white : AppColors.pink,
          size: 30,
        ),
      ),
    );
  }

  Widget _sideBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.15),
          border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.5),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Text(label,
          style: const TextStyle(
              color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }

  Widget _glassCircle({required IconData icon, required VoidCallback onTap, required bool active}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 1),
        ),
        child: Icon(icon, color: active ? AppColors.pink : Colors.white, size: 20),
      ),
    );
  }
}

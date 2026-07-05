import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/profile_card.dart';
import '../chat/chat_screen.dart';
import '../profile/user_profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AppAuthProvider>().firebaseUser?.uid;
    final firestore = FirestoreService();
    if (myUid == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Discover',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.maroon,
                          )),
                      Text('Find your connection',
                          style: TextStyle(fontSize: 13, color: AppColors.mutedText)),
                    ],
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: softShadow(),
                    ),
                    child: const Icon(Icons.tune_rounded, color: AppColors.maroon, size: 22),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<AppUser>>(
                stream: firestore.watchDiscoverFeed(myUid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.pink));
                  }
                  final users = snapshot.data ?? [];
                  if (users.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.people_outline, size: 64, color: AppColors.pink.withValues(alpha: 0.4)),
                          const SizedBox(height: 12),
                          const Text('No members yet',
                              style: TextStyle(color: AppColors.mutedText, fontSize: 16)),
                        ],
                      ),
                    );
                  }
                  return _CardDeck(myUid: myUid, users: users, firestore: firestore);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stacked card deck ────────────────────────────────────────────────────────

class _CardDeck extends StatefulWidget {
  final String myUid;
  final List<AppUser> users;
  final FirestoreService firestore;
  const _CardDeck({required this.myUid, required this.users, required this.firestore});

  @override
  State<_CardDeck> createState() => _CardDeckState();
}

class _CardDeckState extends State<_CardDeck> with TickerProviderStateMixin {
  int _topIndex = 0;

  // Drag state for the front card
  double _dragX = 0;
  double _dragY = 0;
  bool _isDragging = false;

  // Fly-out animation when card is dismissed
  late AnimationController _flyController;
  late Animation<Offset> _flyAnimation;
  bool _isFlying = false;

  // Auto-advance timer
  Timer? _autoTimer;

  static const int _visibleCards = 3;
  static const Duration _autoInterval = Duration(seconds: 5);

  @override
  void initState() {
    super.initState();
    _flyController = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _flyAnimation = const AlwaysStoppedAnimation(Offset.zero);
    _startAutoTimer();
  }

  @override
  void dispose() {
    _flyController.dispose();
    _autoTimer?.cancel();
    super.dispose();
  }

  void _startAutoTimer() {
    _autoTimer?.cancel();
    _autoTimer = Timer(_autoInterval, () {
      if (mounted && !_isFlying && !_isDragging) _flyOut(toRight: true);
    });
  }

  void _flyOut({required bool toRight}) {
    if (_isFlying) return;
    _isFlying = true;
    _autoTimer?.cancel();

    final targetX = toRight ? 1.5 : -1.5;
    _flyAnimation = Tween<Offset>(
      begin: Offset(_dragX, _dragY),
      end: Offset(targetX * 400, _dragY - 100),
    ).animate(CurvedAnimation(parent: _flyController, curve: Curves.easeIn));

    _flyController.forward(from: 0).then((_) {
      if (!mounted) return;
      setState(() {
        _topIndex = (_topIndex + 1) % widget.users.length;
        _dragX = 0;
        _dragY = 0;
        _isFlying = false;
      });
      _flyController.reset();
      _startAutoTimer();
    });
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (_isFlying) return;
    setState(() {
      _dragX += d.delta.dx;
      _dragY += d.delta.dy * 0.3;
      _isDragging = true;
    });
  }

  void _onDragEnd(DragEndDetails d) {
    _isDragging = false;
    if (_dragX.abs() > 100) {
      _flyOut(toRight: _dragX > 0);
    } else {
      // Snap back
      setState(() {
        _dragX = 0;
        _dragY = 0;
      });
      _startAutoTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final cardW = size.width * 0.78;
    final cardH = size.height * 0.62;

    return Center(
      child: SizedBox(
        width: size.width,
        height: cardH + 60,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Draw back cards first (index 2, 1), then front card on top
            for (int slot = _visibleCards - 1; slot >= 0; slot--)
              _buildSlot(slot, cardW, cardH),
          ],
        ),
      ),
    );
  }

  Widget _buildSlot(int slot, double cardW, double cardH) {
    final userIndex = (_topIndex + slot) % widget.users.length;
    final user = widget.users[userIndex];
    final isFront = slot == 0;

    // Back cards: scale down + shift up to create V-shape
    final scale = 1.0 - slot * 0.06;
    final yOffset = slot * 18.0; // push back cards up
    final rotationZ = slot == 1 ? 0.04 : slot == 2 ? -0.04 : 0.0;

    if (isFront) {
      // Front card: draggable
      final swipeAngle = (_dragX / 300).clamp(-0.4, 0.4);

      return Positioned(
        child: GestureDetector(
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          child: AnimatedBuilder(
            animation: _flyController,
            builder: (_, child) {
              final offset = _isFlying ? _flyAnimation.value : Offset(_dragX, _dragY);
              final angle = _isFlying ? swipeAngle : (_dragX / 300).clamp(-0.4, 0.4);
              return Transform.translate(
                offset: offset,
                child: Transform.rotate(
                  angle: angle,
                  child: child,
                ),
              );
            },
            child: SizedBox(
              width: cardW,
              height: cardH,
              child: _CardWithActions(
                myUid: widget.myUid,
                user: user,
                firestore: widget.firestore,
              ),
            ),
          ),
        ),
      );
    }

    // Back cards
    return Positioned(
      top: yOffset,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.bottomCenter,
        child: Transform.rotate(
          angle: rotationZ,
          child: SizedBox(
            width: cardW,
            height: cardH,
            child: IgnorePointer(
              child: _CardWithActions(
                myUid: widget.myUid,
                user: user,
                firestore: widget.firestore,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Card with live like/follow streams ───────────────────────────────────────

class _CardWithActions extends StatelessWidget {
  final String myUid;
  final AppUser user;
  final FirestoreService firestore;
  const _CardWithActions({required this.myUid, required this.user, required this.firestore});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: firestore.watchHasLiked(myUid, user.uid),
      builder: (context, likedSnap) {
        final isLiked = likedSnap.data ?? false;
        return StreamBuilder<bool>(
          stream: firestore.watchIsFollowing(myUid, user.uid),
          builder: (context, followSnap) {
            final isFollowing = followSnap.data ?? false;
            return ProfileCard(
              user: user,
              isLiked: isLiked,
              isFollowing: isFollowing,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => UserProfileScreen(uid: user.uid))),
              onLike: () => firestore.toggleLike(myUid, user.uid),
              onFollow: () => firestore.toggleFollow(myUid, user.uid),
              onMessage: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ChatScreen(otherUser: user))),
            );
          },
        );
      },
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/countries.dart';
import '../../models/app_user.dart';
import '../../models/discover_filters.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/rewarded_ad_service.dart';
import '../../widgets/profile_card.dart';
import '../chat/chat_screen.dart';
import '../profile/user_profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DiscoverFilters _filters = const DiscoverFilters();
  final _rewardedAdService = RewardedAdService();

  @override
  void initState() {
    super.initState();
    // Preload a rewarded ad so it's ready when the user taps Boost.
    _rewardedAdService.load();
  }

  @override
  void dispose() {
    _rewardedAdService.dispose();
    super.dispose();
  }

  void _showBoostAd() {
    _rewardedAdService.show(
      onReward: () {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Boost granted! Your profile is now boosted.'),
            backgroundColor: AppColors.maroon,
          ),
        );
      },
      onDismissed: () {
        if (!mounted) {
          return;
        }
        if (!_rewardedAdService.isAdReady) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ad not ready yet. Please try again in a moment.'),
            ),
          );
        }
      },
    );
  }

  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(
        filters: _filters,
        onApply: (f) => setState(() => _filters = f),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AppAuthProvider>().firebaseUser?.uid;
    final profile = context.watch<AppAuthProvider>().profile;
    final firestore = FirestoreService();
    if (myUid == null) return const SizedBox.shrink();

    final welcomeName = profile?.firstName.isNotEmpty == true
        ? profile!.firstName
        : profile?.username ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Row 1: logo + welcome name ──────────────────────
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/EVERMOOR.png',
                        height: 40,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          welcomeName.isEmpty
                              ? 'Discover'
                              : 'Welcome, $welcomeName 👋',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.maroon,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // ── Row 2: subtitle + icons ──────────────────────────
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Discover & find your connection',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.mutedText,
                          ),
                        ),
                      ),
                      // Boost button
                      GestureDetector(
                        onTap: _showBoostAd,
                        child: Container(
                          width: 40,
                          height: 40,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: AppColors.pink,
                            shape: BoxShape.circle,
                            boxShadow: glowShadow(blur: 14, spread: 1),
                          ),
                          child: const Icon(
                            Icons.bolt_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                      // Filter button
                      GestureDetector(
                        onTap: _openFilterSheet,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _filters.isActive
                                ? AppColors.maroon
                                : Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: _filters.isActive
                                ? glowShadow(blur: 14, spread: 1)
                                : softShadow(),
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            color: _filters.isActive
                                ? AppColors.pink
                                : AppColors.maroon,
                            size: 20,
                          ),
                        ),
                      ),
                      // Active filter chip
                      if (_filters.isActive) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _filters = const DiscoverFilters()),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.pink.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.pink.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _filterLabel(),
                                  style: const TextStyle(
                                    color: AppColors.maroon,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: AppColors.maroon,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<AppUser>>(
                stream: firestore.watchFilteredFeed(myUid, _filters),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.pink),
                    );
                  }
                  final users = snapshot.data ?? [];
                  if (users.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 64,
                            color: AppColors.pink.withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _filters.isActive
                                ? 'No members match your filters'
                                : 'No members yet',
                            style: const TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 16,
                            ),
                          ),
                          if (_filters.isActive) ...[
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => setState(
                                () => _filters = const DiscoverFilters(),
                              ),
                              child: const Text(
                                'Clear filters',
                                style: TextStyle(color: AppColors.pink),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }
                  return _CardDeck(
                    myUid: myUid,
                    users: users,
                    firestore: firestore,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _filterLabel() {
    final parts = <String>[];
    if (_filters.gender != null) parts.add(_filters.gender!);
    if (_filters.country != null) {
      final flag = flagForCountry(_filters.country!);
      parts.add('$flag ${_filters.country!}');
    }
    return parts.join(' · ');
  }
}

// ── Filter bottom sheet ───────────────────────────────────────────────────────

class _FilterSheet extends StatefulWidget {
  final DiscoverFilters filters;
  final ValueChanged<DiscoverFilters> onApply;
  const _FilterSheet({required this.filters, required this.onApply});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late DiscoverFilters _local;
  final _countrySearch = TextEditingController();
  String _search = '';

  @override
  void initState() {
    super.initState();
    _local = widget.filters;
  }

  @override
  void dispose() {
    _countrySearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = kCountries
        .where((c) => c.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                const Text(
                  'Filter',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.maroon,
                  ),
                ),
                const Spacer(),
                if (_local.isActive)
                  TextButton(
                    onPressed: () =>
                        setState(() => _local = const DiscoverFilters()),
                    child: const Text(
                      'Clear all',
                      style: TextStyle(color: AppColors.pink),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Gender toggle ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gender',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.maroon,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: ['Male', 'Female'].map((g) {
                    final selected = _local.gender == g;
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _local = _local.copyWith(
                            gender: selected ? null : g,
                            country: null, // clear country when gender selected
                          ),
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.maroon : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: selected
                                  ? AppColors.maroon
                                  : Colors.grey.shade300,
                            ),
                            boxShadow: selected
                                ? glowShadow(blur: 10, spread: 0)
                                : [],
                          ),
                          child: Row(
                            children: [
                              Icon(
                                g == 'Male'
                                    ? Icons.male_rounded
                                    : Icons.female_rounded,
                                color: selected
                                    ? AppColors.pink
                                    : AppColors.mutedText,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                g,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : AppColors.mutedText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Country picker ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Country',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.maroon,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _countrySearch,
                  decoration: InputDecoration(
                    hintText: 'Search country...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(
                        color: AppColors.pink.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 200,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final c = filtered[i];
                final selected = _local.country == c.name;
                return ListTile(
                  dense: true,
                  leading: Text(c.flag, style: const TextStyle(fontSize: 22)),
                  title: Text(
                    c.name,
                    style: TextStyle(
                      fontWeight: selected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: selected ? AppColors.maroon : Colors.black87,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(
                          Icons.check_circle,
                          color: AppColors.pink,
                          size: 20,
                        )
                      : null,
                  onTap: () => setState(
                    () => _local = _local.copyWith(
                      country: selected ? null : c.name,
                      gender: null, // clear gender when country selected
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // ── Apply button ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  widget.onApply(_local);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: const Text(
                  'Apply Filters',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stacked card deck ─────────────────────────────────────────────────────────

class _CardDeck extends StatefulWidget {
  final String myUid;
  final List<AppUser> users;
  final FirestoreService firestore;
  const _CardDeck({
    required this.myUid,
    required this.users,
    required this.firestore,
  });

  @override
  State<_CardDeck> createState() => _CardDeckState();
}

class _CardDeckState extends State<_CardDeck> with TickerProviderStateMixin {
  int _topIndex = 0;
  double _dragX = 0;
  double _dragY = 0;
  bool _isDragging = false;
  late AnimationController _flyController;
  late Animation<Offset> _flyAnimation;
  bool _isFlying = false;
  Timer? _autoTimer;

  static const int _visibleCards = 3;
  static const Duration _autoInterval = Duration(seconds: 5);

  @override
  void initState() {
    super.initState();
    _flyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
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
    final scale = 1.0 - slot * 0.06;
    final yOffset = slot * 18.0;
    final rotationZ = slot == 1
        ? 0.04
        : slot == 2
        ? -0.04
        : 0.0;

    if (isFront) {
      final swipeAngle = (_dragX / 300).clamp(-0.4, 0.4);
      return Positioned(
        child: GestureDetector(
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          child: AnimatedBuilder(
            animation: _flyController,
            builder: (_, child) {
              final offset = _isFlying
                  ? _flyAnimation.value
                  : Offset(_dragX, _dragY);
              final angle = _isFlying
                  ? swipeAngle
                  : (_dragX / 300).clamp(-0.4, 0.4);
              return Transform.translate(
                offset: offset,
                child: Transform.rotate(angle: angle, child: child),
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

// ── Card with live like/follow streams ────────────────────────────────────────

class _CardWithActions extends StatelessWidget {
  final String myUid;
  final AppUser user;
  final FirestoreService firestore;
  const _CardWithActions({
    required this.myUid,
    required this.user,
    required this.firestore,
  });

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
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => UserProfileScreen(uid: user.uid),
                ),
              ),
              onLike: () => firestore.toggleLike(myUid, user.uid),
              onFollow: () => firestore.toggleFollow(myUid, user.uid),
              onMessage: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ChatScreen(otherUser: user)),
              ),
            );
          },
        );
      },
    );
  }
}

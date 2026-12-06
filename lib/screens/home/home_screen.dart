import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/countries.dart';
import '../../models/app_user.dart';
import '../../models/discover_filters.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/profile_card.dart';
import '../chat/chat_screen.dart';
import '../profile/user_profile_screen.dart';
import '../vip/vip_screen.dart';
import 'dart:async';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DiscoverFilters _filters = const DiscoverFilters();
  final _firestore = FirestoreService();

  void _openFilterSheet(bool isVip) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(
        filters: _filters,
        isVip: isVip,
        onApply: (f) => setState(() => _filters = f),
        onVipRequired: _goToVip,
      ),
    );
  }

  void _goToVip() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const VipScreen()));
  }

  Future<void> _toggleAvailable(AppUser profile) async {
    await _firestore.toggleAvailableToChat(profile.uid, profile.isAvailableNow);
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AppAuthProvider>().firebaseUser?.uid;
    final profile = context.watch<AppAuthProvider>().profile;
    if (myUid == null) return const SizedBox.shrink();

    final isVip = profile?.isVipActive ?? false;
    final isAvailable = profile?.isAvailableNow ?? false;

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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Image.asset('assets/images/EVERMOOR.png',
                          height: 34, fit: BoxFit.contain),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          welcomeName.isEmpty ? 'Discover' : 'Hi, $welcomeName 👋',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.maroon),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // VIP crown button
                      GestureDetector(
                        onTap: _goToVip,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: isVip ? Colors.amber : AppColors.pink,
                            shape: BoxShape.circle,
                            boxShadow: glowShadow(blur: 14, spread: 1),
                          ),
                          child: Icon(
                            isVip
                                ? Icons.workspace_premium_rounded
                                : Icons.workspace_premium_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Filter button
                      GestureDetector(
                        onTap: () => _openFilterSheet(isVip),
                        child: Container(
                          width: 38,
                          height: 38,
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
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Available to Chat toggle row
                  if (profile != null)
                    GestureDetector(
                      onTap: () => _toggleAvailable(profile),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 36,
                            height: 20,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: isAvailable
                                  ? const Color(0xFF2ECC71)
                                  : Colors.grey.shade300,
                            ),
                            child: AnimatedAlign(
                              duration: const Duration(milliseconds: 200),
                              alignment: isAvailable
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                width: 16,
                                height: 16,
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                decoration: const BoxDecoration(
                                    color: Colors.white, shape: BoxShape.circle),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isAvailable
                                ? '🟢 Available to Chat (1h)'
                                : 'Set yourself as available',
                            style: TextStyle(
                              fontSize: 12,
                              color: isAvailable
                                  ? const Color(0xFF2ECC71)
                                  : AppColors.mutedText,
                              fontWeight: isAvailable
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Discover & find your connection',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.mutedText),
                        ),
                      ),
                      if (_filters.isActive)
                        GestureDetector(
                          onTap: () => setState(
                              () => _filters = const DiscoverFilters()),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.pink.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color:
                                      AppColors.pink.withValues(alpha: 0.4)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _filterLabel(),
                                  style: const TextStyle(
                                      color: AppColors.maroon,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.close,
                                    size: 12, color: AppColors.maroon),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<AppUser>>(
                stream: _firestore.watchFilteredFeed(myUid, _filters),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.pink));
                  }
                  final users = snapshot.data ?? [];
                  if (users.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.people_outline,
                              size: 64,
                              color: AppColors.pink.withValues(alpha: 0.4)),
                          const SizedBox(height: 12),
                          Text(
                            _filters.isActive
                                ? 'No members match your filters'
                                : 'No members yet',
                            style: const TextStyle(
                                color: AppColors.mutedText, fontSize: 16),
                          ),
                          if (_filters.isActive) ...[
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => setState(
                                  () => _filters = const DiscoverFilters()),
                              child: const Text('Clear filters',
                                  style: TextStyle(color: AppColors.pink)),
                            ),
                          ],
                        ],
                      ),
                    );
                  }
                  return _CardDeck(
                    myUid: myUid,
                    users: users,
                    firestore: _firestore,
                    isVip: isVip,
                    onVipRequired: _goToVip,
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
    if (_filters.onlineNow) parts.add('🟢 Online');
    if (_filters.verifiedOnly) parts.add('⭐ VIP');
    if (_filters.interestTag != null) parts.add(_filters.interestTag!);
    return parts.join(' · ');
  }
}

// ── Filter bottom sheet ───────────────────────────────────────────────────────

class _FilterSheet extends StatefulWidget {
  final DiscoverFilters filters;
  final bool isVip;
  final ValueChanged<DiscoverFilters> onApply;
  final VoidCallback onVipRequired;

  const _FilterSheet({
    required this.filters,
    required this.isVip,
    required this.onApply,
    required this.onVipRequired,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late DiscoverFilters _local;
  final _countrySearch = TextEditingController();
  final _countryScrollCtrl = ScrollController();
  String _search = '';

  static const List<String> _interestOptions = [
    'Language Practice',
    'Travel Tips',
    'Gaming',
    'Serious Dating',
    'Just Venting',
    'Music',
    'Fitness',
    'Tech',
  ];

  @override
  void initState() {
    super.initState();
    _local = widget.filters;
  }

  @override
  void dispose() {
    _countrySearch.dispose();
    _countryScrollCtrl.dispose();
    super.dispose();
  }

  void _requireVip(VoidCallback action) {
    if (widget.isVip) {
      action();
    } else {
      // Pop first, then navigate after the sheet is fully dismissed
      Navigator.pop(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onVipRequired();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = kCountries
        .where((c) => c.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();
    final mq = MediaQuery.of(context);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      height: mq.size.height * 0.90,
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Static top section (non-scrollable) ──
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
            child: Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                const Text('Filter',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.maroon)),
                const Spacer(),
                if (_local.isActive)
                  TextButton(
                    onPressed: () =>
                        setState(() => _local = const DiscoverFilters()),
                    child: const Text('Clear all',
                        style: TextStyle(color: AppColors.pink)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Gender
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Gender',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.maroon,
                        fontSize: 14)),
                const SizedBox(height: 10),
                Row(
                  children: ['Male', 'Female'].map((g) {
                    final selected = _local.gender == g;
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () => setState(() => _local =
                            _local.copyWith(gender: selected ? null : g)),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.maroon : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                                color: selected
                                    ? AppColors.maroon
                                    : Colors.grey.shade300),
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
                              Text(g,
                                  style: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : AppColors.mutedText,
                                      fontWeight: FontWeight.w600)),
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
          const SizedBox(height: 16),
          // VIP filters
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Advanced Filters',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.maroon,
                            fontSize: 14)),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('VIP',
                          style: TextStyle(
                              fontSize: 10,
                              color: Colors.amber,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _vipChip(
                      label: '🟢 Online Now',
                      active: _local.onlineNow,
                      onTap: () => _requireVip(() => setState(() => _local =
                          _local.copyWith(onlineNow: !_local.onlineNow))),
                    ),
                    _vipChip(
                      label: '⭐ Verified Only',
                      active: _local.verifiedOnly,
                      onTap: () => _requireVip(() => setState(() => _local =
                          _local.copyWith(
                              verifiedOnly: !_local.verifiedOnly))),
                    ),
                    ..._interestOptions.map((tag) => _vipChip(
                          label: tag,
                          active: _local.interestTag == tag,
                          onTap: () => _requireVip(() => setState(() =>
                              _local = _local.copyWith(
                                  interestTag: _local.interestTag == tag
                                      ? null
                                      : tag))),
                        )),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Country label + search
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Country',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.maroon,
                        fontSize: 14)),
                const SizedBox(height: 10),
                TextField(
                  controller: _countrySearch,
                  decoration: InputDecoration(
                    hintText: 'Search country...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(
                          color: AppColors.pink.withValues(alpha: 0.5)),
                    ),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // ── Country list (independent scroll) ──
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Scrollbar(
                thumbVisibility: true,
                controller: _countryScrollCtrl,
                child: ListView.builder(
                  controller: _countryScrollCtrl,
                  physics: const ClampingScrollPhysics(),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final c = filtered[i];
                    final selected = _local.country == c.name;
                    return ListTile(
                      dense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 8),
                      leading: Text(c.flag,
                          style: const TextStyle(fontSize: 22)),
                      title: Text(c.name,
                          style: TextStyle(
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: selected
                                ? AppColors.maroon
                                : Colors.black87,
                          )),
                      trailing: selected
                          ? const Icon(Icons.check_circle,
                              color: AppColors.pink, size: 20)
                          : null,
                      onTap: () => setState(() => _local = _local.copyWith(
                          country: selected ? null : c.name)),
                    );
                  },
                ),
              ),
            ),
          ),
          // ── Apply button ──
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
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
                      borderRadius: BorderRadius.circular(28)),
                ),
                child: const Text('Apply Filters',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vipChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.maroon : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: active ? AppColors.maroon : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                color: active ? Colors.white : AppColors.mutedText,
                fontWeight:
                    active ? FontWeight.w600 : FontWeight.normal)),
      ),
    );
  }
}

// ── Stacked card deck ─────────────────────────────────────────────────────────

class _CardDeck extends StatefulWidget {
  final String myUid;
  final List<AppUser> users;
  final FirestoreService firestore;
  final bool isVip;
  final VoidCallback onVipRequired;

  const _CardDeck({
    required this.myUid,
    required this.users,
    required this.firestore,
    required this.isVip,
    required this.onVipRequired,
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
        vsync: this, duration: const Duration(milliseconds: 350));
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
      setState(() { _dragX = 0; _dragY = 0; });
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
    final rotationZ = slot == 1 ? 0.04 : slot == 2 ? -0.04 : 0.0;

    if (isFront) {
      final swipeAngle = (_dragX / 300).clamp(-0.4, 0.4);
      return Positioned(
        child: GestureDetector(
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          child: AnimatedBuilder(
            animation: _flyController,
            builder: (_, child) {
              final offset =
                  _isFlying ? _flyAnimation.value : Offset(_dragX, _dragY);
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
                isVip: widget.isVip,
                onVipRequired: widget.onVipRequired,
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
                isVip: widget.isVip,
                onVipRequired: widget.onVipRequired,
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
  final bool isVip;
  final VoidCallback onVipRequired;

  const _CardWithActions({
    required this.myUid,
    required this.user,
    required this.firestore,
    required this.isVip,
    required this.onVipRequired,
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
                    builder: (_) => UserProfileScreen(uid: user.uid)),
              ),
              onLike: () => firestore.toggleLike(myUid, user.uid),
              onFollow: () => firestore.toggleFollow(myUid, user.uid),
              onMessage: () {
                // Free users can only message mutual followers (friends)
                if (!isVip && !isFollowing) {
                  onVipRequired();
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ChatScreen(otherUser: user)),
                );
              },
            );
          },
        );
      },
    );
  }
}

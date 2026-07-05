import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _firestore = FirestoreService();
  late final Stream<AppUser?> _userStream;
  late final String _myUid;
  final _notifKey = GlobalKey();
  OverlayEntry? _notifOverlay;
  DateTime? _lastSeenLikesAt;
  DateTime? _lastSeenFollowersAt;

  @override
  void initState() {
    super.initState();
    _myUid = context.read<AppAuthProvider>().firebaseUser!.uid;
    _userStream = _firestore.watchUser(_myUid).map((u) {
      if (u != null) {
        _lastSeenLikesAt = u.lastSeenLikesAt;
        _lastSeenFollowersAt = u.lastSeenFollowersAt;
      }
      return u;
    });
  }

  void _toggleNotifications() {
    if (_notifOverlay != null) {
      _notifOverlay!.remove();
      _notifOverlay = null;
      setState(() {});
      return;
    }
    final box = _notifKey.currentContext!.findRenderObject() as RenderBox;
    final pos = box.localToGlobal(Offset.zero);
    _notifOverlay = OverlayEntry(
      builder: (_) => _NotificationDropdown(
        myUid: _myUid,
        firestore: _firestore,
        position: pos,
        iconSize: box.size,
        lastSeenLikesAt: _lastSeenLikesAt,
        lastSeenFollowersAt: _lastSeenFollowersAt,
        onClose: () {
          _notifOverlay?.remove();
          _notifOverlay = null;
          setState(() {});
        },
      ),
    );
    Overlay.of(context).insert(_notifOverlay!);
    setState(() {});
  }

  @override
  void dispose() {
    _notifOverlay?.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _userStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(child: Text('ERROR: ${snapshot.error}', style: const TextStyle(color: Colors.red))),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: CircularProgressIndicator(color: AppColors.pink)),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: CircularProgressIndicator(color: AppColors.pink)),
          );
        }

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              // ── Hero header ──────────────────────────────────────────
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                backgroundColor: AppColors.maroon,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      user.photoUrl.isNotEmpty
                          ? Image.network(user.photoUrl, fit: BoxFit.cover)
                          : Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [AppColors.maroon, Color(0xFF6B0040)],
                                ),
                              ),
                            ),
                      // Bottom gradient
                      Positioned(
                        bottom: 0, left: 0, right: 0, height: 120,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                AppColors.maroon.withValues(alpha: 0.9),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Name overlay
                      Positioned(
                        bottom: 20, left: 20, right: 20,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              user.fullName.isNotEmpty ? user.fullName : user.username,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                            ),
                            Text('@${user.username}',
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7), fontSize: 14)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  IconButton(
                    key: _notifKey,
                    icon: Icon(
                      Icons.notifications_outlined,
                      color: _notifOverlay != null ? AppColors.pink : AppColors.maroon,
                    ),
                    onPressed: _toggleNotifications,
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.edit_rounded,
                      color: AppColors.maroon,
                    ),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => EditProfileScreen(user: user))),
                  ),
                ],
              ),

              // ── Body ─────────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Stats
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: softShadow(),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _stat('Likes', user.likesCount),
                            _divider(),
                            _stat('Followers', user.followersCount),
                            _divider(),
                            _stat('Following', user.followingCount),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Bio
                      if (user.bio.isNotEmpty) ...[
                        const Text('About',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.maroon)),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: softShadow(),
                          ),
                          child: Text(user.bio,
                              style: const TextStyle(color: AppColors.mutedText, height: 1.5)),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Info chips
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          if (user.age != null) _infoChip(Icons.cake_outlined, '${user.age} yrs'),
                          if (user.city.isNotEmpty) _infoChip(Icons.location_on_outlined, user.city),
                          if (user.occupation.isNotEmpty) _infoChip(Icons.work_outline, user.occupation),
                          if (user.hobby.isNotEmpty) _infoChip(Icons.star_outline_rounded, user.hobby),
                          if (user.status.isNotEmpty) _infoChip(Icons.favorite_outline_rounded, user.status),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // Logout
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.logout_rounded, color: AppColors.maroon),
                          label: const Text('Logout',
                              style: TextStyle(color: AppColors.maroon, fontWeight: FontWeight.w600)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.maroon, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () => context.read<AppAuthProvider>().signOut(),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _stat(String label, int value) {
    return Column(
      children: [
        Text('$value',
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.maroon)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: AppColors.mutedText, fontSize: 12)),
      ],
    );
  }

  Widget _divider() => Container(width: 1, height: 36, color: const Color(0xFFEDD5E0));

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: softShadow(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.pink),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.maroon, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// ── Notification dropdown overlay ────────────────────────────────────────────
class _NotificationDropdown extends StatefulWidget {
  final String myUid;
  final FirestoreService firestore;
  final Offset position;
  final Size iconSize;
  final VoidCallback onClose;
  final DateTime? lastSeenLikesAt;
  final DateTime? lastSeenFollowersAt;
  const _NotificationDropdown({
    required this.myUid,
    required this.firestore,
    required this.position,
    required this.iconSize,
    required this.onClose,
    this.lastSeenLikesAt,
    this.lastSeenFollowersAt,
  });

  @override
  State<_NotificationDropdown> createState() => _NotificationDropdownState();
}

class _NotificationDropdownState extends State<_NotificationDropdown> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Mark likes as seen immediately when dropdown opens on likes tab
    widget.firestore.markLikesSeen(widget.myUid);
  }

  void _switchTab(int idx) {
    setState(() => _tab = idx);
    if (idx == 0) widget.firestore.markLikesSeen(widget.myUid);
    if (idx == 1) widget.firestore.markFollowersSeen(widget.myUid);
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    const dropW = 300.0;
    final left = (widget.position.dx + dropW > screenW)
        ? screenW - dropW - 8
        : widget.position.dx;
    final top = widget.position.dy + widget.iconSize.height + 4;

    return Stack(
      children: [
        // Dismiss on tap outside
        Positioned.fill(child: GestureDetector(onTap: widget.onClose, behavior: HitTestBehavior.translucent)),
        Positioned(
          left: left,
          top: top,
          width: dropW,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(16),
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tabs
                Row(
                  children: [
                    _tabBtn('Likes', 0),
                    _tabBtn('New Followers', 1),
                  ],
                ),
                const Divider(height: 1),
                SizedBox(
                  height: 260,
                  child: _tab == 0
                      ? _UserList(
                          stream: widget.firestore.watchLikedBy(widget.myUid, seenBefore: widget.lastSeenLikesAt),
                          emptyMsg: 'No new likes')
                      : _UserList(
                          stream: widget.firestore.watchFollowers(widget.myUid, seenBefore: widget.lastSeenFollowersAt),
                          emptyMsg: 'No new followers'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _tabBtn(String label, int idx) {
    final selected = _tab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchTab(idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? AppColors.pink : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: selected ? AppColors.pink : AppColors.mutedText,
            ),
          ),
        ),
      ),
    );
  }
}

class _UserList extends StatelessWidget {
  final Stream<List<AppUser>> stream;
  final String emptyMsg;
  const _UserList({required this.stream, required this.emptyMsg});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppUser>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.pink));
        }
        final users = snap.data ?? [];
        if (users.isEmpty) {
          return Center(child: Text(emptyMsg, style: const TextStyle(color: AppColors.mutedText)));
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemCount: users.length,
          separatorBuilder: (_, _) => const Divider(height: 1, indent: 56),
          itemBuilder: (_, i) {
            final u = users[i];
            return ListTile(
              dense: true,
              leading: CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.maroon.withValues(alpha: 0.1),
                backgroundImage: u.photoUrl.isNotEmpty ? NetworkImage(u.photoUrl) : null,
                child: u.photoUrl.isEmpty
                    ? Text(u.fullName.isNotEmpty ? u.fullName[0].toUpperCase() : '?',
                        style: const TextStyle(color: AppColors.maroon, fontSize: 12))
                    : null,
              ),
              title: Text(u.fullName.isNotEmpty ? u.fullName : u.username,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: Text('@${u.username}',
                  style: const TextStyle(fontSize: 11, color: AppColors.mutedText)),
            );
          },
        );
      },
    );
  }
}

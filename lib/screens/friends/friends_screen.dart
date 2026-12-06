import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../chat/chat_screen.dart';
import '../profile/user_profile_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> with SingleTickerProviderStateMixin {
  late final FirestoreService _firestore;
  late final String _myUid;
  late final TabController _tabController;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _firestore = FirestoreService();
    _myUid = context.read<AppAuthProvider>().firebaseUser!.uid;
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showMenu(BuildContext context, AppUser user, {bool canFollow = false}) {
    final RenderBox button = context.findRenderObject() as RenderBox;
    final RenderBox overlay = Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<String>(
      context: context,
      position: position,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 8,
      items: [
        const PopupMenuItem(value: 'profile', child: Row(
          children: [
            Icon(Icons.person_outline, color: AppColors.maroon, size: 20),
            SizedBox(width: 12),
            Text('See Profile'),
          ],
        )),
        const PopupMenuItem(value: 'message', child: Row(
          children: [
            Icon(Icons.chat_bubble_outline, color: AppColors.pink, size: 20),
            SizedBox(width: 12),
            Text('Message'),
          ],
        )),
        if (canFollow)
          const PopupMenuItem(value: 'follow', child: Row(
            children: [
              Icon(Icons.person_add_outlined, color: AppColors.maroon, size: 20),
              SizedBox(width: 12),
              Text('Follow Back'),
            ],
          )),
      ],
    ).then((value) {
      if (!context.mounted) return;
      if (value == 'profile') {
        Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(uid: user.uid)));
      } else if (value == 'message') {
        Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(otherUser: user)));
      } else if (value == 'follow') {
        _firestore.toggleFollow(_myUid, user.uid);
      }
    });
  }

  Widget _buildList(Stream<List<AppUser>> stream, String emptyMsg, {bool canFollow = false}) {
    return StreamBuilder<List<AppUser>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.pink));
        }
        var users = snapshot.data ?? [];
        if (_query.isNotEmpty) {
          users = users
              .where((u) => u.fullName.toLowerCase().contains(_query) || u.username.toLowerCase().contains(_query))
              .toList();
        }
        if (users.isEmpty) {
          return Center(child: Text(emptyMsg, style: const TextStyle(color: AppColors.mutedText), textAlign: TextAlign.center));
        }
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: softShadow(),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: users.length,
            separatorBuilder: (_, _) => const Divider(height: 1, indent: 80),
            itemBuilder: (context, i) {
              final user = users[i];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: glowShadow(blur: 10, spread: 1)),
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.maroon.withValues(alpha: 0.1),
                    backgroundImage: user.photoUrl.isNotEmpty ? NetworkImage(user.photoUrl) : null,
                    child: user.photoUrl.isEmpty
                        ? Text(user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
                            style: const TextStyle(color: AppColors.maroon, fontWeight: FontWeight.bold))
                        : null,
                  ),
                ),
                title: Text(
                  user.fullName.isNotEmpty ? user.fullName : user.username,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                ),
                subtitle: Text(
                  user.city.isNotEmpty ? user.city : user.username,
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
                trailing: Builder(
                  builder: (btnCtx) => GestureDetector(
                    onTap: () => _showMenu(btnCtx, user, canFollow: canFollow),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.maroon,
                        boxShadow: glowShadow(blur: 8, spread: 0),
                      ),
                      child: const Icon(Icons.more_vert, color: AppColors.pink, size: 20),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Friends', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.maroon)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search...',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                      ),
                      onChanged: (v) => setState(() => _query = v.toLowerCase()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.maroon, boxShadow: glowShadow(blur: 10, spread: 0)),
                    child: const Icon(Icons.search, color: AppColors.pink),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TabBar(
                controller: _tabController,
                labelColor: AppColors.maroon,
                unselectedLabelColor: AppColors.mutedText,
                indicatorColor: AppColors.pink,
                tabs: const [
                  Tab(text: 'Followers'),
                  Tab(text: 'Liked You'),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildList(
                      _firestore.watchFollowers(_myUid),
                      'Nobody follows you yet.',
                      canFollow: true,
                    ),
                    _buildList(
                      _firestore.watchLikedBy(_myUid),
                      'Nobody has liked your profile yet.',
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
}

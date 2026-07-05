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

class _FriendsScreenState extends State<FriendsScreen> {
  late final FirestoreService _firestore;
  late final Stream<List<AppUser>> _friendsStream;
  late final String _myUid;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _firestore = FirestoreService();
    _myUid = context.read<AppAuthProvider>().firebaseUser!.uid;
    _friendsStream = _firestore.watchFriends(_myUid);
  }

  void _showMenu(BuildContext context, AppUser friend) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.person_outline, color: AppColors.maroon),
              title: const Text('See Profile'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(uid: friend.uid)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline, color: AppColors.pink),
              title: const Text('Message'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(otherUser: friend)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_remove_outlined, color: Colors.red),
              title: const Text('Remove Friend', style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(context);
                await _firestore.toggleFollow(_myUid, friend.uid);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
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
              // Search bar
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search friends...',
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
              Expanded(
                child: StreamBuilder<List<AppUser>>(
                  stream: _friendsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppColors.pink));
                    }
                    var friends = snapshot.data ?? [];
                    if (_query.isNotEmpty) {
                      friends = friends
                          .where((f) => f.fullName.toLowerCase().contains(_query) || f.username.toLowerCase().contains(_query))
                          .toList();
                    }
                    if (friends.isEmpty) {
                      return const Center(child: Text('No friends yet — follow someone back from Home!', style: TextStyle(color: AppColors.mutedText)));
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
                        itemCount: friends.length,
                        separatorBuilder: (_, _) => const Divider(height: 1, indent: 80),
                        itemBuilder: (context, i) {
                          final friend = friends[i];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: glowShadow(blur: 10, spread: 1),
                              ),
                              child: CircleAvatar(
                                radius: 28,
                                backgroundColor: AppColors.maroon.withValues(alpha: 0.1),
                                backgroundImage: friend.photoUrl.isNotEmpty ? NetworkImage(friend.photoUrl) : null,
                                child: friend.photoUrl.isEmpty
                                    ? Text(friend.fullName.isNotEmpty ? friend.fullName[0].toUpperCase() : '?',
                                        style: const TextStyle(color: AppColors.maroon, fontWeight: FontWeight.bold))
                                    : null,
                              ),
                            ),
                            title: Text(
                              friend.fullName.isNotEmpty ? friend.fullName : friend.username,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                            ),
                            subtitle: Text(
                              friend.city.isNotEmpty ? friend.city : friend.username,
                              style: const TextStyle(color: AppColors.mutedText, fontSize: 13),
                            ),
                            trailing: GestureDetector(
                              onTap: () => _showMenu(context, friend),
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
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/primary_button.dart';
import '../chat/chat_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final String uid;
  const UserProfileScreen({super.key, required this.uid});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final _firestore = FirestoreService();
  late final String _myUid;
  late final Stream<AppUser?> _userStream;

  @override
  void initState() {
    super.initState();
    _myUid = context.read<AppAuthProvider>().firebaseUser!.uid;
    _userStream = _firestore.watchUser(widget.uid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: StreamBuilder<AppUser?>(
        stream: _userStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(child: Text('ERROR: ${snapshot.error}', style: const TextStyle(color: Colors.red))),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.pink));
          }
          final user = snapshot.data;
          if (user == null) {
            return const Center(child: CircularProgressIndicator(color: AppColors.pink));
          }
          return ListView(
            padding: const EdgeInsets.all(0),
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: glowShadow()),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: user.photoUrl.isNotEmpty
                          ? Image.network(user.photoUrl, fit: BoxFit.cover)
                          : Container(color: AppColors.maroon.withValues(alpha: 0.08), child: const Icon(Icons.person, size: 100, color: AppColors.maroon)),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.fullName.isNotEmpty ? user.fullName : user.username,
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                          if (user.bio.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(user.bio),
                          ],
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    _factsList(user),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: StreamBuilder<bool>(
                  stream: _firestore.watchIsFollowing(_myUid, widget.uid),
                  builder: (context, followSnap) {
                    final isFollowing = followSnap.data ?? false;
                    return StreamBuilder<bool>(
                      stream: _firestore.watchHasLiked(_myUid, widget.uid),
                      builder: (context, likeSnap) {
                        final isLiked = likeSnap.data ?? false;
                        return Row(
                          children: [
                            Expanded(
                              child: PrimaryButton(
                                icon: isFollowing ? Icons.person_remove : Icons.person_add,
                                label: isFollowing ? 'Following' : 'Add Friend',
                                onPressed: () => _firestore.toggleFollow(_myUid, widget.uid),
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              onPressed: () => _firestore.toggleLike(_myUid, widget.uid),
                              icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border, color: AppColors.pink, size: 30),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: PrimaryButton(
                  outlined: true,
                  icon: Icons.chat_bubble_outline,
                  label: 'Message',
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(otherUser: user))),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _factsList(AppUser user) {
    final facts = <String>[
      if (user.age != null) 'Age: ${user.age}',
      if (user.sex.isNotEmpty) 'Sex: ${user.sex}',
      if (user.status.isNotEmpty) 'Status: ${user.status}',
      if (user.city.isNotEmpty) 'Location: ${user.city}',
      if (user.occupation.isNotEmpty) 'Occupation: ${user.occupation}',
    ];
    if (facts.isEmpty) return const SizedBox.shrink();
    return Column(
      children: facts
          .map((f) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Align(alignment: Alignment.centerLeft, child: Text(f)),
              ))
          .toList(),
    );
  }
}

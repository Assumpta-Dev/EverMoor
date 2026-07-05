import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../chat/chat_list_screen.dart';
import '../friends/friends_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import 'home_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  late final FirestoreService _firestore;
  late final String _myUid;

  @override
  void initState() {
    super.initState();
    _firestore = FirestoreService();
    _myUid = context.read<AppAuthProvider>().firebaseUser!.uid;
  }

  final _screens = const [
    HomeScreen(),
    FriendsScreen(),
    ChatListScreen(),
    ProfileScreen(),
    SettingsScreen(),
  ];

  static const _items = [
    (icon: Icons.home_outlined,      active: Icons.home_rounded,          label: 'Home'),
    (icon: Icons.people_outline,     active: Icons.people_rounded,        label: 'Friends'),
    (icon: Icons.chat_bubble_outline,active: Icons.chat_bubble_rounded,   label: 'Messages'),
    (icon: Icons.person_outline,     active: Icons.person_rounded,        label: 'Profile'),
    (icon: Icons.settings_outlined,  active: Icons.settings_rounded,      label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.maroon,
          boxShadow: [
            BoxShadow(
              color: AppColors.maroon.withValues(alpha: 0.5),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_items.length, (i) {
                final item = _items[i];
                final selected = _index == i;
                return GestureDetector(
                  onTap: () => setState(() => _index = i),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.pink.withValues(alpha: 0.18) : Colors.transparent,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              selected ? item.active : item.icon,
                              color: selected ? AppColors.pink : Colors.white54,
                              size: 24,
                            ),
                            // Unread badge on Messages tab (index 2)
                            if (i == 2)
                              StreamBuilder<int>(
                                stream: _firestore.watchUnreadChatsCount(_myUid),
                                builder: (_, snap) {
                                  final count = snap.data ?? 0;
                                  if (count == 0) return const SizedBox.shrink();
                                  return Positioned(
                                    top: -4,
                                    right: -6,
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(
                                        color: AppColors.pink,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                      child: Text(
                                        count > 99 ? '99+' : '$count',
                                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          style: TextStyle(
                            color: selected ? AppColors.pink : Colors.white54,
                            fontSize: 10,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

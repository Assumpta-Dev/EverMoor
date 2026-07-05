import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/app_user.dart';

class UserListTile extends StatelessWidget {
  final AppUser user;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const UserListTile({
    super.key,
    required this.user,
    required this.onTap,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        radius: 28,
        backgroundColor: AppColors.maroon.withValues(alpha: 0.1),
        backgroundImage: user.photoUrl.isNotEmpty ? NetworkImage(user.photoUrl) : null,
        child: user.photoUrl.isEmpty
            ? Text(
                user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
                style: const TextStyle(color: AppColors.maroon, fontWeight: FontWeight.bold),
              )
            : null,
      ),
      title: Text(
        user.fullName.isNotEmpty ? user.fullName : user.username,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: subtitle != null
          ? Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis)
          : null,
      trailing: trailing,
    );
  }
}

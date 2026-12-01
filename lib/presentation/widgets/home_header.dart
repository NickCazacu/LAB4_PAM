import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/user_profile.dart';
import 'network_avatar.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.user,
    required this.hasUnreadNotifications,
    this.onNotificationsPressed,
  });

  final UserProfile user;
  final bool hasUnreadNotifications;
  final VoidCallback? onNotificationsPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        NetworkAvatar(url: user.avatarUrl, fallbackText: user.name, size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.greeting, style: textTheme.titleLarge),
              const SizedBox(height: 2),
              Text(user.subtitle, style: textTheme.bodySmall),
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: IconButton(
            tooltip: 'Notifications',
            onPressed: onNotificationsPressed,
            icon: Badge(
              isLabelVisible: hasUnreadNotifications,
              backgroundColor: AppColors.coral,
              smallSize: 8,
              child: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

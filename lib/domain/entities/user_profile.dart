import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.avatarUrl,
    this.hasUnreadNotifications = false,
  });

  final String id;
  final String name;
  final String subtitle;
  final String avatarUrl;
  final bool hasUnreadNotifications;

  String get greeting => 'Hi, $name';

  @override
  List<Object?> get props => [
    id,
    name,
    subtitle,
    avatarUrl,
    hasUnreadNotifications,
  ];
}

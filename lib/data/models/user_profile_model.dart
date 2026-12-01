import '../../domain/entities/user_profile.dart';
import 'json_reader.dart';

/// DTO for the `user` object of `GET /feed` (plus `notifications.hasUnread`).
///
/// ```json
/// "user": {"name": "Jonathan", "greeting": "Hi, Jonathan",
///          "subtitle": "May you always be healthy!", "avatarUrl": "..."}
/// ```
class UserProfileModel {
  const UserProfileModel({
    required this.name,
    required this.subtitle,
    required this.avatarUrl,
    required this.hasUnreadNotifications,
  });

  /// The API has a single (current) user without an id.
  static const currentUserId = 'me';

  final String name;
  final String subtitle;
  final String avatarUrl;
  final bool hasUnreadNotifications;

  factory UserProfileModel.fromJson(
    Map<String, dynamic> json, {
    bool hasUnreadNotifications = false,
  }) => UserProfileModel(
    name: json.require<String>('name'),
    subtitle: json.string('subtitle'),
    avatarUrl: json.string('avatarUrl'),
    hasUnreadNotifications: hasUnreadNotifications,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'greeting': 'Hi, $name',
    'subtitle': subtitle,
    'avatarUrl': avatarUrl,
  };

  UserProfile toEntity() => UserProfile(
    id: currentUserId,
    name: name,
    subtitle: subtitle,
    avatarUrl: avatarUrl,
    hasUnreadNotifications: hasUnreadNotifications,
  );
}

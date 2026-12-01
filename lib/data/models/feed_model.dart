import 'appointment_model.dart';
import 'doctor_model.dart';
import 'health_service_model.dart';
import 'json_reader.dart';
import 'user_profile_model.dart';

/// DTO for the whole response of `GET /feed` (the Home screen).
///
/// ```json
/// {"user": {...}, "notifications": {"hasUnread": true},
///  "search": {"hint": "Search something"}, "appointment": {...},
///  "healthServices": [...], "nearbyDoctors": [...]}
/// ```
class FeedModel {
  const FeedModel({
    required this.user,
    required this.healthServices,
    required this.nearbyDoctors,
    this.appointment,
  });

  final UserProfileModel user;
  final List<HealthServiceModel> healthServices;
  final List<DoctorModel> nearbyDoctors;
  final AppointmentModel? appointment;

  factory FeedModel.fromJson(Map<String, dynamic> json) {
    final notifications =
        json.optional<Map<String, dynamic>>('notifications') ?? const {};
    final doctors = json.list('nearbyDoctors', DoctorModel.fromJson);
    final appointment = json.optional<Map<String, dynamic>>('appointment');
    return FeedModel(
      user: UserProfileModel.fromJson(
        json.object('user'),
        hasUnreadNotifications:
            notifications.optional<bool>('hasUnread') ?? false,
      ),
      healthServices: json.list('healthServices', HealthServiceModel.fromJson),
      nearbyDoctors: doctors,
      appointment: appointment == null
          ? null
          : AppointmentModel.fromFeedJson(
              appointment,
              doctorId: _doctorIdFor(appointment, doctors),
            ),
    );
  }

  Map<String, dynamic> toJson() => {
    'user': user.toJson(),
    'notifications': {'hasUnread': user.hasUnreadNotifications},
    if (appointment != null) 'appointment': appointment!.toFeedJson(),
    'healthServices': [for (final s in healthServices) s.toJson()],
    'nearbyDoctors': [for (final d in nearbyDoctors) d.toJson()],
  };

  /// The appointment's doctor has no id in the API: reuse the id of the
  /// nearby doctor with the same name, otherwise build one from the name
  /// ("Dr. Richar Kandowen" -> "dr-richar-kandowen").
  static String _doctorIdFor(
    Map<String, dynamic> appointment,
    List<DoctorModel> doctors,
  ) {
    final doctor = appointment.optional<Map<String, dynamic>>('doctor');
    final name = doctor?.string('name') ?? '';
    final match = doctors.where((d) => d.name == name).firstOrNull;
    if (match != null) return match.id;
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'appointment-doctor' : slug;
  }
}

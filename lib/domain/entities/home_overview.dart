import 'package:equatable/equatable.dart';

import 'appointment.dart';
import 'doctor.dart';
import 'health_service.dart';
import 'user_profile.dart';

/// All data shown on the Home screen, assembled from several API calls.
class HomeOverview extends Equatable {
  const HomeOverview({
    required this.user,
    required this.healthServices,
    required this.doctors,
    this.upcomingAppointment,
  });

  final UserProfile user;
  final List<HealthService> healthServices;
  final List<Doctor> doctors;
  final Appointment? upcomingAppointment;

  @override
  List<Object?> get props => [
    user,
    healthServices,
    doctors,
    upcomingAppointment,
  ];
}

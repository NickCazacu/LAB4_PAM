import '../../core/utils/result.dart';
import '../entities/entities.dart';
import '../repositories/appointment_repository.dart';
import '../repositories/doctor_repository.dart';
import '../repositories/profile_repository.dart';

/// Loads everything the Home screen needs.
///
/// The four repository calls run **in parallel** (`Future.wait` on a
/// record), then the results are combined into one [HomeOverview]. If any
/// call fails, the first failure is returned.
class GetHomeOverview {
  GetHomeOverview({
    required ProfileRepository profileRepository,
    required DoctorRepository doctorRepository,
    required AppointmentRepository appointmentRepository,
    DateTime Function()? clock,
  }) : _profiles = profileRepository,
       _doctors = doctorRepository,
       _appointments = appointmentRepository,
       _clock = clock ?? DateTime.now;

  final ProfileRepository _profiles;
  final DoctorRepository _doctors;
  final AppointmentRepository _appointments;
  final DateTime Function() _clock;

  Future<Result<HomeOverview>> call() async {
    final (profile, services, doctors, appointments) = await (
      _profiles.getProfile(),
      _doctors.getHealthServices(),
      _doctors.getDoctors(),
      _appointments.getAppointments(),
    ).wait;

    return switch ((profile, services, doctors, appointments)) {
      (
        Ok(value: final user),
        Ok(value: final services),
        Ok(value: final doctors),
        Ok(value: final appointments),
      ) =>
        Ok(
          HomeOverview(
            user: user,
            healthServices: services,
            doctors: doctors,
            upcomingAppointment: _nextAppointment(appointments),
          ),
        ),
      _ => Err(
        [
          profile,
          services,
          doctors,
          appointments,
        ].whereType<Err<Object?>>().first.failure,
      ),
    };
  }

  /// Business rule: the card shows the earliest appointment from today on;
  /// when there is none, the most recent past one.
  Appointment? _nextAppointment(List<Appointment> all) {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final sorted = [...all]..sort((a, b) => a.date.compareTo(b.date));
    return sorted.where((a) => !a.date.isBefore(today)).firstOrNull ??
        sorted.lastOrNull;
  }
}

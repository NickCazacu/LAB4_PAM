import '../../core/utils/result.dart';
import '../entities/entities.dart';

/// Contract of the domain layer; implemented in the data layer.
abstract interface class AppointmentRepository {
  Future<Result<List<Appointment>>> getAppointments();

  /// Books [doctor] on the chosen [date] and [time] slots.
  Future<Result<Appointment>> bookAppointment({
    required Doctor doctor,
    required Slot date,
    required Slot time,
  });
}

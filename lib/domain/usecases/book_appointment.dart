import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../entities/appointment.dart';
import '../entities/doctor_details.dart';
import '../repositories/appointment_repository.dart';

/// Books a visit. Validates the choice first, so an invalid or already
/// taken slot never reaches the repository.
class BookAppointment {
  const BookAppointment(this._repository);

  final AppointmentRepository _repository;

  Future<Result<Appointment>> call({
    required DoctorDetails details,
    required String dateId,
    required String timeId,
  }) async {
    final date = details.dates.where((d) => d.id == dateId).firstOrNull;
    final time = details.workingHours.where((h) => h.id == timeId).firstOrNull;
    if (date == null || time == null) {
      return const Err(UnexpectedFailure('Please choose a date and a time.'));
    }
    if (!details.isAvailable(dateId: dateId, timeId: timeId)) {
      return const Err(
        ServerFailure('This time slot is already booked', statusCode: 409),
      );
    }
    return _repository.bookAppointment(
      doctor: details.doctor,
      date: date,
      time: time,
    );
  }
}

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/appointment_repository.dart';
import '../datasources/medical_local_data_source.dart';
import '../datasources/medical_remote_data_source.dart';
import '../models/appointment_model.dart';
import '../models/date_time_text.dart';
import 'guard.dart';

class AppointmentRepositoryImpl implements AppointmentRepository {
  AppointmentRepositoryImpl(
    this._remote,
    this._local, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final MedicalRemoteDataSource _remote;
  final MedicalLocalDataSource _local;
  final DateTime Function() _clock;

  /// Length of a booked visit.
  static const visitMinutes = 30;

  /// `appointment` of GET /feed plus the appointments booked in the app.
  @override
  Future<Result<List<Appointment>>> getAppointments() => guard(() async {
    final feed = await _remote.fetchFeed();
    return [
      if (feed.appointment != null) feed.appointment!.toEntity(),
      for (final m in _local.appointments) m.toEntity(),
    ];
  });

  /// The API is read-only, so the appointment is stored locally.
  @override
  Future<Result<Appointment>> bookAppointment({
    required Doctor doctor,
    required Slot date,
    required Slot time,
  }) async {
    final taken = _local.appointments.any(
      (a) =>
          a.doctorId == doctor.id &&
          a.dateSlotId == date.id &&
          a.timeSlotId == time.id,
    );
    if (taken) {
      return const Err(
        ServerFailure('This time slot is already booked', statusCode: 409),
      );
    }
    return guard(() async {
      final model = AppointmentModel(
        id: 'local-${_local.appointments.length + 1}',
        // "Sun 4" -> the next Sunday that falls on the 4th.
        date: DateTimeText.resolveDayLabel(date.label, _clock()),
        startTime: time.label,
        endTime: DateTimeText.addMinutes(time.label, visitMinutes),
        doctorId: doctor.id,
        doctorName: doctor.name,
        doctorSpecialty: doctor.specialty,
        doctorAvatarUrl: doctor.avatarUrl,
        dateSlotId: date.id,
        timeSlotId: time.id,
      );
      await _local.saveAppointment(model);
      return model.toEntity();
    });
  }
}

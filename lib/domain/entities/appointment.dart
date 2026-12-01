import 'package:equatable/equatable.dart';

/// Short doctor info embedded in an appointment.
class AppointmentDoctor extends Equatable {
  const AppointmentDoctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.avatarUrl,
  });

  final String id;
  final String name;
  final String specialty;
  final String avatarUrl;

  @override
  List<Object?> get props => [id, name, specialty, avatarUrl];
}

/// A booked visit.
class Appointment extends Equatable {
  const Appointment({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.doctor,
  });

  final String id;

  /// Day of the visit (time of day is ignored).
  final DateTime date;
  final String startTime;
  final String endTime;
  final AppointmentDoctor doctor;

  String get timeRange => endTime.isEmpty ? startTime : '$startTime - $endTime';

  @override
  List<Object?> get props => [id, date, startTime, endTime, doctor];
}

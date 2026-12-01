import '../../domain/entities/entities.dart';
import 'date_time_text.dart';
import 'json_reader.dart';

/// An appointment: either the `appointment` object of `GET /feed`, or one
/// booked in the app (stored by `MedicalLocalDataSource`).
///
/// ```json
/// "appointment": {"title": "Appointment", "date": "22 October, 2023",
///   "time": "08:00 AM - 10.30 AM",
///   "doctor": {"name": "Dr. Richar Kandowen",
///              "specialty": "Child Specialist", "avatarUrl": "..."}}
/// ```
class AppointmentModel {
  const AppointmentModel({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialty,
    required this.doctorAvatarUrl,
    this.dateSlotId,
    this.timeSlotId,
  });

  /// Id given to the appointment that comes from the API (it has none).
  static const feedAppointmentId = 'feed-appointment';

  final String id;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialty;
  final String doctorAvatarUrl;

  /// Booking-screen slots used to create it (only for appointments booked in
  /// the app); they mark the slot as taken on the details screen.
  final String? dateSlotId;
  final String? timeSlotId;

  /// [doctorId] is resolved by the caller: the API sends only the doctor's
  /// name, see `FeedModel`.
  factory AppointmentModel.fromFeedJson(
    Map<String, dynamic> json, {
    required String doctorId,
  }) {
    final doctor = json.object('doctor');
    final (start, end) = DateTimeText.splitTimeRange(json.string('time'));
    return AppointmentModel(
      id: feedAppointmentId,
      date: DateTimeText.parseLongDate(json.require<String>('date')),
      startTime: start,
      endTime: end,
      doctorId: doctorId,
      doctorName: doctor.require<String>('name'),
      doctorSpecialty: doctor.string('specialty'),
      doctorAvatarUrl: doctor.string('avatarUrl'),
    );
  }

  Map<String, dynamic> toFeedJson() => {
    'title': 'Appointment',
    'date': '${date.day} ${_monthNames[date.month - 1]}, ${date.year}',
    'time': endTime.isEmpty ? startTime : '$startTime - $endTime',
    'doctor': {
      'name': doctorName,
      'specialty': doctorSpecialty,
      'avatarUrl': doctorAvatarUrl,
    },
  };

  Appointment toEntity() => Appointment(
    id: id,
    date: date,
    startTime: startTime,
    endTime: endTime,
    doctor: AppointmentDoctor(
      id: doctorId,
      name: doctorName,
      specialty: doctorSpecialty,
      avatarUrl: doctorAvatarUrl,
    ),
  );

  /// The appointment's doctor as a [Doctor] (address unknown).
  Doctor toDoctorEntity({bool isFavorite = false}) => Doctor(
    id: doctorId,
    name: doctorName,
    specialty: doctorSpecialty,
    address: '',
    distanceMeters: 0,
    avatarUrl: doctorAvatarUrl,
    isFavorite: isFavorite,
  );

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
}

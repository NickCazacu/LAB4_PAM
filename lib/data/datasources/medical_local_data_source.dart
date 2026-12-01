import '../models/appointment_model.dart';

/// Data the user creates in the app.
///
/// The REST API is read-only (it only answers GET requests), so favorites
/// and new appointments cannot be sent to it; they are kept here, in memory,
/// for as long as the app is running.
abstract interface class MedicalLocalDataSource {
  /// The user's choice for [doctorId], or `null` if they never changed it
  /// (then the `isFavorite` value from the API is used).
  bool? favoriteOverride(String doctorId);

  Future<void> saveFavorite(String doctorId, {required bool value});

  List<AppointmentModel> get appointments;

  Future<void> saveAppointment(AppointmentModel appointment);
}

class InMemoryMedicalLocalDataSource implements MedicalLocalDataSource {
  final _favorites = <String, bool>{};
  final _appointments = <AppointmentModel>[];

  @override
  bool? favoriteOverride(String doctorId) => _favorites[doctorId];

  @override
  Future<void> saveFavorite(String doctorId, {required bool value}) async {
    _favorites[doctorId] = value;
  }

  @override
  List<AppointmentModel> get appointments => List.unmodifiable(_appointments);

  @override
  Future<void> saveAppointment(AppointmentModel appointment) async {
    _appointments.add(appointment);
  }
}

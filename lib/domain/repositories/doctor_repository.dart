import '../../core/utils/result.dart';
import '../entities/entities.dart';

/// Contract of the domain layer; implemented in the data layer.
abstract interface class DoctorRepository {
  Future<Result<List<HealthService>>> getHealthServices();

  Future<Result<List<Doctor>>> getDoctors();

  Future<Result<DoctorDetails>> getDoctorDetails(String doctorId);

  /// Saves the favorite flag and returns the updated doctor.
  Future<Result<Doctor>> setFavorite(String doctorId, {required bool value});
}

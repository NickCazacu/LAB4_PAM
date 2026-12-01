import '../../core/utils/result.dart';
import '../entities/doctor.dart';
import '../repositories/doctor_repository.dart';

/// Marks / unmarks a doctor as favorite.
class SetFavorite {
  const SetFavorite(this._repository);

  final DoctorRepository _repository;

  Future<Result<Doctor>> call(String doctorId, {required bool value}) =>
      _repository.setFavorite(doctorId, value: value);
}

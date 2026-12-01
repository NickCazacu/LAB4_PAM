import '../../core/utils/result.dart';
import '../entities/doctor_details.dart';
import '../repositories/doctor_repository.dart';

class GetDoctorDetails {
  const GetDoctorDetails(this._repository);

  final DoctorRepository _repository;

  Future<Result<DoctorDetails>> call(String doctorId) =>
      _repository.getDoctorDetails(doctorId);
}

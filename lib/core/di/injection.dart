import 'package:http/http.dart' as http;

import '../../data/datasources/medical_local_data_source.dart';
import '../../data/datasources/medical_remote_data_source.dart';
import '../../data/repositories/appointment_repository_impl.dart';
import '../../data/repositories/doctor_repository_impl.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/repositories/appointment_repository.dart';
import '../../domain/repositories/doctor_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/usecases/book_appointment.dart';
import '../../domain/usecases/get_doctor_details.dart';
import '../../domain/usecases/get_home_overview.dart';
import '../../domain/usecases/set_favorite.dart';
import '../config/api_config.dart';
import '../network/api_client.dart';

/// Composition root: the only place where concrete classes are wired
/// together (manual dependency injection).
///
///   ApiClient -> RemoteDataSource ///                                   -> Repositories -> Use cases -> Cubits
///               LocalDataSource  /
class AppDependencies {
  AppDependencies({
    required ProfileRepository profileRepository,
    required DoctorRepository doctorRepository,
    required AppointmentRepository appointmentRepository,
    DateTime Function()? clock,
  }) : getHomeOverview = GetHomeOverview(
         profileRepository: profileRepository,
         doctorRepository: doctorRepository,
         appointmentRepository: appointmentRepository,
         clock: clock,
       ),
       getDoctorDetails = GetDoctorDetails(doctorRepository),
       setFavorite = SetFavorite(doctorRepository),
       bookAppointment = BookAppointment(appointmentRepository);

  /// Production wiring that talks to the real REST API.
  factory AppDependencies.remote({
    String baseUrl = ApiConfig.baseUrl,
    http.Client? httpClient,
    MedicalLocalDataSource? localDataSource,
    DateTime Function()? clock,
  }) {
    final client = ApiClient(
      baseUrl: baseUrl,
      httpClient: httpClient,
      timeout: ApiConfig.timeout,
    );
    final remote = MedicalRemoteDataSourceImpl(client);
    final local = localDataSource ?? InMemoryMedicalLocalDataSource();
    return AppDependencies(
      profileRepository: ProfileRepositoryImpl(remote),
      doctorRepository: DoctorRepositoryImpl(remote, local),
      appointmentRepository: AppointmentRepositoryImpl(
        remote,
        local,
        clock: clock,
      ),
      clock: clock,
    );
  }

  final GetHomeOverview getHomeOverview;
  final GetDoctorDetails getDoctorDetails;
  final SetFavorite setFavorite;
  final BookAppointment bookAppointment;
}

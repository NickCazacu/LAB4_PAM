import '../../core/utils/result.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/medical_remote_data_source.dart';
import 'guard.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remote);

  final MedicalRemoteDataSource _remote;

  /// `user` + `notifications` of GET /feed.
  @override
  Future<Result<UserProfile>> getProfile() =>
      guard(() async => (await _remote.fetchFeed()).user.toEntity());
}

import '../../core/utils/result.dart';
import '../entities/user_profile.dart';

/// Contract of the domain layer; implemented in the data layer.
abstract interface class ProfileRepository {
  Future<Result<UserProfile>> getProfile();
}

import '../../core/error/failures.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/doctor_repository.dart';
import '../datasources/medical_local_data_source.dart';
import '../datasources/medical_remote_data_source.dart';
import '../models/feed_model.dart';
import 'guard.dart';

class DoctorRepositoryImpl implements DoctorRepository {
  DoctorRepositoryImpl(this._remote, this._local);

  final MedicalRemoteDataSource _remote;
  final MedicalLocalDataSource _local;

  /// Health services rarely change, so they are fetched only once.
  List<HealthService>? _servicesCache;

  /// Last `/feed` response; used to find a doctor by id without a new
  /// request (the details endpoint does not depend on the doctor).
  FeedModel? _lastFeed;

  Future<FeedModel> _fetchFeed() async => _lastFeed = await _remote.fetchFeed();

  Future<FeedModel> _feed() async => _lastFeed ?? await _fetchFeed();

  /// `healthServices` of GET /feed.
  @override
  Future<Result<List<HealthService>>> getHealthServices() async {
    final cached = _servicesCache;
    if (cached != null) return Ok(cached);
    final result = await guard(
      () async => [
        for (final m in (await _fetchFeed()).healthServices) m.toEntity(),
      ],
    );
    if (result case Ok(:final value)) _servicesCache = value;
    return result;
  }

  /// `nearbyDoctors` of GET /feed, with the user's favorite choices applied.
  @override
  Future<Result<List<Doctor>>> getDoctors() => guard(
    () async => [
      for (final m in (await _fetchFeed()).nearbyDoctors)
        _withFavorite(m.toEntity()),
    ],
  );

  /// GET /feed/details, shown for the doctor with [doctorId].
  @override
  Future<Result<DoctorDetails>> getDoctorDetails(String doctorId) =>
      guard(() async {
        final feed = await _feed();
        final details = await _remote.fetchFeedDetails();
        final doctor =
            _findDoctor(feed, doctorId) ??
            _withFavorite(details.doctorEntity(doctorId));
        return details.toEntity(
          doctor: doctor,
          bookedSlots: {
            for (final a in _local.appointments)
              if (a.doctorId == doctorId &&
                  a.dateSlotId != null &&
                  a.timeSlotId != null)
                DoctorDetails.slotKey(a.dateSlotId!, a.timeSlotId!),
          },
        );
      });

  /// The API cannot store favorites, so they are saved locally.
  @override
  Future<Result<Doctor>> setFavorite(
    String doctorId, {
    required bool value,
  }) async {
    final Doctor? doctor;
    switch (await guard(_feed)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final feed):
        doctor = _findDoctor(feed, doctorId);
    }
    if (doctor == null) {
      return const Err(UnexpectedFailure('This doctor no longer exists.'));
    }
    final updated = doctor.copyWith(isFavorite: value);
    return guard(() async {
      await _local.saveFavorite(doctorId, value: value);
      return updated;
    });
  }

  /// A nearby doctor, or the doctor of the feed's appointment.
  Doctor? _findDoctor(FeedModel feed, String doctorId) {
    final nearby = feed.nearbyDoctors.where((d) => d.id == doctorId);
    if (nearby.isNotEmpty) return _withFavorite(nearby.first.toEntity());
    final appointment = feed.appointment;
    if (appointment != null && appointment.doctorId == doctorId) {
      return _withFavorite(appointment.toDoctorEntity());
    }
    return null;
  }

  Doctor _withFavorite(Doctor doctor) {
    final saved = _local.favoriteOverride(doctor.id);
    return saved == null ? doctor : doctor.copyWith(isFavorite: saved);
  }
}

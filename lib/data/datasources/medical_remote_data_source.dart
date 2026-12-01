import '../../core/network/api_client.dart';
import '../models/doctor_details_model.dart';
import '../models/feed_model.dart';
import '../models/json_reader.dart';

/// Talks to the MediCare REST API. Returns DTOs (models), throws
/// `AppException`s on errors.
abstract interface class MedicalRemoteDataSource {
  /// GET /feed - everything shown on the Home screen.
  Future<FeedModel> fetchFeed();

  /// GET /feed/details - the appointment details / booking screen.
  Future<DoctorDetailsModel> fetchFeedDetails();
}

class MedicalRemoteDataSourceImpl implements MedicalRemoteDataSource {
  MedicalRemoteDataSourceImpl(this._client);

  final ApiClient _client;

  /// Requests that are still running, by path. The Home screen asks the
  /// profile, services, doctors and appointments repositories at the same
  /// time, and all of them read `/feed`: callers that arrive while a request
  /// is in flight share it, so only **one** HTTP request is sent.
  final _inFlight = <String, Future<Object?>>{};

  @override
  Future<FeedModel> fetchFeed() =>
      _shared('/feed', (json) => FeedModel.fromJson(asJsonObject(json)));

  @override
  Future<DoctorDetailsModel> fetchFeedDetails() => _shared(
    '/feed/details',
    (json) => DoctorDetailsModel.fromJson(asJsonObject(json)),
  );

  Future<T> _shared<T>(String path, T Function(Object? json) parse) {
    final running = _inFlight[path];
    if (running != null) return running.then((value) => value as T);
    final request = _client.get(path).then<T>(parse);
    _inFlight[path] = request;
    // Forget the request once it finishes, so the next call (e.g. a
    // pull-to-refresh) sends a new one.
    // (The callback must not return the removed future: whenComplete would
    // wait for it and re-throw its error where nobody listens.)
    request.then<void>((_) {}, onError: (_) {}).whenComplete(() {
      _inFlight.remove(path);
    });
    return request;
  }
}

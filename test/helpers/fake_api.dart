import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab4_pam/core/di/injection.dart';

const testBaseUrl = 'http://test.local/lab2026/v2';

/// In-memory imitation of the REST API
/// (`https://test-api-jlbn.onrender.com/lab2026/v2`), built on [MockClient].
///
/// It answers with real responses saved in `test/fixtures/`, so tests
/// exercise the real ApiClient, data sources, models and repositories
/// without a network.
class FakeApi {
  FakeApi()
    : feed = _fixture('feed.json'),
      details = _fixture('feed_details.json');

  /// Body of `GET /feed`; tests may change it.
  final Map<String, dynamic> feed;

  /// Body of `GET /feed/details`; tests may change it.
  final Map<String, dynamic> details;

  /// Every request received, e.g. "GET /feed".
  final requests = <String>[];

  /// When set, every request fails with this exception (e.g. no network).
  Exception? networkError;

  /// When set, every request answers with this status code.
  int? forcedStatus;

  late final http.Client client = MockClient(_handle);

  AppDependencies dependencies({DateTime Function()? clock}) =>
      AppDependencies.remote(
        baseUrl: testBaseUrl,
        httpClient: client,
        clock: clock,
      );

  List<Map<String, dynamic>> get doctors =>
      (feed['nearbyDoctors'] as List).cast<Map<String, dynamic>>();

  set doctors(List<Map<String, dynamic>> value) =>
      feed['nearbyDoctors'] = value;

  void addDoctor({
    required String id,
    required String name,
    required String specialty,
    required String distance,
  }) => doctors.add({
    'id': id,
    'name': name,
    'specialty': specialty,
    'distance': distance,
    'avatarUrl': '',
    'isFavorite': false,
  });

  Future<http.Response> _handle(http.Request request) async {
    final path = request.url.path.replaceFirst('/lab2026/v2', '');
    requests.add('${request.method} $path');
    if (networkError != null) throw networkError!;
    if (forcedStatus != null) {
      return _json({'error': 'Forced error'}, forcedStatus!);
    }
    return switch ((request.method, path)) {
      ('GET', '/feed') => _json(feed),
      ('GET', '/feed/details') => _json(details),
      _ => _json({'error': 'Not found'}, 404),
    };
  }

  static Map<String, dynamic> _fixture(String name) =>
      jsonDecode(File('test/fixtures/$name').readAsStringSync())
          as Map<String, dynamic>;

  static http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

/// Widget tests have no network: blank icon/avatar URLs make widgets use
/// their offline fallbacks instead of failing downloads.
void stripRemoteImages(FakeApi api) {
  (api.feed['user'] as Map)['avatarUrl'] = '';
  ((api.feed['appointment'] as Map)['doctor'] as Map)['avatarUrl'] = '';
  for (final s in (api.feed['healthServices'] as List).cast<Map>()) {
    s['iconUrl'] = '';
  }
  for (final d in api.doctors) {
    d['avatarUrl'] = '';
  }
  (api.details['doctor'] as Map)['avatarUrl'] = '';
}

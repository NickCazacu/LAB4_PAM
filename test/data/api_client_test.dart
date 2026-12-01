import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab4_pam/core/error/exceptions.dart';
import 'package:lab4_pam/core/network/api_client.dart';

void main() {
  ApiClient clientFor(MockClientHandler handler) => ApiClient(
    baseUrl: 'http://x/lab2026/v2',
    httpClient: MockClient(handler),
  );

  test('GET builds the URL and deserializes the JSON body', () async {
    late http.Request sent;
    final api = clientFor((request) async {
      sent = request;
      return http.Response('{"user":{"name":"Jonathan"}}', 200);
    });

    final json = await api.get('/feed', query: {'lang': 'en'});

    expect(sent.method, 'GET');
    expect(sent.url.toString(), 'http://x/lab2026/v2/feed?lang=en');
    expect(sent.headers['accept'], 'application/json');
    expect(json, {
      'user': {'name': 'Jonathan'},
    });
  });

  test('non-2xx status -> ServerException with the API message', () async {
    final api = clientFor(
      (_) async => http.Response('{"error":"Not found"}', 404),
    );

    expect(
      () => api.get('/feed/unknown'),
      throwsA(
        isA<ServerException>()
            .having((e) => e.statusCode, 'status', 404)
            .having((e) => e.message, 'message', 'Not found'),
      ),
    );
  });

  test('non-JSON error body -> generic message with the status', () async {
    final api = clientFor((_) async => http.Response('<html>', 502));
    expect(
      () => api.get('/feed'),
      throwsA(
        isA<ServerException>().having(
          (e) => e.message,
          'message',
          'Server error (502)',
        ),
      ),
    );
  });

  test('connection problems -> NetworkException', () async {
    final api = clientFor((_) async => throw http.ClientException('refused'));
    expect(() => api.get('/feed'), throwsA(isA<NetworkException>()));
  });

  test('timeout -> NetworkException', () async {
    final api = ApiClient(
      baseUrl: 'http://x',
      timeout: const Duration(milliseconds: 10),
      httpClient: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      }),
    );
    expect(() => api.get('/feed'), throwsA(isA<NetworkException>()));
  });

  test('malformed or empty JSON -> ParsingException', () async {
    final broken = clientFor((_) async => http.Response('{not json', 200));
    expect(() => broken.get('/feed'), throwsA(isA<ParsingException>()));

    final empty = clientFor((_) async => http.Response('', 200));
    expect(() => empty.get('/feed'), throwsA(isA<ParsingException>()));
  });
}

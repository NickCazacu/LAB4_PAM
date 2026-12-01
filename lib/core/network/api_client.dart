import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../error/exceptions.dart';

/// Thin wrapper over `package:http` used by all remote data sources.
///
/// Responsibilities:
/// * builds URLs from the base URL + path + query parameters;
/// * deserializes responses from JSON (`jsonDecode`, in a background isolate
///   for large bodies so the UI does not freeze);
/// * converts low-level errors into [NetworkException], [ServerException]
///   or [ParsingException].
class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 10),
  }) : _http = httpClient ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _http;

  static const _headers = {HttpHeaders.acceptHeader: 'application/json'};

  /// Bodies larger than this are decoded with `compute` (separate isolate).
  static const _isolateThreshold = 50 * 1024;

  /// HTTP GET; returns the decoded JSON body.
  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse(
      '$baseUrl$path',
    ).replace(queryParameters: query == null || query.isEmpty ? null : query);
    final watch = Stopwatch()..start();
    debugPrint('[API] -> GET $uri');

    final http.Response response;
    try {
      response = await _http.get(uri, headers: _headers).timeout(timeout);
    } on TimeoutException {
      throw const NetworkException('The server did not respond in time.');
    } on SocketException catch (e) {
      throw NetworkException(e.message);
    } on http.ClientException catch (e) {
      throw NetworkException(e.message);
    }

    debugPrint(
      '[API] <- ${response.statusCode} GET $uri '
      '(${watch.elapsedMilliseconds} ms)',
    );

    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ServerException(
        _errorMessage(text) ?? 'Server error (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
    if (text.isEmpty) {
      throw const ParsingException('The server sent an empty response.');
    }
    try {
      // deserialize
      return text.length > _isolateThreshold
          ? await compute(jsonDecode, text)
          : jsonDecode(text);
    } on FormatException catch (e) {
      throw ParsingException('Invalid JSON: ${e.message}');
    }
  }

  /// Error bodies usually look like `{"error": "..."}` or `{"message": "..."}`.
  static String? _errorMessage(String body) {
    try {
      final json = jsonDecode(body);
      if (json is! Map<String, dynamic>) return null;
      final error = json['error'] ?? json['message'];
      return error is String ? error : null;
    } on FormatException {
      return null;
    }
  }

  void close() => _http.close();
}

import 'package:flutter/foundation.dart';

import '../../core/error/exceptions.dart';
import '../../core/error/failures.dart';
import '../../core/utils/result.dart';

/// Runs a data-layer call and converts its exceptions into domain
/// [Failure]s, so the upper layers only ever see a [Result].
Future<Result<T>> guard<T>(Future<T> Function() call) async {
  try {
    return Ok(await call());
  } on NetworkException catch (e) {
    debugPrint('[Repository] network error: ${e.message}');
    return const Err(NetworkFailure());
  } on ServerException catch (e) {
    return Err(ServerFailure(e.message, statusCode: e.statusCode));
  } on ParsingException catch (e) {
    debugPrint('[Repository] parsing error: ${e.message}');
    return const Err(ParsingFailure());
  } on TypeError catch (e) {
    debugPrint('[Repository] unexpected JSON structure: $e');
    return const Err(ParsingFailure());
  } catch (e) {
    return Err(UnexpectedFailure('Unexpected error: $e'));
  }
}

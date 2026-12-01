import 'package:equatable/equatable.dart';

/// Errors as seen by the domain and presentation layers.
///
/// Each failure carries a message that can be shown to the user directly.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message =
        'Cannot reach the server. Check your internet connection and '
        'try again (the server may need up to a minute to wake up).',
  ]);
}

class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.statusCode});

  final int? statusCode;

  /// 409 - e.g. the time slot was booked in the meantime.
  bool get isConflict => statusCode == 409;

  @override
  List<Object?> get props => [message, statusCode];
}

class ParsingFailure extends Failure {
  const ParsingFailure([
    super.message = 'The server sent data in an unexpected format.',
  ]);
}

class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message);
}

sealed class Failure {
  const Failure(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Failure &&
        other.runtimeType == runtimeType &&
        other.message == message &&
        other.statusCode == statusCode;
  }

  @override
  int get hashCode => Object.hash(runtimeType, message, statusCode);

  @override
  String toString() =>
      '$runtimeType(message: $message, statusCode: $statusCode)';
}

final class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'Unable to reach FortBite servers. Please try again.',
    int? statusCode,
  ]) : super(statusCode: statusCode);
}

final class CacheFailure extends Failure {
  const CacheFailure([
    super.message = 'Unable to load cached Galle Fort data.',
  ]);
}

final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Deep Indoors: No active internet connection.',
  ]);
}

final class AuthFailure extends Failure {
  const AuthFailure([
    super.message = 'Sign in to a FortBite account to continue.',
  ]);
}

final class ConflictFailure extends Failure {
  const ConflictFailure(super.message) : super(statusCode: 409);
}

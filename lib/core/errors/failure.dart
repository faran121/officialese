/// Typed failures returned by repositories (`Either<Failure, T>`).
/// The UI maps these to user-friendly messages; raw exception strings are
/// never shown to the user.
sealed class Failure {
  const Failure(this.message);

  final String message;
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

/// The AI could not process a letter confidently. Presented as a cautious
/// "we couldn't fully process this — please have it reviewed" result, never
/// as a guess.
class AnalysisFailure extends Failure {
  const AnalysisFailure(super.message);
}

/// The free-tier monthly scan cap was reached; the UI offers the paywall.
class ScanLimitFailure extends Failure {
  const ScanLimitFailure(super.message);
}

class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

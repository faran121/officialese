/// Base exception for expected app-level failures raised in the data layer.
/// Converted to a [Failure] before crossing into presentation.
class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AppException: $message';
}

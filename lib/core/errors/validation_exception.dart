/// Thrown by repositories when input breaks a rule, such as a zero amount.
///
/// [message] is written for the user, so the UI can show it as is.
class ValidationException implements Exception {
  const ValidationException(this.message);

  final String message;

  @override
  String toString() => 'ValidationException: $message';
}

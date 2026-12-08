/// An error with a message that is safe to show to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The server rejected the saved login.
class SessionRejectedFailure extends AuthFailure {
  const SessionRejectedFailure() : super('Your session is no longer valid.');
}

/// The server could not be reached.
class UnreachableFailure extends AuthFailure {
  const UnreachableFailure() : super('Cannot reach the server.');
}

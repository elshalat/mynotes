sealed class AuthException implements Exception {}

class InvalidEmailAuthException extends AuthException {}

class TooManyReqsAuthException extends AuthException {}

class NetworkFailureAuthException extends AuthException {}

class ChannelErrorAuthException extends AuthException {}

class InvalidCredAuthException extends AuthException {}

class UserDisabledAuthException extends AuthException {}

class WeakPasswordAuthException extends AuthException {}

class EmailInUseAuthException extends AuthException {}

class OperationNotAllowedAuthException extends AuthException {}

class GenericAuthException extends AuthException {}

class GoogleSignInConfigurationAuthException extends AuthException {
  final String description;

  GoogleSignInConfigurationAuthException(this.description);
}

class UserNotLoggedInAuthException extends AuthException {}

class UserNotFoundAuthException extends AuthException {}

class MissingAndroidPkgNameAuthException extends AuthException {}

class MissingContinueUriAuthException extends AuthException {}

class MissingIosBundleIdAuthException extends AuthException {}

class InvalidContinueUriAuthException extends AuthException {}

class UnauthorizedContinueUriAuthException extends AuthException {}

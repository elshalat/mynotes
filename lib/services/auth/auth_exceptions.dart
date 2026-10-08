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

class UserNotLoggedInAuthException extends AuthException {}

class InvalidEmailAuthException implements Exception {}

class TooManyReqsAuthException implements Exception {}

class NetworkFailureAuthException implements Exception {}

class ChannelErrorAuthException implements Exception {}

//Login Exceptions
class InvalidCredAuthException implements Exception {}

class UserDisabledAuthException implements Exception {}

//Register Exceptions
class WeakPasswordAuthException implements Exception {}

class EmailInUseAuthException implements Exception {}

class OperationNotAllowedAuthException implements Exception {}

//Generic Auth Exception
class GenericAuthException implements Exception {}

class UserNotLoggedInAuthException implements Exception {}

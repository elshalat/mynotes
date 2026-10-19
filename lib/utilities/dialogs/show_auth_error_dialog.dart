import 'package:flutter/material.dart';
import 'package:mynotes/services/auth/auth_exceptions.dart';
import 'package:mynotes/utilities/dialogs/error_dialog.dart';

Future<void> showAuthErrorDialog(
  BuildContext context,
  AuthException exception,
) {
  final String message;
  if (exception is InvalidCredAuthException) {
    message = 'Invalid email and/or password.';
  } else if (exception is InvalidEmailAuthException) {
    message = 'The email address is invalid.';
  } else if (exception is TooManyReqsAuthException) {
    message = 'Too many attempts. Please try again later.';
  } else if (exception is UserDisabledAuthException) {
    message = 'This user account has been disabled by an administrator.';
  } else if (exception is ChannelErrorAuthException) {
    message = 'Please enter both your email and password.';
  } else if (exception is NetworkFailureAuthException) {
    message = 'Connection failed. Please check your internet and try again.';
  } else if (exception is WeakPasswordAuthException) {
    message =
        'The password is too weak. It must be at least 6 characters long.';
  } else if (exception is EmailInUseAuthException) {
    message = 'An account already exists with this email address.';
  } else if (exception is OperationNotAllowedAuthException) {
    message = 'Email and password registration is currently disabled.';
  } else if (exception is UserNotLoggedInAuthException) {
    message = 'No user is currently logged in.';
  } else {
    message = 'An unexpected authentication error occurred.';
  }

  return showErrorDialog(context, message);
}

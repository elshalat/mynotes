import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynotes/services/auth/auth_exceptions.dart';
import 'package:mynotes/services/auth/bloc/auth_bloc.dart';
import 'package:mynotes/services/auth/bloc/auth_event.dart';
import 'package:mynotes/services/auth/bloc/auth_state.dart';
import 'package:mynotes/utilities/dialogs/error_dialog.dart';
import 'package:mynotes/widgets/my_notes_app_bar.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  late final TextEditingController _email;
  late final TextEditingController _password;

  @override
  void initState() {
    _email = TextEditingController();
    _password = TextEditingController();
    super.initState();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) async {
        if (state is AuthStateLoggedOut) {
          if (state.exception is InvalidCredAuthException) {
            await showErrorDialog(context, 'Invalid email and/or password.');
          } else if (state.exception is InvalidEmailAuthException) {
            await showErrorDialog(context, 'The email address is invalid.');
          } else if (state.exception is TooManyReqsAuthException) {
            await showErrorDialog(
              context,
              'Too many attempts. Please try again later.',
            );
          } else if (state.exception is UserDisabledAuthException) {
            await showErrorDialog(
              context,
              'This user account has been disabled by an administrator.',
            );
          } else if (state.exception is ChannelErrorAuthException) {
            await showErrorDialog(
              context,
              'Please enter both your email and password.',
            );
          } else if (state.exception is NetworkFailureAuthException) {
            await showErrorDialog(
              context,
              'Connection failed. Please check your internet and try again.',
            );
          } else if (state.exception
              case GoogleSignInConfigurationAuthException(:final description)) {
            await showErrorDialog(
              context,
              'Google sign-in configuration failed: $description',
            );
          } else if (state.exception is OperationNotAllowedAuthException) {
            await showErrorDialog(
              context,
              'Google sign-in is disabled in Firebase Authentication. Enable the Google provider in the Firebase console.',
            );
          } else if (state.exception is GenericAuthException) {
            await showErrorDialog(
              context,
              'An unexpected authentication error occurred.',
            );
          }
        }
      },
      child: Scaffold(
        appBar: const MyNotesAppBar(title: 'Login'),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              const Text(
                'Please log in to your account in order to interact with and create notes.',
              ),
              TextField(
                controller: _email,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(hintText: 'Enter your Email here'),
              ),
              TextField(
                controller: _password,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: const InputDecoration(
                  hintText: 'Enter your password here',
                ),
              ),
              TextButton(
                onPressed: () async {
                  final email = _email.text;
                  final password = _password.text;
                  context.read<AuthBloc>().add(AuthEventLogIn(email, password));
                },
                child: const Text('Login'),
              ),
              if (!kIsWeb &&
                  (defaultTargetPlatform == TargetPlatform.android ||
                      defaultTargetPlatform == TargetPlatform.iOS))
                OutlinedButton.icon(
                  onPressed: () {
                    context.read<AuthBloc>().add(const AuthEventGoogleSignIn());
                  },
                  icon: const Icon(Icons.login),
                  label: const Text('Continue with Google'),
                ),
              TextButton(
                onPressed: () {
                  context.read<AuthBloc>().add(const AuthEventShouldRegister());
                },
                child: Text('Not registered yet? Register here!'),
              ),
              TextButton(
                onPressed: () {
                  context.read<AuthBloc>().add(AuthEventForgotPassword());
                },
                child: const Text('Forgot password?'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

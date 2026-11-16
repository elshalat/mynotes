import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynotes/constants/routes.dart';
import 'package:mynotes/services/auth/auth_exceptions.dart';
import 'package:mynotes/services/auth/bloc/auth_bloc.dart';
import 'package:mynotes/services/auth/bloc/auth_event.dart';
import 'package:mynotes/services/auth/bloc/auth_state.dart';
import 'package:mynotes/utilities/dialogs/error_dialog.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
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
      listener: (context, state) {
        if (state is AuthStateRegistering) {
          if (state.exception is InvalidEmailAuthException) {
            showErrorDialog(context, 'The email address is invalid.');
          } else if (state.exception is TooManyReqsAuthException) {
            showErrorDialog(
              context,
              'Too many attempts. Please try again later.',
            );
          } else if (state.exception is ChannelErrorAuthException) {
            showErrorDialog(
              context,
              'Please enter both your email and password.',
            );
          } else if (state.exception is EmailInUseAuthException) {
            showErrorDialog(
              context,
              'An account already exists with this email address.',
            );
          } else if (state.exception is WeakPasswordAuthException) {
            showErrorDialog(
              context,
              'The password is too weak. It must be at least 6 characters long.',
            );
          } else if (state.exception is OperationNotAllowedAuthException) {
            showErrorDialog(
              context,
              'Email and password registration is currently disabled.',
            );
          } else if (state.exception is NetworkFailureAuthException) {
            showErrorDialog(
              context,
              'Connection failed. Please check your internet and try again.',
            );
          } else if (state.exception is GenericAuthException) {
            showErrorDialog(
              context,
              'An unexpected authentication error occurred.',
            );
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Register'),
          backgroundColor: Colors.blue,
          elevation: 4,
          shadowColor: Colors.black.withValues(alpha: 0.5),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Enter your email and password to create an account.'),
              TextField(
                controller: _email,
                enableSuggestions: false,
                autocorrect: false,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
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
              Center(
                child: Column(
                  children: [
                    TextButton(
                      onPressed: () async {
                        final email = _email.text;
                        final password = _password.text;
                        context.read<AuthBloc>().add(
                          AuthEventRegister(email, password),
                        );
                      },
                      child: const Text('Register'),
                    ),
                    TextButton(
                      onPressed: () {
                        context.read<AuthBloc>().add(const AuthEventLogOut());
                      },
                      child: const Text('Already registered? Login here!'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

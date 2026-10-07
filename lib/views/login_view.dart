import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:developer' as devtools show log;

import 'package:mynotes/constants/routes.dart';
import 'package:mynotes/utilities/show_error_dialog.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Login'),
        backgroundColor: Colors.blue,
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.5),
      ),
      body: Column(
        children: [
          TextField(
            controller: _email,
            enableSuggestions: false,
            autocorrect: false,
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
          TextButton(
            onPressed: () async {
              final email = _email.text;
              final password = _password.text;
              try {
                await FirebaseAuth.instance.signInWithEmailAndPassword(
                  email: email,
                  password: password,
                );
                final user = FirebaseAuth.instance.currentUser;
                final targetRoute = (user?.emailVerified ?? false)
                    ? notesRoute
                    : verifyEmailRoute;
                if (context.mounted) {
                  Navigator.of(
                    context,
                  ).pushNamedAndRemoveUntil(targetRoute, (route) => false);
                }
              } on FirebaseAuthException catch (e) {
                final message = switch (e.code) {
                  'invalid-credential' => 'Invalid username and/or password',
                  'invalid-email' => 'The email typed in incorrect',
                  'too-many-requests' =>
                    'Too many login attempts. Please try again later.',
                  'user-disabled' =>
                    'This user account has been disabled by an administrator.',
                  'channel-error' =>
                    'Please enter both your email and password.',
                  'network-request-failed' =>
                    'Connection failed. Please check your internet and try again.',
                  _ => 'Error: ${e.code}',
                };
                if (context.mounted) {
                  await showErrorDialog(context, message);
                }
              } catch (e) {
                if (context.mounted) {
                  await showErrorDialog(context, e.toString());
                }
              }
            },
            child: const Text('Login'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil(registerRoute, (route) => false);
            },
            child: Text('Not registered yet? Register here!'),
          ),
        ],
      ),
    );
  }
}

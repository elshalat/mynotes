import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynotes/services/auth/bloc/auth_bloc.dart';
import 'package:mynotes/services/auth/bloc/auth_event.dart';
import 'package:mynotes/widgets/my_notes_app_bar.dart';

class VerifyEmailView extends StatefulWidget {
  const VerifyEmailView({super.key});

  @override
  State<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<VerifyEmailView> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MyNotesAppBar(title: 'Verify email'),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              "We've sent you an email verification. Please open it to verify your account",
            ),
            const SizedBox(height: 16),
            const Text(
              "If you haven't recieved a verification email yet, press the button below",
            ),
            TextButton(
              onPressed: () {
                context.read<AuthBloc>().add(AuthEventSendEmailVerification());
              },
              child: const Text('Resend verification email'),
            ),
            TextButton(
              onPressed: () {
                context.read<AuthBloc>().add(const AuthEventLogOut());
              },
              child: const Text('Restart'),
            ),
          ],
        ),
      ),
    );
  }
}

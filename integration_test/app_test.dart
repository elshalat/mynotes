import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mynotes/services/auth/auth_provider.dart';
import 'package:mynotes/services/auth/auth_user.dart';
import 'package:mynotes/services/auth/bloc/auth_bloc.dart';
import 'package:mynotes/services/auth/bloc/auth_event.dart';
import 'package:mynotes/views/login_view.dart';
import 'package:mynotes/views/register_view.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('auth flow transitions from login to registration', (
    tester,
  ) async {
    final bloc = AuthBloc(_IntegrationMockProvider());

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: bloc,
        child: const MaterialApp(home: LoginView()),
      ),
    );

    expect(find.text('Login'), findsWidgets);
    bloc.add(const AuthEventShouldRegister());
    await tester.pump();

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: bloc,
        child: const MaterialApp(home: RegisterView()),
      ),
    );
    expect(find.text('Register'), findsWidgets);
    await bloc.close();
  });
}

class _IntegrationMockProvider implements AuthProvider {
  @override
  AuthUser? get currentUser => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<AuthUser> logIn({
    required String email,
    required String password,
  }) async {
    return AuthUser(
      id: 'integration-user',
      email: email,
      isEmailVerified: false,
    );
  }

  @override
  Future<AuthUser?> signInWithGoogle() async => null;

  @override
  Future<AuthUser> createUser({
    required String email,
    required String password,
  }) async =>
      AuthUser(id: 'integration-user', email: email, isEmailVerified: false);

  @override
  Future<void> logOut() async {}

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> sendPasswordReset({required String toEmail}) async {}
}

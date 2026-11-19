import 'package:flutter_test/flutter_test.dart';
import 'package:mynotes/services/auth/auth_exceptions.dart';
import 'package:mynotes/services/auth/auth_provider.dart';
import 'package:mynotes/services/auth/auth_user.dart';
import 'package:mynotes/services/auth/bloc/auth_bloc.dart';
import 'package:mynotes/services/auth/bloc/auth_event.dart';
import 'package:mynotes/services/auth/bloc/auth_state.dart';

void main() {
  group('AuthBloc', () {
    late MockAuthProvider provider;
    late AuthBloc bloc;

    setUp(() {
      provider = MockAuthProvider();
      bloc = AuthBloc(provider);
    });

    tearDown(() => bloc.close());

    test('initialize emits logged out when no user exists', () async {
      bloc.add(const AuthEventInitialize());

      await expectLater(bloc.stream, emitsInOrder([isA<AuthStateLoggedOut>()]));
    });

    test(
      'initialize emits needs verification for an unverified user',
      () async {
        provider.user = const AuthUser(
          id: '1',
          email: 'test@example.com',
          isEmailVerified: false,
        );
        bloc.add(const AuthEventInitialize());

        await expectLater(
          bloc.stream,
          emits(isA<AuthStateNeedsVerification>()),
        );
      },
    );

    test('initialize emits logged in for a verified user', () async {
      provider.user = const AuthUser(
        id: '1',
        email: 'test@example.com',
        isEmailVerified: true,
      );
      bloc.add(const AuthEventInitialize());

      await expectLater(bloc.stream, emits(isA<AuthStateLoggedIn>()));
    });

    test('login emits loading then needs verification', () async {
      provider.loginUser = const AuthUser(
        id: '1',
        email: 'test@example.com',
        isEmailVerified: false,
      );
      bloc.add(const AuthEventLogIn('test@example.com', 'password'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<AuthStateLoggedOut>().having((s) => s.isLoading, 'loading', true),
          isA<AuthStateNeedsVerification>(),
        ]),
      );
    });

    test('login failure emits logged out with the exception', () async {
      provider.loginException = InvalidCredAuthException();
      bloc.add(const AuthEventLogIn('bad@example.com', 'bad'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<AuthStateLoggedOut>(),
          isA<AuthStateLoggedOut>().having(
            (state) => state.exception,
            'exception',
            isA<InvalidCredAuthException>(),
          ),
        ]),
      );
    });

    test(
      'registration, password reset, and navigation events emit states',
      () async {
        bloc.add(const AuthEventShouldRegister());
        await expectLater(bloc.stream, emits(isA<AuthStateRegistering>()));

        bloc.add(const AuthEventForgotPassword(email: 'test@example.com'));
        await expectLater(
          bloc.stream,
          emitsInOrder([
            isA<AuthStateForgotPassword>(),
            isA<AuthStateForgotPassword>().having(
              (state) => state.isLoading,
              'loading',
              true,
            ),
            isA<AuthStateForgotPassword>().having(
              (state) => state.hasSentEmail,
              'sent',
              true,
            ),
          ]),
        );
      },
    );

    test('google sign-in emits logged in for a verified user', () async {
      provider.googleUser = const AuthUser(
        id: 'google',
        email: 'google@example.com',
        isEmailVerified: true,
      );

      bloc.add(const AuthEventGoogleSignIn());
      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<AuthStateLoggedOut>().having((s) => s.isLoading, 'loading', true),
          isA<AuthStateLoggedIn>(),
        ]),
      );
    });
  });
}

class MockAuthProvider implements AuthProvider {
  AuthUser? user;
  AuthUser? loginUser;
  AuthUser? googleUser;
  Exception? loginException;

  @override
  AuthUser? get currentUser => user;

  @override
  Future<void> initialize() async {}

  @override
  Future<AuthUser> logIn({
    required String email,
    required String password,
  }) async {
    if (loginException != null) throw loginException!;
    return loginUser ??
        const AuthUser(
          id: '1',
          email: 'test@example.com',
          isEmailVerified: true,
        );
  }

  @override
  Future<AuthUser?> signInWithGoogle() async => googleUser;

  @override
  Future<AuthUser> createUser({
    required String email,
    required String password,
  }) async {
    return const AuthUser(
      id: '1',
      email: 'test@example.com',
      isEmailVerified: false,
    );
  }

  @override
  Future<void> logOut() async {
    user = null;
  }

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> sendPasswordReset({required String toEmail}) async {}
}

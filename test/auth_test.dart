import 'package:mynotes/services/auth/auth_exceptions.dart';
import 'package:mynotes/services/auth/auth_provider.dart';
import 'package:mynotes/services/auth/auth_user.dart';
import 'package:mynotes/services/auth/bloc/auth_bloc.dart';
import 'package:mynotes/services/auth/bloc/auth_event.dart';
import 'package:mynotes/services/auth/bloc/auth_state.dart';
import 'package:test/test.dart';

void main() {
  group('Mock Authentication', () {
    final provider = MockAuthProvider();
    test('Should not be initialized to begin with', () {
      expect(provider.isInitialized, false);
    });
    test('Cannot log out if not initialized', () {
      expect(
        provider.logOut(),
        throwsA(const TypeMatcher<NotInitializedException>()),
      );
    });
    test('Should be able to be initialized', () async {
      await provider.initialize();
      expect(provider.isInitialized, true);
    });
    test('User should be null after initialization', () {
      expect(provider.currentUser, null);
    });
    test(
      'Should be able to initialize in less than 2 secounds',
      () async {
        await provider.initialize();
        expect(provider._isInitialized, true);
      },
      timeout: const Timeout(Duration(seconds: 2)),
    );
    test('Create user should delegeate to logIn function', () async {
      final badEmailUser = provider.createUser(
        email: 'foo@bar.com',
        password: 'foobar',
      );
      expect(
        badEmailUser,
        throwsA(const TypeMatcher<InvalidCredAuthException>()),
      );
      final user = await provider.createUser(email: 'foo', password: 'bar');
      expect(provider.currentUser, user);
      expect(user.isEmailVerified, false);
    });
    test('Logged in user should be able to get verified', () {
      provider.sendEmailVerification();
      final user = provider.currentUser;
      expect(user, isNotNull);
      expect(user!.isEmailVerified, true);
    });
    test('Should be able to log out and log in again', () async {
      await provider.logOut();
      await provider.logIn(email: 'email', password: 'password');
      final user = provider.currentUser;
      expect(user, isNotNull);
    });
  });

  test('Unverified login ends in the verification state', () async {
    final provider = MockAuthProvider();
    await provider.initialize();
    final bloc = AuthBloc(provider);

    final expectedStates = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<AuthStateLoggedOut>(),
        isA<AuthStateNeedsVerification>(),
      ]),
    );

    bloc.add(const AuthEventLogIn('email', 'password'));
    await expectedStates;
    expect(bloc.state, isA<AuthStateNeedsVerification>());
    await bloc.close();
  });

  test('Google sign-in ends in the logged-in state', () async {
    final provider = MockAuthProvider();
    await provider.initialize();
    final bloc = AuthBloc(provider);

    final expectedStates = expectLater(
      bloc.stream,
      emitsInOrder([isA<AuthStateLoggedOut>(), isA<AuthStateLoggedIn>()]),
    );

    bloc.add(const AuthEventGoogleSignIn());
    await expectedStates;
    expect(bloc.state, isA<AuthStateLoggedIn>());
    await bloc.close();
  });
}

class NotInitializedException implements Exception {}

class MockAuthProvider implements AuthProvider {
  var _isInitialized = false;
  bool get isInitialized => _isInitialized;
  AuthUser? _user;

  @override
  Future<void> initialize() async {
    await Future.delayed(const Duration(seconds: 1));
    _isInitialized = true;
  }

  @override
  AuthUser? get currentUser => _user;

  @override
  Future<AuthUser> logIn({required String email, required String password}) {
    if (!isInitialized) throw NotInitializedException();
    if (email == 'foo@bar.com' || password == 'foobar') {
      throw InvalidCredAuthException();
    }
    const user = AuthUser(
      id: 'my_id',
      email: 'foo@bar.com',
      isEmailVerified: false,
    );
    _user = user;
    return Future.value(user);
  }

  @override
  Future<AuthUser?> signInWithGoogle() async {
    if (!isInitialized) throw NotInitializedException();
    const user = AuthUser(
      id: 'google_id',
      email: 'google@example.com',
      isEmailVerified: true,
    );
    _user = user;
    return user;
  }

  @override
  Future<AuthUser> createUser({
    required String email,
    required String password,
  }) async {
    if (!isInitialized) throw NotInitializedException();
    await Future.delayed(const Duration(seconds: 1));
    return logIn(email: email, password: password);
  }

  @override
  Future<void> logOut() async {
    if (!isInitialized) throw NotInitializedException();
    if (_user == null) throw UserNotLoggedInAuthException();
    await Future.delayed(const Duration(seconds: 1));
    _user = null;
  }

  @override
  Future<void> sendEmailVerification() async {
    if (!isInitialized) throw NotInitializedException();
    final user = _user;
    if (user == null) throw UserNotLoggedInAuthException();
    const newUser = AuthUser(
      id: 'my_id',
      email: 'foo@bar.com',
      isEmailVerified: true,
    );
    _user = newUser;
  }

  @override
  Future<void> sendPasswordReset({required String toEmail}) {
    // TODO: implement sendPasswordReset
    throw UnimplementedError();
  }
}

import 'package:firebase_core/firebase_core.dart';
import 'package:mynotes/services/auth/auth_exceptions.dart';
import 'package:mynotes/services/auth/auth_user.dart';
import 'package:mynotes/services/auth/auth_provider.dart';
import 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuth, FirebaseAuthException;

class FirebaseAuthProvider implements AuthProvider {
  @override
  Future<AuthUser> createUser({
    required String email,
    required String password,
  }) async {
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = currentUser;
      if (user != null) {
        return user;
      } else {
        throw UserNotLoggedInAuthException();
      }
    } on FirebaseException catch (e) {
      final message = switch (e.code) {
        'invalid-email' => throw InvalidEmailAuthException(),
        'too-many-requests' => throw TooManyReqsAuthException(),
        'channel-error' => throw ChannelErrorAuthException(),
        'email-already-in-use' => throw EmailInUseAuthException(),
        'weak-password' => throw WeakPasswordAuthException(),
        'operation-not-allowed' => throw OperationNotAllowedAuthException(),
        'network-request-failed' => throw NetworkFailureAuthException(),
        _ => throw GenericAuthException(),
      };
    } catch (_) {
      throw GenericAuthException();
    }
  }

  @override
  AuthUser? get currentUser {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      return AuthUser.fromFirebase(user);
    } else {
      return null;
    }
  }

  @override
  Future<AuthUser> logIn({
    required String email,
    required String password,
  }) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = currentUser;
      if (user != null) {
        return user;
      } else {
        throw UserNotLoggedInAuthException();
      }
    } on FirebaseAuthException catch (e) {
      final message = switch (e.code) {
        'invalid-credential' => throw InvalidCredAuthException(),
        'invalid-email' => throw InvalidEmailAuthException(),
        'too-many-requests' => throw TooManyReqsAuthException(),
        'user-disabled' => throw UserDisabledAuthException(),
        'channel-error' => throw ChannelErrorAuthException(),
        'network-request-failed' => throw NetworkFailureAuthException(),
        _ => throw GenericAuthException(),
      };
    } catch (_) {
      throw GenericAuthException();
    }
  }

  @override
  Future<void> logOut() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      FirebaseAuth.instance.signOut();
    } else {
      throw UserNotLoggedInAuthException();
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await user.sendEmailVerification();
    } else {
      throw UserNotLoggedInAuthException();
    }
  }
}

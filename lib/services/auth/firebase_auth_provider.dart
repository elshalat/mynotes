import 'package:firebase_core/firebase_core.dart';
import 'package:mynotes/firebase_options.dart';
import 'package:mynotes/services/auth/auth_exceptions.dart';
import 'package:mynotes/services/auth/auth_user.dart';
import 'package:mynotes/services/auth/auth_provider.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuth, FirebaseAuthException, GoogleAuthProvider;

class FirebaseAuthProvider implements AuthProvider {
  Future<void>? _googleSignInInitialization;

  Future<void> _initializeGoogleSignIn() =>
      _googleSignInInitialization ??= GoogleSignIn.instance.initialize();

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
      throw switch (e.code) {
        'invalid-email' => InvalidEmailAuthException(),
        'too-many-requests' => TooManyReqsAuthException(),
        'channel-error' => ChannelErrorAuthException(),
        'email-already-in-use' => EmailInUseAuthException(),
        'weak-password' => WeakPasswordAuthException(),
        'operation-not-allowed' => OperationNotAllowedAuthException(),
        'network-request-failed' => NetworkFailureAuthException(),
        _ => GenericAuthException(),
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
      throw switch (e.code) {
        'invalid-credential' => InvalidCredAuthException(),
        'invalid-email' => InvalidEmailAuthException(),
        'too-many-requests' => TooManyReqsAuthException(),
        'user-disabled' => UserDisabledAuthException(),
        'channel-error' => ChannelErrorAuthException(),
        'network-request-failed' => NetworkFailureAuthException(),
        _ => GenericAuthException(),
      };
    } catch (_) {
      throw GenericAuthException();
    }
  }

  @override
  Future<AuthUser?> signInWithGoogle() async {
    try {
      await _initializeGoogleSignIn();
      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        throw GenericAuthException();
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );
      final user = userCredential.user;
      if (user == null) {
        throw UserNotLoggedInAuthException();
      }
      return AuthUser.fromFirebase(user);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError) {
        throw GoogleSignInConfigurationAuthException(
          e.description ?? 'Check the Google OAuth client configuration.',
        );
      }
      throw GenericAuthException();
    } on FirebaseAuthException catch (e) {
      throw switch (e.code) {
        'invalid-credential' => GoogleSignInConfigurationAuthException(
          e.message ?? 'Firebase rejected the Google credential.',
        ),
        'operation-not-allowed' => OperationNotAllowedAuthException(),
        'too-many-requests' => TooManyReqsAuthException(),
        'user-disabled' => UserDisabledAuthException(),
        'network-request-failed' => NetworkFailureAuthException(),
        _ => GenericAuthException(),
      };
    } on AuthException {
      rethrow;
    } catch (_) {
      throw GenericAuthException();
    }
  }

  @override
  Future<void> logOut() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final isGoogleUser = user.providerData.any(
        (provider) => provider.providerId == GoogleAuthProvider.PROVIDER_ID,
      );
      if (isGoogleUser) {
        try {
          await _initializeGoogleSignIn();
          await GoogleSignIn.instance.signOut();
        } on Exception {
          await FirebaseAuth.instance.signOut();
          throw GenericAuthException();
        }
      }
      await FirebaseAuth.instance.signOut();
    } else {
      throw UserNotLoggedInAuthException();
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await user.sendEmailVerification();
      } on FirebaseAuthException catch (e) {
        switch (e.code) {
          case 'too-many-requests':
            throw TooManyReqsAuthException();
          case 'user-disabled':
            throw UserDisabledAuthException();
          case 'network-request-failed':
            throw NetworkFailureAuthException();
          default:
            throw GenericAuthException();
        }
      } catch (_) {
        throw GenericAuthException();
      }
    } else {
      throw UserNotLoggedInAuthException();
    }
  }

  @override
  Future<void> initialize() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  @override
  Future<void> sendPasswordReset({required String toEmail}) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: toEmail);
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-email':
          throw InvalidEmailAuthException();
        case 'missing-android-pkg-name':
          throw MissingAndroidPkgNameAuthException();
        case 'missing-continue-uri':
          throw MissingContinueUriAuthException();
        case 'missing-ios-bundle-id':
          throw MissingIosBundleIdAuthException();
        case 'invalid-continue-uri':
          throw InvalidContinueUriAuthException();
        case 'unauthorized-continue-uri':
          throw UnauthorizedContinueUriAuthException();
        case 'user-not-found':
          throw UserNotFoundAuthException();
        default:
          throw GenericAuthException();
      }
    } catch (_) {
      throw GenericAuthException();
    }
  }
}

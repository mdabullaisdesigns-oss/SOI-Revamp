/// Sign-in with Firebase: Google and email. The Firebase settings come in at build time (the GitHub workflow reads
/// them from the GOOGLE_SERVICES_JSON secret and passes them with --dart-define), so nothing about the project is
/// kept in the repository. A build without them still runs, and the sign-in buttons say that sign-in is not set up.
library;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'store.dart';

class SoiFirebase {
  static const apiKey = String.fromEnvironment('FB_API_KEY');
  static const appId = String.fromEnvironment('FB_APP_ID');
  static const senderId = String.fromEnvironment('FB_SENDER_ID');
  static const projectId = String.fromEnvironment('FB_PROJECT_ID');
  static const storageBucket = String.fromEnvironment('FB_STORAGE');

  /// the Google sign-in "web client" (OAuth client type 3 in google-services.json)
  static const webClientId = String.fromEnvironment('FB_WEB_CLIENT');

  static bool get configured => apiKey.isNotEmpty && appId.isNotEmpty && projectId.isNotEmpty;
}

/// The signed-in reader, kept in step with [Store] (which the screens already watch).
class Auth extends ChangeNotifier {
  Auth._();
  static final instance = Auth._();

  Store? _store;
  bool _ready = false;
  bool get ready => _ready;
  User? get user => _ready ? FirebaseAuth.instance.currentUser : null;

  Future<void> init(Store store) async {
    _store = store;
    if (!SoiFirebase.configured || _ready) return;
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: SoiFirebase.apiKey,
          appId: SoiFirebase.appId,
          messagingSenderId: SoiFirebase.senderId,
          projectId: SoiFirebase.projectId,
          storageBucket: SoiFirebase.storageBucket,
        ),
      );
      _ready = true;
      FirebaseAuth.instance.userChanges().listen(_sync);
    } catch (e) {
      debugPrint('Firebase could not start: $e');
    }
  }

  void _sync(User? u) {
    final s = _store;
    if (s != null) {
      s.setAccount(
        u == null
            ? null
            : Account(
                name: (u.displayName?.trim().isNotEmpty ?? false) ? u.displayName!.trim() : (u.email ?? '').split('@').first,
                email: u.email ?? '',
                photo: u.photoURL,
                since: u.metadata.creationTime,
              ),
      );
    }
    notifyListeners();
  }

  static const _notSetUp = 'Sign-in is not set up in this build yet.';

  /// Google: the phone's own account picker first; if this build's Google settings are not complete yet,
  /// Google's sign-in page in a browser tab instead. Returns a message to show, or null when signed in.
  Future<String?> google() async {
    if (!_ready) return _notSetUp;
    try {
      final g = GoogleSignIn.instance;
      await g.initialize(serverClientId: SoiFirebase.webClientId.isEmpty ? null : SoiFirebase.webClientId);
      final account = await g.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const GoogleSignInException(code: GoogleSignInExceptionCode.clientConfigurationError);
      await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled || e.code == GoogleSignInExceptionCode.interrupted) return '';
      return _googleInBrowser();
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (_) {
      return _googleInBrowser();
    }
  }

  Future<String?> _googleInBrowser() async {
    try {
      await FirebaseAuth.instance.signInWithProvider(GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'}));
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'web-context-canceled' || e.code == 'canceled') return '';
      return _message(e);
    } catch (_) {
      return 'Google sign-in did not work. Please try again, or use email.';
    }
  }

  Future<String?> emailSignIn(String email, String password) =>
      _run(() => FirebaseAuth.instance.signInWithEmailAndPassword(email: email.trim(), password: password));

  Future<String?> emailCreate(String name, String email, String password) => _run(() async {
    final c = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.trim(), password: password);
    if (name.trim().isNotEmpty) await c.user?.updateDisplayName(name.trim());
    await c.user?.reload();
    _sync(FirebaseAuth.instance.currentUser);
  });

  Future<String?> resetPassword(String email) => _run(() => FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim()));

  Future<void> signOut() async {
    if (!_ready) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await FirebaseAuth.instance.signOut();
  }

  /// Delete the account (Google Play asks every app with accounts to offer this inside the app).
  Future<String?> deleteAccount() => _run(() async {
    await FirebaseAuth.instance.currentUser?.delete();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  });

  Future<String?> _run(Future<void> Function() f) async {
    if (!_ready) return _notSetUp;
    try {
      await f();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  static String _message(FirebaseAuthException e) => switch (e.code) {
    'invalid-email' => 'That email address does not look right.',
    'user-disabled' => 'This account has been turned off.',
    'user-not-found' || 'wrong-password' || 'invalid-credential' || 'INVALID_LOGIN_CREDENTIALS' => 'The email or password is not right.',
    'email-already-in-use' => 'There is already an account with this email. Try signing in instead.',
    'weak-password' => 'Please choose a password of at least 6 characters.',
    'too-many-requests' => 'Too many tries. Please wait a few minutes and try again.',
    'network-request-failed' => 'No internet connection. Please check it and try again.',
    'requires-recent-login' => 'For your safety, please sign in again, then delete the account.',
    'operation-not-allowed' => 'This way of signing in is not switched on yet.',
    'account-exists-with-different-credential' => 'This email already signs in another way. Try Google or email instead.',
    _ => 'Sign-in did not work (${e.code}). Please try again.',
  };
}

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class FirebaseAuthService {
  FirebaseAuthService._();

  static const _projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'fitmatch-ai-700de',
  );
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const _authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: 'fitmatch-ai-700de.firebaseapp.com',
  );
  static const _webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const _androidAppId =
      String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const _iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const _iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  static FirebaseAuth? _auth;
  static String? initializationError;
  static ConfirmationResult? _webPhoneConfirmation;
  static String? _phoneVerificationId;
  static PhoneAuthCredential? _automaticPhoneCredential;

  static bool get isReady => _auth != null;
  static User? get currentUser => _auth?.currentUser;
  static bool get hasAutomaticPhoneCredential =>
      _automaticPhoneCredential != null;

  static String get setupMessage {
    final error = initializationError;
    if (error != null) return error;
    return 'Google Sign-In menunggu konfigurasi Firebase client untuk platform ini.';
  }

  static Future<void> initialize() async {
    initializationError = null;
    final options = _optionsForCurrentPlatform();
    if (options == null) return;

    try {
      const appName = 'fitmatch-ai-auth';
      final existingApps =
          Firebase.apps.where((candidate) => candidate.name == appName);
      final app = existingApps.isNotEmpty
          ? existingApps.first
          : await Firebase.initializeApp(options: options, name: appName);
      _auth = FirebaseAuth.instanceFor(app: app);
    } on FirebaseException catch (error) {
      initializationError =
          'Firebase gagal diinisialisasi (${error.code}). Periksa konfigurasi client.';
    }
  }

  static FirebaseOptions? _optionsForCurrentPlatform() {
    if (_apiKey.isEmpty || _messagingSenderId.isEmpty || _projectId.isEmpty) {
      return null;
    }

    final appId = kIsWeb
        ? _webAppId
        : switch (defaultTargetPlatform) {
            TargetPlatform.android => _androidAppId,
            TargetPlatform.iOS => _iosAppId,
            _ => '',
          };
    if (appId.isEmpty) return null;

    return FirebaseOptions(
      apiKey: _apiKey,
      appId: appId,
      messagingSenderId: _messagingSenderId,
      projectId: _projectId,
      authDomain: kIsWeb ? _authDomain : null,
      iosBundleId:
          defaultTargetPlatform == TargetPlatform.iOS ? _iosBundleId : null,
    );
  }

  static Future<UserCredential> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) {
      throw FirebaseAuthException(
        code: 'firebase-not-configured',
        message: setupMessage,
      );
    }

    final provider = GoogleAuthProvider();
    if (kIsWeb) return auth.signInWithPopup(provider);
    return auth.signInWithProvider(provider);
  }

  static Future<void> requestEmailChange(String email) async {
    final user = _auth?.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'firebase-user-not-signed-in',
        message: 'Akun Firebase belum terhubung. Masuk dengan Google dahulu.',
      );
    }
    await user.verifyBeforeUpdateEmail(email.trim());
  }

  static Future<void> startPhoneVerification(String phoneNumber) async {
    final auth = _auth;
    final user = auth?.currentUser;
    if (auth == null || user == null) {
      throw FirebaseAuthException(
        code: 'firebase-user-not-signed-in',
        message: 'Akun Firebase belum terhubung. Masuk dengan Google dahulu.',
      );
    }

    _webPhoneConfirmation = null;
    _phoneVerificationId = null;
    _automaticPhoneCredential = null;

    if (kIsWeb) {
      _webPhoneConfirmation = await user.linkWithPhoneNumber(phoneNumber);
      return;
    }

    final callback = Completer<void>();
    await auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (credential) {
        _automaticPhoneCredential = credential;
        if (!callback.isCompleted) callback.complete();
      },
      verificationFailed: (error) {
        if (!callback.isCompleted) callback.completeError(error);
      },
      codeSent: (verificationId, _) {
        _phoneVerificationId = verificationId;
        if (!callback.isCompleted) callback.complete();
      },
      codeAutoRetrievalTimeout: (verificationId) {
        _phoneVerificationId = verificationId;
        if (!callback.isCompleted) callback.complete();
      },
    );
    await callback.future.timeout(
      const Duration(seconds: 45),
      onTimeout: () => throw FirebaseAuthException(
        code: 'phone-verification-timeout',
        message: 'Firebase belum mengirim kode. Coba lagi.',
      ),
    );
  }

  static Future<void> confirmPhoneVerification(String smsCode) async {
    final user = _auth?.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'firebase-user-not-signed-in',
        message: 'Sesi Firebase berakhir. Masuk kembali.',
      );
    }

    if (kIsWeb) {
      final confirmation = _webPhoneConfirmation;
      if (confirmation == null) {
        throw FirebaseAuthException(
          code: 'phone-verification-not-started',
          message: 'Minta kode SMS terlebih dahulu.',
        );
      }
      await confirmation.confirm(smsCode.trim());
    } else {
      final automaticCredential = _automaticPhoneCredential;
      final verificationId = _phoneVerificationId;
      if (automaticCredential == null && verificationId == null) {
        throw FirebaseAuthException(
          code: 'phone-verification-not-started',
          message: 'Minta kode SMS terlebih dahulu.',
        );
      }
      final credential = automaticCredential ??
          PhoneAuthProvider.credential(
            verificationId: verificationId!,
            smsCode: smsCode.trim(),
          );
      await user.updatePhoneNumber(credential);
    }

    await user.reload();
    _webPhoneConfirmation = null;
    _phoneVerificationId = null;
    _automaticPhoneCredential = null;
  }

  static Future<void> reloadCurrentUser() async {
    await _auth?.currentUser?.reload();
  }

  static Future<void> signOut() async {
    await _auth?.signOut();
  }
}

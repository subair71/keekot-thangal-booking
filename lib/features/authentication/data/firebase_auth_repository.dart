import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart'
    show FirebaseAuthPlatform;

import '../../../core/errors/app_failure.dart';
import '../../../core/services/firebase_errors.dart';
import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this.auth, {bool useWebPhoneAuth = kIsWeb})
    : _useWebPhoneAuth = useWebPhoneAuth;
  final bool _useWebPhoneAuth;
  final FirebaseAuth auth;
  ConfirmationResult? _confirmation;
  bool _sending = false;
  String? _verificationId;
  int _attempt = 0;
  @override
  Stream<AppUser?> get userChanges {
    late StreamController<AppUser?> controller;
    StreamSubscription<User?>? authSubscription;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
    staffSubscription;
    var generation = 0;
    controller = StreamController<AppUser?>(
      onListen: () {
        authSubscription = auth.idTokenChanges().listen((user) async {
          final current = ++generation;
          await staffSubscription?.cancel();
          staffSubscription = null;
          if (current != generation || controller.isClosed) return;
          if (user == null) {
            controller.add(null);
            return;
          }
          try {
            final token = await user.getIdTokenResult();
            if (current != generation || controller.isClosed) return;
            if (token.claims?['khadimVersion'] != null) {
              staffSubscription = FirebaseFirestore.instance
                  .doc('khadims/${user.uid}')
                  .snapshots()
                  .listen((snapshot) {
                    if (current != generation || controller.isClosed) return;
                    final data = snapshot.data();
                    final valid =
                        data?['enabled'] == true &&
                        data?['version'] == token.claims?['khadimVersion'];
                    if (!valid) {
                      unawaited(auth.signOut());
                      return;
                    }
                    controller.add(
                      AppUser(
                        user.uid,
                        data?['phone'] as String? ?? '',
                        khadim: true,
                        permissions: List<String>.from(
                          data?['permissions'] ?? [],
                        ),
                      ),
                    );
                  }, onError: controller.addError);
            } else {
              controller.add(
                AppUser(
                  user.uid,
                  user.phoneNumber ?? '',
                  admin: token.claims?['admin'] == true,
                  gate: token.claims?['gate'] == true,
                ),
              );
            }
          } catch (error, stack) {
            if (!controller.isClosed) controller.addError(error, stack);
          }
        }, onError: controller.addError);
      },
      onCancel: () async {
        generation++;
        await authSubscription?.cancel();
        await staffSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> preparePhoneVerification() => auth.initializeRecaptchaConfig();

  @override
  Future<void> sendCode(String input) => protect(() async {
    final digits = input.trim().replaceAll(RegExp(r'\s'), '');
    final phone = RegExp(r'^[6-9]\d{9}$').hasMatch(digits)
        ? '+91$digits'
        : digits;
    if (!RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(phone)) {
      throw const AppFailure(
        'Enter a valid number including the country code.',
      );
    }
    if (_sending) {
      throw const AppFailure('A verification request is already in progress.');
    }
    _sending = true;
    _confirmation = null;
    _verificationId = null;
    final attempt = ++_attempt;
    RecaptchaVerifier? verifier;
    try {
      // Use FirebaseAuth's existing delegate. Creating another platform
      // delegate replaces the web auth streams and breaks router listeners.
      if (!_useWebPhoneAuth) {
        final ready = Completer<void>();
        void fail(Object error) {
          if (!ready.isCompleted) ready.completeError(error);
        }

        await Future.wait<void>([
          ready.future,
          auth.verifyPhoneNumber(
            phoneNumber: phone,
            timeout: const Duration(seconds: 60),
            verificationCompleted: (credential) async {
              if (attempt != _attempt) return;
              try {
                await auth.signInWithCredential(credential);
                if (!ready.isCompleted) ready.complete();
              } catch (e) {
                fail(e);
              }
            },
            verificationFailed: fail,
            codeSent: (id, _) {
              if (attempt != _attempt) return;
              _verificationId = id;
              if (!ready.isCompleted) ready.complete();
            },
            codeAutoRetrievalTimeout: (id) {
              if (attempt != _attempt) return;
              _verificationId = id;
              if (!ready.isCompleted) ready.complete();
            },
          ),
        ], eagerError: true).timeout(const Duration(seconds: 90));
        return;
      }
      final expired = Completer<ConfirmationResult>();
      // The registered platform uses this app's default Firebase project. A
      // new platform delegate would replace its active auth stream listeners.
      verifier = RecaptchaVerifier(
        auth: FirebaseAuthPlatform.instance,
        onExpired: () {
          if (!expired.isCompleted) {
            expired.completeError(
              FirebaseAuthException(code: 'recaptcha-expired'),
            );
          }
        },
      );
      _confirmation =
          await Future.any([
            auth.signInWithPhoneNumber(phone, verifier),
            expired.future,
          ]).timeout(
            const Duration(seconds: 90),
            onTimeout: () => throw const AppFailure(
              'The security check timed out. Tap Send verification code to try again.',
              code: 'verification-timeout',
            ),
          );
    } catch (_) {
      if (attempt == _attempt) {
        _attempt++;
        _verificationId = null;
      }
      rethrow;
    } finally {
      _sending = false;
      verifier?.clear();
    }
  });
  @override
  Future<void> verifyCode(String code) => protect(() async {
    if (_confirmation == null && _verificationId == null) {
      throw const AppFailure('Request a new verification code.');
    }
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      throw const AppFailure('Enter the 6-digit SMS code.');
    }
    if (!_useWebPhoneAuth) {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: code,
      );
      await auth
          .signInWithCredential(credential)
          .timeout(const Duration(seconds: 45));
      return;
    }
    await _confirmation!
        .confirm(code)
        .timeout(
          const Duration(seconds: 45),
          onTimeout: () => throw const AppFailure(
            'Sign-in is taking too long. Check your connection and try again.',
          ),
        );
  });
  @override
  Future<void> signOut() => protect(auth.signOut);
}

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart'
    show FirebaseAuthPlatform, RecaptchaVerifierFactoryPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/core/errors/app_failure.dart';
import 'package:keekot_thangal/features/authentication/data/firebase_auth_repository.dart';

class _TestVerifier extends RecaptchaVerifierFactoryPlatform {
  final attempts = <_TestVerifier>[];
  RecaptchaVerifierOnExpired? expire;
  int clears = 0;

  @override
  RecaptchaVerifierFactoryPlatform delegateFor({
    required FirebaseAuthPlatform auth,
    String? container,
    RecaptchaVerifierSize size = RecaptchaVerifierSize.normal,
    RecaptchaVerifierTheme theme = RecaptchaVerifierTheme.light,
    RecaptchaVerifierOnSuccess? onSuccess,
    RecaptchaVerifierOnError? onError,
    RecaptchaVerifierOnExpired? onExpired,
  }) {
    final attempt = _TestVerifier()..expire = onExpired;
    attempts.add(attempt);
    return attempt;
  }

  @override
  void clear() => clears++;
}

class _Result extends Fake implements ConfirmationResult {
  String? verified;
  @override
  Future<UserCredential> confirm(String code) async {
    verified = code;
    return _UserCredential();
  }
}

class _UserCredential extends Fake implements UserCredential {}

class _PhoneAuth extends Fake implements FirebaseAuth {
  String? destination;
  final requests = <Completer<ConfirmationResult>>[];
  @override
  Future<ConfirmationResult> signInWithPhoneNumber(
    String phoneNumber, [
    RecaptchaVerifier? verifier,
  ]) {
    destination = phoneNumber;
    expect(verifier, isNotNull);
    requests.add(Completer<ConfirmationResult>());
    return requests.last.future;
  }
}

void main() {
  final factory = _TestVerifier();
  setUpAll(() => RecaptchaVerifierFactoryPlatform.instance = factory);
  setUp(factory.attempts.clear);

  testWidgets(
    'visitor SMS accepts a local Indian mobile or an international number',
    (tester) async {
      for (final entry in {
        '98765 43210': '+919876543210',
        '+44 7700 900123': '+447700900123',
      }.entries) {
        final auth = _PhoneAuth();
        final repo = FirebaseAuthRepository(auth, useWebPhoneAuth: true);
        final sent = repo.sendCode(entry.key);
        auth.requests.single.complete(_Result());
        await sent;
        expect(auth.destination, entry.value);
      }
    },
  );

  for (final reason in [
    'captcha-check-failed',
    'recaptcha-expired',
    'verification-timeout',
  ]) {
    testWidgets('visitor can retry a fresh challenge after $reason', (
      tester,
    ) async {
      final auth = _PhoneAuth();
      final repo = FirebaseAuthRepository(auth, useWebPhoneAuth: true);
      const phone = '+919999999999';
      final failure = expectLater(
        repo.sendCode(phone),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', reason)),
      );
      await expectLater(repo.sendCode(phone), throwsA(isA<AppFailure>()));
      expect(auth.requests, hasLength(1));

      final first = factory.attempts.single;
      switch (reason) {
        case 'captcha-check-failed':
          auth.requests.first.completeError(
            FirebaseAuthException(code: reason),
          );
        case 'recaptcha-expired':
          first.expire!();
        default:
          await tester.pump(const Duration(seconds: 91));
      }
      await failure;
      expect(first.clears, 1);

      final retry = repo.sendCode(phone);
      expect(factory.attempts, hasLength(2));
      final oldResult = _Result();
      if (!auth.requests.first.isCompleted) {
        auth.requests.first.complete(oldResult);
      }
      first.expire!();
      final currentResult = _Result();
      auth.requests.last.complete(currentResult);
      await retry;
      await repo.verifyCode('123456');
      expect(currentResult.verified, '123456');
      expect(oldResult.verified, isNull);
      expect(first.clears, 1);
      expect(factory.attempts.last.clears, 1);
    });
  }
}

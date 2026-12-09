import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';

import '../errors/app_failure.dart';

AppFailure friendlyFailure(Object e) {
  if (e is AppFailure) return e;
  if (e is FirebaseFunctionsException && e.details is Map) {
    final message = (e.details as Map)['publicMessage'];
    if (message is String && message.length < 300) {
      return AppFailure(message, code: e.code);
    }
  }

  // Older Nikah callables returned these public reasons without details.
  if (e is FirebaseFunctionsException && e.code == 'failed-precondition') {
    final reason = e.message?.trim();
    if (reason != null &&
        const {
          'A verified visitor account is required.',
          'Link a verified visitor account.',
          'A verified phone number is required.',
          'The Nikah feature is coming soon. Profile registration and browsing are not available yet.',
          'Submit your profile and preferences to see matches.',
        }.contains(reason)) {
      return AppFailure(reason, code: e.code);
    }
  }

  final code = e is FirebaseException ? e.code : 'unknown';
  final message = switch (code) {
    'invalid-phone-number' =>
      'Enter a valid mobile number, including the country code.',
    'invalid-verification-code' =>
      'That code is incorrect. Check the SMS and try again.',
    'session-expired' ||
    'code-expired' => 'This code has expired. Request a new code.',
    'too-many-requests' =>
      'Too many verification attempts. Please wait a while and try again.',
    'quota-exceeded' =>
      'The SMS verification quota has been reached. Please try again later.',
    'network-request-failed' ||
    'unavailable' ||
    'deadline-exceeded' => 'Please check your connection and try again.',
    'unauthenticated' => 'Please sign in again to continue.',
    'permission-denied' => 'You do not have access to this information.',
    'resource-exhausted' =>
      'Too many requests. Please wait a moment and try again.',
    'failed-precondition' =>
      'This request is no longer available. Please refresh and try again.',
    'not-found' => 'We could not find this booking.',
    'operation-not-allowed' =>
      'Phone sign-in is not enabled for this Firebase project.',
    'unauthorized-domain' || 'app-not-authorized' =>
      'Phone verification is unavailable on this website address. Please contact the booking office.',
    'captcha-check-failed' ||
    'invalid-app-credential' ||
    'invalid-recaptcha-token' =>
      'The security check failed. Tap Send verification code to start a new check.',
    'recaptcha-expired' =>
      'The security check expired. Tap Send verification code to try again.',
    'missing-client-type' || 'missing-app-credential' =>
      'The phone verification configuration is incomplete. Please check the Firebase web authentication setup.',
    'billing-not-enabled' =>
      'SMS verification is unavailable because billing is not enabled for the Firebase project.',
    'invalid-api-key' || 'api-key-not-valid' =>
      'The Firebase web configuration is invalid. Please check the project API key.',
    _ => 'We could not complete this request. Error: $code.',
  };

  return AppFailure(message, code: code);
}

Future<T> protect<T>(Future<T> Function() run) async {
  try {
    return await run();
  } catch (e) {
    throw friendlyFailure(e);
  }
}

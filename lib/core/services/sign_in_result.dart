import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/server_reach.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Possible outcomes from a native sign-in attempt — Sign in with Apple or
/// Google.
enum SignInOutcome {
  /// User completed the provider flow AND Supabase accepted the identity token.
  success,

  /// User explicitly dismissed the provider's sign-in sheet.
  cancelled,

  /// Google found no account on the device to sign in with (Android's
  /// Credential Manager: "No credential available"). The person can add one
  /// in Settings; nothing is wrong with the app.
  noGoogleAccount,

  /// Sign in with Apple couldn't finish for a reason Apple doesn't name
  /// (`AuthorizationError` 1000) — most often an iPhone with no Apple Account
  /// signed in, or one that restricts it. Nothing is wrong with the app: a
  /// missing entitlement looks the same, so a test checks that instead
  /// (`platform_config_test.dart`).
  appleUnavailable,

  /// The iPhone wouldn't open Google's sign-in page, usually because Safari
  /// is restricted on it (Screen Time, or a managed device). Nothing is wrong
  /// with the app.
  googleUnavailable,

  /// Supabase couldn't be reached to finish signing in: the phone is offline,
  /// or the server is down for a moment.
  serverUnreachable,

  /// A browser has left for the provider's page. How it went is known once it
  /// returns (`WebSignInService.destinationFor`).
  leftForProvider,

  /// The provider returned an error other than cancellation, or Supabase
  /// rejected the identity token (secret/config issues).
  failed,
}

/// What a sign-in that Supabase didn't complete means for the person, reporting
/// it under [context] unless the phone simply had no connection.
SignInResult signInRefused(
  AuthException error,
  StackTrace stack, {
  required String context,
}) {
  if (isUnansweredSignIn(error)) {
    return const SignInResult(SignInOutcome.serverUnreachable);
  }
  ErrorReporter.instance.report(error, stack, context: context);
  // A gateway's own words ("upstream connect error …") mean nothing to anyone.
  return isGatewayFailure(error)
      ? const SignInResult(SignInOutcome.serverUnreachable)
      : SignInResult(SignInOutcome.failed, errorMessage: error.message);
}

/// Result of a native sign-in attempt.
class SignInResult {
  const SignInResult(this.outcome, {this.errorMessage});

  final SignInOutcome outcome;
  final String? errorMessage;

  bool get isSuccess => outcome == SignInOutcome.success;
  bool get isCancelled => outcome == SignInOutcome.cancelled;
}

import 'dart:developer' as developer;

import 'package:beacon_app/core/services/server_reach.dart';
import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// A failure the app expects and tells the person about, with nothing in it to
/// fix. [ErrorReporter] keeps it out of Sentry.
abstract interface class ExpectedFailure implements Exception {}

/// Error-reporting facade: [developer.log] in debug, Sentry in release. Both
/// paths no-op safely when Sentry was never initialized.
class ErrorReporter {
  static final ErrorReporter instance = ErrorReporter._();
  ErrorReporter._();

  /// [context] identifies the call site, e.g. `'HomePage._loadData'`.
  void report(
    Object error,
    StackTrace? stackTrace, {
    String? context,
  }) {
    if (kDebugMode) {
      developer.log(
        context != null ? '[$context] $error' : '$error',
        name: 'ErrorReporter',
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }

    if (error is ExpectedFailure) return;

    // Release path — forward to Sentry if it's been initialized. The Hub is
    // a no-op when not enabled, so this is safe to call unconditionally.
    if (Sentry.isEnabled) {
      Sentry.captureException(
        error,
        stackTrace: stackTrace,
        withScope: (scope) => describe(scope, error, context),
      );
    }
  }

  /// Labels the report with where it happened. When Supabase can't be reached,
  /// every request on screen fails at once and in its own words, so those all
  /// go to one Sentry issue: the outage.
  @visibleForTesting
  static void describe(Scope scope, Object error, String? context) {
    if (context != null) scope.setTag('context', context);
    if (isGatewayFailure(error)) {
      scope.fingerprint = ['supabase-unreachable'];
    }
  }

  /// Whether a web build is being tried on the computer it was made on, where
  /// failures are often staged and are never a visitor's. A phone has no page
  /// address, so there it is false.
  static bool isLocalPage(Uri page) =>
      const {'localhost', '127.0.0.1', '::1'}.contains(page.host);
}

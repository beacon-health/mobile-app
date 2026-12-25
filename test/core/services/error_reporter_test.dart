import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  Scope described(Object error) {
    final scope = Scope(SentryOptions());
    ErrorReporter.describe(scope, error, 'MapFacilities.load');
    return scope;
  }

  test('an outage is one issue, however each request words it', () {
    final scopes = [
      described(const PostgrestException(message: '', code: '504')),
      described(const PostgrestException(message: 'error 521', code: '521')),
      described(
        AuthRetryableFetchException(message: 'upstream', statusCode: '503'),
      ),
    ];
    for (final scope in scopes) {
      expect(scope.fingerprint, scopes.first.fingerprint);
      expect(scope.fingerprint, isNotEmpty);
      expect(scope.tags, {'context': 'MapFacilities.load'});
    }
  });

  test('anything else is left for Sentry to group', () {
    final scope = described(StateError('a bug'));
    expect(scope.fingerprint, isEmpty);
    expect(scope.tags, {'context': 'MapFacilities.load'});
  });

  test('a web build on this computer is local, a site and a phone are not', () {
    for (final page in ['http://localhost:8000/map', 'http://127.0.0.1/']) {
      expect(ErrorReporter.isLocalPage(Uri.parse(page)), isTrue, reason: page);
    }
    // A phone's own Uri.base is a file.
    for (final page in ['https://app.beacon-health.com/map', 'file:///']) {
      expect(ErrorReporter.isLocalPage(Uri.parse(page)), isFalse, reason: page);
    }
  });
}

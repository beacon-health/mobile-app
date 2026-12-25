import 'package:beacon_app/core/services/server_reach.dart';
import 'package:beacon_app/core/services/sign_in_result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  AuthRetryableFetchException signIn(String? status) =>
      AuthRetryableFetchException(
        message: 'upstream connect error',
        statusCode: status,
      );

  test('a gateway that cannot get through is told apart', () {
    for (final code in ['502', '503', '504', '521', '522', '523', '524']) {
      expect(
        isGatewayFailure(PostgrestException(message: '', code: code)),
        isTrue,
        reason: code,
      );
      expect(isGatewayFailure(signIn(code)), isTrue, reason: code);
    }
  });

  test('Supabase answering that something is wrong is not', () {
    // A missing grant, a missing table, a slow query the database stopped,
    // and a schema it could not load.
    for (final code in ['42501', 'PGRST205', '57014', 'PGRST002', null]) {
      expect(
        isGatewayFailure(PostgrestException(message: 'refused', code: code)),
        isFalse,
        reason: '$code',
      );
    }
    expect(isGatewayFailure(signIn('500')), isFalse);
    expect(isGatewayFailure(StateError('504')), isFalse);
  });

  group('signInRefused', () {
    SignInResult refused(AuthException error) =>
        signInRefused(error, StackTrace.empty, context: 'test');

    test('says Beacon could not be reached, not what the gateway said', () {
      for (final status in [null, '503']) {
        final result = refused(signIn(status));
        expect(result.outcome, SignInOutcome.serverUnreachable);
        expect(result.errorMessage, isNull);
      }
    });

    test('any other refusal is a failed sign-in', () {
      for (final error in [signIn('500'), const AuthException('Bad token')]) {
        final result = refused(error);
        expect(result.outcome, SignInOutcome.failed);
        expect(result.errorMessage, error.message);
      }
    });
  });
}

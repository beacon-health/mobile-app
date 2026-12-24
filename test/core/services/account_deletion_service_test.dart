import 'package:beacon_app/core/services/account_deletion_service.dart';
import 'package:beacon_app/core/services/eligibility_preferences_service.dart';
import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/fake_supabase.dart';
import '../../helpers/test_facility.dart';

void main() {
  final zipService = ZipCodeService();
  final answers = EligibilityPreferencesService();
  final recents = RecentFacilitiesService();
  late FakeSupabase server;

  User? signedInUser() => Supabase.instance.client.auth.currentUser;
  Iterable<String> paths() => server.requests.map((r) => r.url.path);

  void expectDeviceUntouched() {
    expect(signedInUser(), isNotNull);
    expect(zipService.zipCode, '60601');
    expect(answers.eligibility.proofOfIncome, isTrue);
    expect(recents.recentFacilities, hasLength(1));
  }

  setUp(() async {
    server = await FakeSupabase.signedIn();
    await zipService.setZipAndLocation('60601', 41.9, -87.6,
        syncToCloud: false);
    await answers.updateEligibility(
      const EligibilityState(proofOfIncome: true),
      syncToCloud: false,
    );
    recents
      ..clear()
      ..addFacility(createTestFacility());
  });

  test('deletes the account, signs out, and clears the device', () async {
    final result = await AccountDeletionService().deleteAccount();

    expect(result.isSuccess, isTrue);
    expect(paths().first, endsWith('/rpc/delete_account'));
    // The function works out whose account from the session, never from the
    // request.
    expect(server.requests.first.body, isNot(contains('user-1')));

    expect(signedInUser(), isNull);
    expect(zipService.zipCode, isNull);
    expect(zipService.hasCompletedOnboarding, isFalse);
    expect(answers.eligibility.proofOfIncome, isFalse);
    expect(recents.recentFacilities, isEmpty);
  });

  test('a refusal leaves the account and the device alone', () async {
    server
      ..status = 400
      ..respond = (_) async => {'message': 'refused', 'code': 'P0001'};

    final result = await AccountDeletionService().deleteAccount();

    expect(result.outcome, AccountDeletionOutcome.failed);
    expect(result.errorMessage, 'refused');
    expectDeviceUntouched();
  });

  test('so does having no connection', () async {
    server.respond = (_) async => throw Exception('offline');

    final result = await AccountDeletionService().deleteAccount();

    expect(result.outcome, AccountDeletionOutcome.failed);
    expectDeviceUntouched();
  });

  test('a sign-out the server refuses still clears the device', () async {
    // The account is gone by then, so its session means nothing there.
    server.respond = (request) async {
      if (request.url.path.endsWith('/logout')) throw Exception('gone');
      return null;
    };

    final result = await AccountDeletionService().deleteAccount();

    expect(result.isSuccess, isTrue);
    expect(paths(), contains(endsWith('/logout')));
    expect(signedInUser(), isNull);
    expect(zipService.zipCode, isNull);
  });

  test('signed out, there is nothing to delete', () async {
    await Supabase.instance.client.auth.signOut();
    server.requests.clear();

    final result = await AccountDeletionService().deleteAccount();

    expect(result.outcome, AccountDeletionOutcome.notSignedIn);
    expect(server.requests, isEmpty);
  });
}

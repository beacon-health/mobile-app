import 'dart:convert';

import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/fake_listings.dart';
import '../../helpers/fake_supabase.dart';

void main() {
  late FakeSupabase server;
  final repository = SupabaseListingRepository();

  setUp(() async => server = await FakeSupabase.signedIn());

  Object? sent() => jsonDecode(server.requests.last.body);
  String function() => server.requests.last.url.pathSegments.last;

  test('reads what the person may do', () async {
    server.respond = (_) async => {
          'beacon_admin': true,
          'waiting_for_review': 3,
          'access_requests': 1,
          'facilities': [
            {'facility_id': 'f1', 'name': 'Clinic', 'pending': 2},
          ],
          'requests': [
            {
              'id': 'r1',
              'facility_id': 'f2',
              'name': 'Pantry',
              'status': 'pending',
              'number': '482913',
            },
            {
              'id': 'r2',
              'facility_id': 'f3',
              'name': 'Shelter',
              'status': 'declined',
              'number': null,
              'review_note': 'Nobody by that name',
            },
          ],
        };
    final access = await repository.access();
    expect(access.isBeaconAdmin, isTrue);
    expect((access.waitingForReview, access.waitingForAccess), (3, 1));
    expect(access.manages('f1'), isTrue);
    expect(access.waitingFor('f2')!.spokenNumber, '482 913');
    expect(access.waitingFor('f3'), isNull);
  });

  test('an ordinary person may do nothing extra', () async {
    server.respond = (_) async => {
          'beacon_admin': false,
          'waiting_for_review': null,
          'access_requests': null,
          'facilities': <Object>[],
          'requests': <Object>[],
        };
    final access = await repository.access();
    expect(access.isBeaconAdmin, isFalse);
    expect(access.facilities, isEmpty);
  });

  test('a facility the person does not manage is null, not an error', () async {
    server.respond = (_) async => null;
    expect(await repository.listing('f1'), isNull);
  });

  test("sends changes under the database's names", () async {
    server.respond = (_) async => 'sent';
    final result = await repository.submit('f1', {
      ListingField.phone: null,
      ListingField.walkIns: 'Y',
    });
    expect(result, SubmitResult.sent);
    expect(function(), 'submit_facility_edits');
    expect(sent(), {
      'p_facility_id': 'f1',
      'p_changes': {'phone': null, 'accepts_walkins': 'Y'},
    });
  });

  test('approves against the value the reviewer saw', () async {
    server.respond = (_) async => 'changed';
    final item = testReview(ListingField.phone, '312-555-0199', live: 'old');
    expect(await repository.approve(item), ReviewResult.changed);
    expect(sent(), containsPair('p_seen', 'old'));
    expect(sent(), containsPair('p_approve', true));
  });

  test('access requests: call, then the number', () async {
    server.respond = (_) async => 'started';
    expect(await repository.startAccessCall('r1'), isNull);
    server.respond = (_) async => 'wrong_number';
    expect(
      await repository.giveAccess('r1', number: '482 913'),
      ReviewResult.wrongNumber,
    );
    expect(function(), 'admin_review_access_request');
    expect(sent(), containsPair('p_number', '482 913'));
    server.respond = (_) async => 'busy';
    expect(
      await repository.requestAccess('f1', name: 'A', role: 'B', contact: 'C'),
      AccessResult.busy,
    );
  });

  test('an answer it does not know is never taken for success', () async {
    server.respond = (_) async => 'something new';
    final item = testReview(ListingField.phone, '1');
    await expectLater(repository.approve(item), throwsStateError);
    await expectLater(repository.submit('f1', {}), throwsStateError);
    await expectLater(repository.confirm('f1'), throwsStateError);
    server.status = 500;
    await expectLater(
      repository.access(),
      throwsA(isA<PostgrestException>()),
    );
  });
}

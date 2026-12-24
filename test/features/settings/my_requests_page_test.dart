import 'package:beacon_app/core/services/facility_feedback_service.dart';
import 'package:beacon_app/core/services/facility_request_service.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/widgets/tag_chip.dart';
import 'package:beacon_app/features/settings/presentation/pages/my_ratings_page.dart';
import 'package:beacon_app/features/settings/presentation/pages/my_requests_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_shell.dart';
import '../../helpers/pump_app.dart';

class _FakeRequests extends FacilityRequestService {
  _FakeRequests(this.entries);

  final List<FacilityRequestEntry> entries;
  bool offline = false;

  /// How the database answers the next change.
  RequestChange answer = RequestChange.done;

  /// Every change asked for, as the database would receive it.
  final List<Map<String, Object?>> changes = [];
  int loads = 0;

  @override
  Future<List<FacilityRequestEntry>> getMine() async {
    loads++;
    return offline ? throw Exception('offline') : entries;
  }

  @override
  Future<RequestChange> edit(
    String id, {
    required String facilityName,
    required String website,
    String? phone,
    String? hours,
    String? address,
    bool reportedClosed = false,
  }) async {
    changes.add({
      'edit': id,
      'name': facilityName,
      'website': website,
      'phone': phone,
      'hours': hours,
      'address': address,
      'closed': reportedClosed,
    });
    return offline ? throw Exception('offline') : answer;
  }

  @override
  Future<RequestChange> withdraw(String id) async {
    changes.add({'withdraw': id});
    return offline ? throw Exception('offline') : answer;
  }
}

class _OfflineRatings extends FacilityFeedbackService {
  @override
  Future<List<FacilityFeedbackEntry>> getMine() async =>
      throw Exception('offline');
}

void main() {
  setUp(() {
    mockPlatformServices();
    GuestModeService().debugUser = testUser();
  });
  tearDown(() => GuestModeService().debugUser = null);

  Future<void> pumpRequests(
    WidgetTester tester,
    List<FacilityRequestEntry> entries,
  ) =>
      pumpThemed(
        tester,
        MyRequestsPage(requestService: _FakeRequests(entries)),
      );

  String subtitleOf(WidgetTester tester, String facilityName) {
    final tile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, facilityName),
    );
    return (tile.subtitle! as Text).data!;
  }

  testWidgets('labels each kind of request', (tester) async {
    await pumpRequests(tester, [
      FacilityRequestEntry(
        id: 'request-1',
        facilityName: 'New Pantry',
        status: 'pending',
        requestType: 'new',
        createdAt: DateTime(2026, 10, 1),
      ),
      FacilityRequestEntry(
        id: 'request-2',
        facilityName: 'Mercy Clinic',
        status: 'approved',
        requestType: 'correction',
        createdAt: DateTime(2026, 10, 2),
      ),
      FacilityRequestEntry(
        id: 'request-3',
        facilityName: 'Old Shelter',
        status: 'pending',
        requestType: 'correction',
        reportedClosed: true,
        createdAt: DateTime(2026, 10, 3),
      ),
    ]);

    expect(subtitleOf(tester, 'New Pantry'), startsWith('New facility'));
    expect(subtitleOf(tester, 'Mercy Clinic'), startsWith('Correction'));
    // A closure is stored as a correction, but reads as what it is.
    expect(subtitleOf(tester, 'Old Shelter'), startsWith('Reported closed'));
  });

  testWidgets('shows the review status of each', (tester) async {
    await pumpRequests(tester, const [
      FacilityRequestEntry(
        id: 'request-4',
        facilityName: 'A',
        status: 'approved',
        requestType: 'new',
      ),
      FacilityRequestEntry(
        id: 'request-5',
        facilityName: 'B',
        status: 'rejected',
        requestType: 'new',
      ),
    ]);

    expect(find.widgetWithText(TagChip, 'Approved'), findsOneWidget);
    expect(find.widgetWithText(TagChip, 'Not approved'), findsOneWidget);
  });

  testWidgets('a failed load says so, and Retry loads them', (tester) async {
    final requests = _FakeRequests(const [
      FacilityRequestEntry(
        id: 'request-6',
        facilityName: 'A',
        status: 'approved',
        requestType: 'new',
      ),
    ])
      ..offline = true;
    await pumpThemed(tester, MyRequestsPage(requestService: requests));

    expect(find.text("Couldn't load your requests"), findsOneWidget);
    expect(find.text('No requests yet'), findsNothing);

    requests.offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
  });

  testWidgets('Your ratings says so too', (tester) async {
    await pumpThemed(tester, MyRatingsPage(feedbackService: _OfflineRatings()));

    expect(find.text("Couldn't load your ratings"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('with no requests, invites one', (tester) async {
    await pumpRequests(tester, const []);

    expect(find.text('No requests yet'), findsOneWidget);
    expect(find.text('Request a facility'), findsOneWidget);
  });

  group('a pending request', () {
    const pantry = FacilityRequestEntry(
      id: 'pantry',
      facilityName: 'New Pantry',
      status: 'pending',
      requestType: 'new',
      website: 'https://pantry.example',
    );
    const clinic = FacilityRequestEntry(
      id: 'clinic',
      facilityName: 'Mercy Clinic',
      status: 'pending',
      requestType: 'correction',
      facilityId: 'facility-9',
      phone: '(312) 555-0100',
      hours: 'Weekdays 9-5',
      streetAddress: '1 Main St',
    );

    Future<_FakeRequests> open(
      WidgetTester tester,
      FacilityRequestEntry entry,
    ) async {
      final requests = _FakeRequests([entry]);
      await pumpThemed(tester, MyRequestsPage(requestService: requests));
      await tester.tap(find.text(entry.facilityName));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      return requests;
    }

    testWidgets('opens filled in, and saves what changed', (tester) async {
      final requests = await open(tester, pantry);
      expect(find.text('Edit request'), findsOneWidget);
      expect(find.text('https://pantry.example'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'New Pantry'),
        'Newer Pantry',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(requests.changes.single['edit'], 'pantry');
      expect(requests.changes.single['name'], 'Newer Pantry');
      expect(requests.changes.single['website'], 'https://pantry.example');
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.text("Changes saved. We'll review them soon."),
        findsOneWidget,
      );
      expect(requests.loads, 2, reason: 'the list shows the change');
    });

    testWidgets('still needs a name and a website', (tester) async {
      final requests = await open(tester, pantry);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'https://pantry.example'),
        ' ',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter the facility website'), findsOneWidget);
      expect(requests.changes, isEmpty);
    });

    testWidgets('a correction keeps every field it was sent with',
        (tester) async {
      final requests = await open(tester, clinic);
      await tester.ensureVisible(find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(requests.changes.single, {
        'edit': 'clinic',
        'name': 'Mercy Clinic',
        'website': '',
        'phone': '(312) 555-0100',
        'hours': 'Weekdays 9-5',
        'address': '1 Main St',
        'closed': true,
      });
    });

    for (final entry in [pantry, clinic]) {
      testWidgets('is withdrawn after asking (${entry.id})', (tester) async {
        final requests = await open(tester, entry);
        await tester.tap(find.text('Withdraw'));
        await tester.pumpAndSettle();
        expect(find.text('Withdraw this request?'), findsOneWidget);
        expect(requests.changes, isEmpty);

        await tester.tap(find.widgetWithText(FilledButton, 'Withdraw'));
        await tester.pumpAndSettle();

        expect(requests.changes, [
          {'withdraw': entry.id},
        ]);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Request withdrawn.'), findsOneWidget);
        expect(requests.loads, 2);
      });
    }

    testWidgets('is kept when the question is cancelled', (tester) async {
      final requests = await open(tester, pantry);
      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      expect(requests.changes, isEmpty);
      expect(find.text('Edit request'), findsOneWidget);
    });

    testWidgets('says so when a review got there first', (tester) async {
      final requests = await open(tester, pantry);
      requests.answer = RequestChange.noLongerPending;
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(
        find.text("This request is no longer pending, so it can't be changed."),
        findsOneWidget,
      );
      expect(requests.loads, 2, reason: 'the list shows the new status');
    });

    testWidgets('asks to wait while it is being checked', (tester) async {
      final requests = await open(tester, clinic);
      requests.answer = RequestChange.beingChecked;
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.textContaining('checking this request'), findsOneWidget);
    });

    testWidgets('a failed withdrawal says so', (tester) async {
      final requests = await open(tester, pantry);
      requests.offline = true;
      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Withdraw'));
      await tester.pumpAndSettle();

      expect(
        find.text("Couldn't withdraw your request. Please try again."),
        findsOneWidget,
      );
    });
  });

  testWidgets('a request that is no longer pending does not open',
      (tester) async {
    await pumpRequests(tester, [
      for (final status in ['approved', 'rejected', 'withdrawn'])
        FacilityRequestEntry(
          id: status,
          facilityName: 'The $status one',
          status: status,
          requestType: 'new',
        ),
    ]);

    expect(find.widgetWithText(TagChip, 'Withdrawn'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    for (final tile in tester.widgetList<ListTile>(find.byType(ListTile))) {
      expect(tile.onTap, isNull);
    }
  });
}

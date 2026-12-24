import 'package:beacon_app/core/services/facility_feedback_service.dart';
import 'package:beacon_app/core/services/facility_request_service.dart';
import 'package:beacon_app/core/widgets/tag_chip.dart';
import 'package:beacon_app/features/settings/presentation/pages/my_ratings_page.dart';
import 'package:beacon_app/features/settings/presentation/pages/my_requests_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

class _FakeRequests extends FacilityRequestService {
  _FakeRequests(this.entries);

  final List<FacilityRequestEntry> entries;
  bool offline = false;

  @override
  Future<List<FacilityRequestEntry>> getMine() async =>
      offline ? throw Exception('offline') : entries;
}

class _OfflineRatings extends FacilityFeedbackService {
  @override
  Future<List<FacilityFeedbackEntry>> getMine() async =>
      throw Exception('offline');
}

void main() {
  setUp(mockPlatformServices);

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
        facilityName: 'New Pantry',
        status: 'pending',
        requestType: 'new',
        createdAt: DateTime(2026, 10, 1),
      ),
      FacilityRequestEntry(
        facilityName: 'Mercy Clinic',
        status: 'approved',
        requestType: 'correction',
        createdAt: DateTime(2026, 10, 2),
      ),
      FacilityRequestEntry(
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
        facilityName: 'A',
        status: 'approved',
        requestType: 'new',
      ),
      FacilityRequestEntry(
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
}

import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/features/map/domain/models/facility_closure.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/domain/models/open_status.dart';
import 'package:beacon_app/features/map/presentation/pages/facility_details_page.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/app_shell.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_facility.dart';

void main() {
  Facility closed(String? kind, [String? reopensOn]) => Facility.fromSupabase({
        'id': 'x',
        'facility_name': 'Test',
        'operational': 'Y',
        'operating_hours': 'M: 9:00AM-5:00PM, T: 9:00AM-5:00PM',
        'closure': kind,
        'reopens_on': reopensOn,
      });

  // A Monday, and the Tuesday after.
  final monday = DateTime(2026, 10, 12, 10);
  final tuesday = DateTime(2026, 10, 13, 10);

  test('a closed facility is not open, whatever its hours say', () {
    expect(closed(null).isOpenAt(monday), isTrue);
    for (final facility in [closed('permanent'), closed('temporary')]) {
      expect(facility.isOpenAt(monday), isFalse);
      expect(facility.copyWith(isFavorite: true).isOpenAt(monday), isFalse);
    }
    expect(
      OpenStatus.of(closed('permanent'), monday),
      const OpenStatus(OpenState.permanentlyClosed),
    );
  });

  test('a temporary closure ends by itself on its day', () {
    final facility = closed('temporary', '2026-10-13');
    expect(facility.isOpenAt(monday), isFalse);
    expect(
      OpenStatus.of(facility, monday),
      OpenStatus(OpenState.temporarilyClosed,
          reopensOn: DateTime(2026, 10, 13)),
    );
    expect(facility.isOpenAt(tuesday), isTrue);
  });

  test('a kind from a newer version is no closure', () {
    expect(closed('seasonal').closure, isNull);
  });

  test('Recently viewed remembers it', () async {
    SharedPreferences.setMockInitialValues({});
    final recents = RecentFacilitiesService()
      ..clear()
      ..addFacility(closed('temporary', '2099-01-05'));
    await pumpEventQueue();
    await recents.init();
    expect(
      recents.recentFacilities.last.closure,
      FacilityClosure.temporary(reopensOn: DateTime(2099, 1, 5)),
    );
    recents.clear();
  });

  testWidgets('the page says so before anything else', (tester) async {
    await resetAppState(tester);
    Future<void> show(FacilityClosure? closure) => pumpThemed(
          tester,
          ChangeNotifierProvider(
            create: (_) =>
                FacilityProvider(repository: FakeFacilityRepository()),
            child: FacilityDetailsPage(
              facility: createTestFacility(closure: closure),
              onToggleFavorite: () {},
              onLaunchUrl: (_) async {},
            ),
          ),
        );
    await show(null);
    expect(find.text('Temporarily closed'), findsNothing);
    await show(const FacilityClosure.temporary());
    expect(find.text('Temporarily closed'), findsOneWidget);
    expect(find.text('Check with them before you go.'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Temporarily closed')).dy,
      lessThan(tester.getTopLeft(find.text('Directions')).dy),
    );
  });
}

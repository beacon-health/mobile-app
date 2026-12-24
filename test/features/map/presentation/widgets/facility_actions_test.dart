import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_actions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_facility.dart';

void main() {
  Future<void> pumpActions(WidgetTester tester, double width) => pumpThemed(
        tester,
        Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: FacilityActions(
                facility: createTestFacility(
                  phones: const [PhoneContact(number: '3125550100')],
                  website: 'https://example.org',
                ),
                onLaunchUrl: (_) async {},
              ),
            ),
          ),
        ),
        size: const Size(900, 844),
      );

  double top(WidgetTester tester, String label) =>
      tester.getTopLeft(find.text(label)).dy;

  testWidgets('all four share a row where their labels fit', (tester) async {
    await pumpActions(tester, 760);

    for (final label in ['Call', 'Website', 'Share']) {
      expect(top(tester, label), top(tester, 'Directions'), reason: label);
    }
  });

  testWidgets('they take two rows rather than break a word', (tester) async {
    await pumpActions(tester, 360);

    expect(top(tester, 'Call'), top(tester, 'Directions'));
    expect(top(tester, 'Website'), greaterThan(top(tester, 'Directions')));
    expect(top(tester, 'Share'), top(tester, 'Website'));
    expect(tester.takeException(), isNull);
  });
}

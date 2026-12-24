import 'package:beacon_app/features/map/domain/models/eligibility_model.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/visit_overview.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_facility.dart';

void main() {
  final launched = <String>[];
  setUp(launched.clear);

  Future<AppLocalizations> pump(WidgetTester tester, Facility facility) async {
    mockPlatformServices();
    await pumpThemed(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: VisitOverview(
            facility: facility,
            onLaunchUrl: (url) async => launched.add(url),
          ),
        ),
      ),
    );
    return AppLocalizations.of(tester.element(find.byType(VisitOverview)))!;
  }

  testWidgets('sorts what is known under its headings, in order',
      (tester) async {
    final l10n = await pump(
      tester,
      createTestFacility(
        eligibility: const FacilityEligibility(
          insuranceRequired: EligibilityValue.no,
          acceptsWalkins: EligibilityValue.yes,
          proofOfResidency: EligibilityValue.yes,
          slidingScaleAvailable: EligibilityValue.yes,
          serviceArea: 'Residents of Glenview only',
          ageRestriction: '60+',
        ),
        otherEligibilitySummary: 'Photo ID may be required.',
      ),
    );
    final order = [
      l10n.visitTitle,
      l10n.visitNotNeeded,
      l10n.visitWalkIn,
      l10n.eligInsuranceRequired,
      l10n.visitNeeded,
      l10n.eligProofOfResidency,
      l10n.eligProofOfResidencyHint,
      l10n.visitCost,
      l10n.chipSlidingScale,
      l10n.visitGoodToKnow,
      l10n.visitWhoFor,
      '60+',
      'Residents of Glenview only',
      'Photo ID may be required.',
    ];
    final tops = [
      for (final text in order) tester.getTopLeft(find.text(text)).dy,
    ];
    expect(tops, [...tops]..sort());
  });

  testWidgets('a heading with nothing under it is not there', (tester) async {
    final l10n = await pump(
      tester,
      createTestFacility(
        eligibility: const FacilityEligibility(
          freeServicesAvailable: EligibilityValue.yes,
        ),
      ),
    );
    expect(find.text(l10n.visitCost), findsOneWidget);
    // What is free is some services, not the visit.
    expect(find.text('Free services available'), findsOneWidget);
    expect(find.text(l10n.visitNotNeeded), findsNothing);
    expect(find.text(l10n.visitNeeded), findsNothing);
    expect(find.text(l10n.visitGoodToKnow), findsNothing);
    expect(find.text(l10n.visitNothingKnown), findsNothing);
  });

  testWidgets('with nothing on file it says so, and offers a call',
      (tester) async {
    final l10n = await pump(
      tester,
      createTestFacility(
        eligibility: const FacilityEligibility(),
        phones: const [PhoneContact(number: '3125550100')],
        website: 'https://example.org',
      ),
    );
    expect(find.text(l10n.visitNothingKnown), findsOneWidget);
    await tester.tap(find.textContaining(l10n.visitCallAndAsk));
    expect(launched, ['tel:3125550100']);
  });

  testWidgets('the website stands in for a missing phone', (tester) async {
    final l10n = await pump(
      tester,
      createTestFacility(website: 'https://example.org'),
    );
    expect(find.textContaining(l10n.visitCallAndAsk), findsNothing);
    await tester.tap(find.textContaining(l10n.visitCheckWebsite));
    expect(launched, ['https://example.org']);
  });

  testWidgets('with neither, there is nothing to press', (tester) async {
    final l10n = await pump(tester, createTestFacility());
    expect(find.textContaining(l10n.visitNotSure), findsNothing);
    expect(find.text(l10n.visitNothingKnown), findsOneWidget);
  });
}

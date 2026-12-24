import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/map/domain/models/eligibility_model.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_card.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/visit_overview.dart';
import 'package:beacon_app/features/map/utils/facility_formatting.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_facility.dart';

Future<void> _pumpCard(
  WidgetTester tester,
  Facility facility, {
  bool isExpanded = false,
  VoidCallback? onToggleExpand,
  VoidCallback? onToggleFavorite,
  VoidCallback? onViewDetails,
  LatLng? origin,
  Size size = phoneSize,
}) {
  mockPlatformServices();
  return pumpThemed(
    tester,
    Scaffold(
      body: SingleChildScrollView(
        child: FacilityCard(
          facility: facility,
          isExpanded: isExpanded,
          onToggleExpand: onToggleExpand ?? () {},
          onToggleFavorite: onToggleFavorite ?? () {},
          buildCategoryIcon: FacilityCategoryIcons.buildCategoryIcon,
          onLaunchUrl: (_) async {},
          onViewDetails: onViewDetails ?? () {},
          origin: origin,
        ),
      ),
    ),
    size: size,
  );
}

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(FacilityCard)))!;

void main() {
  testWidgets('a collapsed row is the name, then city, state and kind',
      (tester) async {
    // Less to read on the Map: no street address, no description preview.
    await _pumpCard(
      tester,
      createTestFacility(
        name: 'Near North Health',
        description: 'Clinic for the whole family',
        address: '1276 N Clybourn Ave, Chicago, IL 60610',
        categoryDetail: 'Community Health Center',
      ),
    );

    expect(find.text('Near North Health'), findsOneWidget);
    expect(find.text('Chicago, IL • Community Health Center'), findsOneWidget);
    expect(find.textContaining('Clybourn'), findsNothing);
    expect(find.text('Clinic for the whole family'), findsNothing);
    expect(find.text(_l10n(tester).cardDirections), findsNothing);
  });

  testWidgets('the second line drops whichever part is missing',
      (tester) async {
    await _pumpCard(tester, createTestFacility());
    expect(find.text('Chicago, IL'), findsOneWidget);

    await _pumpCard(
      tester,
      createTestFacility(city: '', state: '', categoryDetail: 'Food Pantry'),
    );
    expect(find.text('Food Pantry'), findsOneWidget);
  });

  testWidgets('the whole row shows the details, the arrow included',
      (tester) async {
    var toggles = 0;
    await _pumpCard(
      tester,
      createTestFacility(name: 'CARPLS'),
      onToggleExpand: () => toggles++,
    );
    await tester.tap(find.text('CARPLS'));
    // The arrow is only a cue: a tap on it lands on the row beneath.
    await tester.tap(find.byIcon(Icons.expand_more));
    expect(toggles, 2);
  });

  testWidgets('a row is one button that says what it will do', (tester) async {
    await _pumpCard(tester, createTestFacility(name: 'CARPLS'));
    final l10n = _l10n(tester);

    expect(
      tester.getSemantics(find.text('CARPLS')),
      isSemantics(isButton: true, onTapHint: l10n.cardShowDetails),
    );
    // The arrow isn't a second control to find.
    expect(find.byTooltip(l10n.cardShowDetails), findsNothing);

    await _pumpCard(
      tester,
      createTestFacility(name: 'CARPLS'),
      isExpanded: true,
    );
    expect(
      tester.getSemantics(find.text('CARPLS')),
      isSemantics(isButton: true, onTapHint: l10n.cardHideDetails),
    );
  });

  testWidgets('a long name is one line until the row opens', (tester) async {
    const name = 'Public Health Institute Of Metropolitan Chicago Downtown';
    Text nameText() => tester.widget<Text>(find.text(name));

    await _pumpCard(tester, createTestFacility(name: name));
    expect(nameText().maxLines, 1);
    expect(nameText().overflow, TextOverflow.ellipsis);

    await _pumpCard(tester, createTestFacility(name: name), isExpanded: true);
    expect(nameText().maxLines, isNull);
  });

  testWidgets('the arrow sits at the bottom-right of a longer header',
      (tester) async {
    // A name that wraps once the row opens: the arrow follows it down rather
    // than sitting halfway up the text.
    const name = 'Public Health Institute Of Metropolitan Chicago Downtown';
    await _pumpCard(
      tester,
      createTestFacility(name: name, categoryDetail: 'Community Clinic'),
      isExpanded: true,
    );
    final caption = tester.getRect(
      find.text('Chicago, IL • Community Clinic'),
    );
    final arrow = tester.getRect(find.byIcon(Icons.expand_less));
    final card = tester.getRect(find.byType(Card));

    expect(arrow.bottom, greaterThanOrEqualTo(caption.bottom));
    expect(card.right - arrow.right, lessThan(AppSizes.minTouchTarget / 2));
    expect(
      arrow.bottom,
      lessThanOrEqualTo(tester.getTopLeft(find.text('Directions')).dy),
    );
  });

  testWidgets('the arrow tucks under the heart, keeping a short row short',
      (tester) async {
    await _pumpCard(
      tester,
      createTestFacility(name: 'CARPLS', categoryDetail: 'Legal'),
      // Wide enough for one line of caption in the test font.
      size: const Size(780, 844),
    );
    final heart = tester.getRect(
      find.ancestor(
        of: find.byTooltip(_l10n(tester).cardSave('CARPLS')),
        matching: find.byType(IconButton),
      ),
    );
    final arrow = tester.getRect(find.byIcon(Icons.expand_more));

    expect(arrow.center.dx, closeTo(heart.center.dx, 1));
    expect(arrow.top, greaterThan(heart.top));
    // No taller than the heart, the arrow, and the card's margins: the
    // arrow is a cue, not a second button.
    expect(
      tester.getSize(find.byType(Card)).height,
      lessThanOrEqualTo(
        AppSizes.minTouchTarget + AppIconSize.lg + 4 * AppSpacing.xs,
      ),
    );
  });

  testWidgets('call and website appear only when the facility has them',
      (tester) async {
    await _pumpCard(tester, createTestFacility(), isExpanded: true);
    var l10n = _l10n(tester);
    expect(find.text(l10n.cardCall), findsNothing);
    expect(find.text(l10n.cardWebsite), findsNothing);

    final launched = <String>[];
    final semantics = tester.ensureSemantics();
    mockPlatformServices();
    await pumpThemed(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: FacilityCard(
            facility: createTestFacility(
              phones: const [PhoneContact(number: '3125550100')],
              website: 'https://example.org',
            ),
            isExpanded: true,
            onToggleExpand: () {},
            onToggleFavorite: () {},
            buildCategoryIcon: FacilityCategoryIcons.buildCategoryIcon,
            onLaunchUrl: (url) async => launched.add(url),
            onViewDetails: () {},
          ),
        ),
      ),
    );
    l10n = _l10n(tester);
    await tester.tap(find.text(l10n.cardCall));
    await tester.tap(find.text(l10n.cardWebsite));
    expect(launched, ['tel:3125550100', 'https://example.org']);
    // A screen reader hears the number, not just "Call".
    expect(
      find.bySemanticsLabel(l10n.cardCallNumber('(312) 555-0100')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('the heart is full-size and named', (tester) async {
    await _pumpCard(tester, createTestFacility(name: 'CARPLS'));
    final heart = find.byTooltip(_l10n(tester).cardSave('CARPLS'));
    expect(heart, findsOneWidget);
    final size = tester.getSize(
      find.ancestor(of: heart, matching: find.byType(IconButton)).first,
    );
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('a saved facility offers to remove it', (tester) async {
    await _pumpCard(
      tester,
      createTestFacility(name: 'CARPLS', isFavorite: true),
    );
    expect(
      find.byTooltip(_l10n(tester).cardUnsave('CARPLS')),
      findsOneWidget,
    );
  });

  testWidgets('the heart reports taps', (tester) async {
    var toggles = 0;
    await _pumpCard(
      tester,
      createTestFacility(),
      onToggleFavorite: () => toggles++,
    );
    await tester.tap(find.byIcon(Icons.favorite_border));
    expect(toggles, 1);
  });

  testWidgets('a record with no address falls back to city and state',
      (tester) async {
    await _pumpCard(
      tester,
      createTestFacility(
        address: Facility.addressUnavailable,
        city: 'Tulsa',
        state: 'OK',
      ),
    );

    expect(find.text('Tulsa, OK'), findsOneWidget);
    expect(find.text(Facility.addressUnavailable), findsNothing);
  });

  testWidgets('with a place to measure from, the distance leads the caption',
      (tester) async {
    await _pumpCard(
      tester,
      createTestFacility(categoryDetail: 'Food Pantry'),
      // About 0.7 miles south of the facility.
      origin: const LatLng(41.8681, -87.6298),
    );
    expect(find.text('0.7 mi • Food Pantry'), findsOneWidget);
    expect(find.textContaining('Chicago'), findsNothing);
  });

  group('facts on a row', () {
    const eligibility = FacilityEligibility(
      freeServicesAvailable: EligibilityValue.yes,
      slidingScaleAvailable: EligibilityValue.yes,
      acceptsMedicaid: EligibilityValue.yes,
      acceptsWalkins: EligibilityValue.yes,
      proofOfIncome: EligibilityValue.yes,
      proofOfResidency: EligibilityValue.yes,
    );

    testWidgets('are at most three: cost, access, papers', (tester) async {
      await _pumpCard(tester, createTestFacility(eligibility: eligibility));
      expect(find.text('Free services'), findsOneWidget);
      expect(find.text('Walk in'), findsOneWidget);
      expect(find.text('Bring 2 papers'), findsOneWidget);
      expect(find.text('Medicaid accepted'), findsNothing);
      expect(find.text('Sliding scale'), findsNothing);
    });

    testWidgets('give way to "Before you go" once the row opens',
        (tester) async {
      await _pumpCard(
        tester,
        createTestFacility(eligibility: eligibility),
        isExpanded: true,
      );
      final l10n = _l10n(tester);
      expect(find.text(l10n.factWalkIn), findsNothing);
      expect(find.text(l10n.visitTitle), findsOneWidget);
    });

    testWidgets('are absent when nothing is known', (tester) async {
      await _pumpCard(
        tester,
        createTestFacility(eligibility: const FacilityEligibility()),
      );
      expect(find.byType(VisitFactsLine), findsNothing);
    });
  });

  testWidgets('an open card leads to the details page, and leaves them there',
      (tester) async {
    var opened = 0;
    await _pumpCard(
      tester,
      createTestFacility(address: '35 E Wacker Dr, Chicago, IL 60601'),
      isExpanded: true,
      onViewDetails: () => opened++,
    );
    final l10n = _l10n(tester);
    expect(find.text('35 E Wacker Dr, Chicago, IL 60601'), findsNothing);
    expect(find.text(l10n.cardHours), findsNothing);
    await tester.ensureVisible(find.text(l10n.cardViewMoreDetails));
    await tester.tap(find.text(l10n.cardViewMoreDetails));
    expect(opened, 1);
  });
}

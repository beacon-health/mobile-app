import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/dashed_vertical_divider.dart';
import 'package:beacon_app/core/widgets/tag_chip.dart';
import 'package:beacon_app/features/map/domain/models/eligibility_model.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/pages/facility_details_page.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_details.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../helpers/app_shell.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_facility.dart';

Future<FacilityProvider> _pumpDetails(
  WidgetTester tester,
  Facility facility, {
  VoidCallback? onToggleFavorite,
  VoidCallback? onRate,
  VoidCallback? onSubmitCorrection,
  Size size = phoneSize,
}) async {
  mockPlatformServices();
  final provider = FacilityProvider(repository: FakeFacilityRepository([]));
  addTearDown(provider.dispose);
  await pumpThemed(
    tester,
    ChangeNotifierProvider<FacilityProvider>.value(
      value: provider,
      child: FacilityDetailsPage(
        facility: facility,
        onToggleFavorite: onToggleFavorite ?? () {},
        onLaunchUrl: (_) async {},
        onRate: onRate,
        onSubmitCorrection: onSubmitCorrection,
      ),
    ),
    size: size,
  );
  return provider;
}

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(FacilityDetailsPage)))!;

void main() {
  testWidgets('the street address sits under Directions', (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(
        address: '35 E Wacker Dr, Chicago, IL 60601',
        categoryDetail: 'Legal Aid',
      ),
    );

    final address = find.text('35 E Wacker Dr, Chicago, IL 60601');
    expect(address, findsOneWidget);
    expect(
      tester.getTopLeft(address).dy,
      greaterThan(
        tester.getTopLeft(find.text(_l10n(tester).cardDirections)).dy,
      ),
    );
    // The line under the name stays short.
    expect(find.text('Chicago, IL • Legal Aid'), findsOneWidget);
  });

  testWidgets('a tap copies the street address and says so on iOS',
      (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await _pumpDetails(
      tester,
      createTestFacility(address: '35 E Wacker Dr, Chicago, IL 60601'),
    );
    final l10n = _l10n(tester);

    // The copy icon is the cue; the whole row is the target.
    expect(find.byIcon(Icons.content_copy_outlined), findsOneWidget);
    await tester.tap(find.text('35 E Wacker Dr, Chicago, IL 60601'));
    await tester.pump();

    expect(copied, '35 E Wacker Dr, Chicago, IL 60601');
    expect(find.text(l10n.cardAddressCopied), findsOneWidget);
    expect(
      tester.getSemantics(find.text('35 E Wacker Dr, Chicago, IL 60601')),
      isSemantics(onTapHint: l10n.cardCopyAddress),
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a one-line address sits midway between buttons and divider',
      (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(
        address: '35 E Wacker Dr, Chicago, IL 60601',
        description: 'Free legal aid',
      ),
      size: const Size(1200, 844),
    );
    final address =
        tester.getRect(find.text('35 E Wacker Dr, Chicago, IL 60601'));
    final buttons = tester.getRect(
      find
          .ancestor(
            of: find.text(_l10n(tester).cardDirections),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          )
          .first,
    );
    // The divider's line is drawn at the middle of its box.
    final divider = tester
        .widgetList<Divider>(find.byType(Divider))
        .map((d) => tester.getRect(find.byWidget(d)))
        .where((r) => r.top > address.bottom)
        .reduce((a, b) => a.top < b.top ? a : b);

    final above = address.top - buttons.bottom;
    final below = divider.center.dy - address.bottom;
    expect((above - below).abs(), lessThanOrEqualTo(AppSpacing.xs));
  });

  testWidgets('the free chip says what is free', (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(
        eligibility: const FacilityEligibility(
          freeServicesAvailable: EligibilityValue.yes,
        ),
      ),
    );
    expect(find.text('Free services available'), findsOneWidget);
    expect(find.text('Free'), findsNothing);
  });

  test('only iOS gets the app\'s own "copied" message', () {
    expect(FacilityDetails.confirmsCopy(TargetPlatform.iOS), isTrue);
    expect(FacilityDetails.confirmsCopy(TargetPlatform.android), isFalse);
  });

  testWidgets('shows when the listing was last checked, and only then',
      (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(lastCheckedAt: DateTime(2026, 10, 3, 12)),
    );
    expect(find.text('Last updated: 10/03/2026'), findsOneWidget);

    await _pumpDetails(tester, createTestFacility());
    expect(find.textContaining('Last updated'), findsNothing);
  });

  group('hours', () {
    const week = [
      OperatingHours(day: 'mon', opensAt: '09:00', closesAt: '17:00'),
      OperatingHours(day: 'tue', opensAt: '09:00', closesAt: '17:00'),
      OperatingHours(day: 'wed', opensAt: '09:00', closesAt: '17:00'),
      OperatingHours(day: 'thu', opensAt: '09:00', closesAt: '17:00'),
      OperatingHours(day: 'fri', opensAt: '09:00', closesAt: '16:00'),
    ];

    testWidgets('a week sits in two columns, read down then across',
        (tester) async {
      // One column left half the card empty beside it. The test font is
      // about twice as wide as Inter, so the screen is too.
      await _pumpDetails(
        tester,
        createTestFacility(hours: week),
        size: const Size(780, 844),
      );

      final mon = tester.getTopLeft(find.text('Mon'));
      final wed = tester.getTopLeft(find.text('Wed'));
      final thu = tester.getTopLeft(find.text('Thu'));
      expect(wed.dx, mon.dx);
      expect(wed.dy, greaterThan(mon.dy));
      expect(thu.dy, mon.dy);
      expect(thu.dx, greaterThan(mon.dx));
    });

    testWidgets('stays in one column when two would not fit', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3.1;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pumpDetails(
        tester,
        createTestFacility(hours: week),
      );

      expect(
        tester.getTopLeft(find.text('Thu')).dx,
        tester.getTopLeft(find.text('Mon')).dx,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a rule runs between the two columns, and none beside one',
        (tester) async {
      await _pumpDetails(
        tester,
        createTestFacility(hours: week),
        size: const Size(780, 844),
      );
      final rule = tester.getRect(find.byType(DashedVerticalDivider));
      expect(rule.left, greaterThan(tester.getTopLeft(find.text('Mon')).dx));
      expect(
        rule.right,
        lessThanOrEqualTo(tester.getTopLeft(find.text('Thu')).dx),
      );
      // As tall as the longer column.
      expect(rule.top, lessThanOrEqualTo(tester.getRect(find.text('Mon')).top));
      expect(
        rule.bottom,
        greaterThanOrEqualTo(tester.getRect(find.text('Wed')).bottom),
      );

      await _pumpDetails(
        tester,
        createTestFacility(hours: week.sublist(0, 3)),
      );
      expect(find.byType(DashedVerticalDivider), findsNothing);
    });

    testWidgets('a closed day and an unknown day say which they are',
        (tester) async {
      await _pumpDetails(
        tester,
        createTestFacility(
          hours: const [
            OperatingHours(day: 'mon', opensAt: '09:00', closesAt: '17:00'),
            OperatingHours(day: 'sat'),
            OperatingHours(day: 'sun', isClosed: true),
          ],
        ),
      );
      final l10n = _l10n(tester);

      double rowOf(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(rowOf(l10n.cardHoursUnknown), rowOf('Sat'));
      expect(rowOf(l10n.cardHoursClosed), rowOf('Sun'));
    });

    testWidgets('a day that closes for lunch is named once, notes and all',
        (tester) async {
      await _pumpDetails(
        tester,
        createTestFacility(
          hours: const [
            OperatingHours(day: 'mon', opensAt: '09:00', closesAt: '12:00'),
            OperatingHours(day: 'mon', opensAt: '13:00', closesAt: '17:00'),
            OperatingHours(
              day: 'sat',
              opensAt: '09:00',
              closesAt: '12:00',
              note: '1st Saturday only',
            ),
          ],
        ),
      );

      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('9:00am - 12:00pm'), findsOneWidget);
      expect(find.text('1:00pm - 5:00pm'), findsOneWidget);
      expect(find.text('9:00am - 12:00pm (1st Saturday only)'), findsOneWidget);
    });

    testWidgets('a divider closes the section before the links under it',
        (tester) async {
      await _pumpDetails(
        tester,
        createTestFacility(hours: week),
        onRate: () {},
      );
      final l10n = _l10n(tester);
      final hours = tester.getTopLeft(find.text(l10n.cardHours)).dy;
      final rate = tester
          .getTopLeft(find.textContaining(l10n.cardRatePromptAction).last)
          .dy;

      final between =
          tester.widgetList<Divider>(find.byType(Divider)).where((divider) {
        final y = tester.getTopLeft(find.byWidget(divider)).dy;
        return y > hours && y < rate;
      });
      expect(between, hasLength(1));
    });

    testWidgets('a few days stay in one column', (tester) async {
      await _pumpDetails(
        tester,
        createTestFacility(hours: week.sublist(0, 3)),
      );

      expect(
        tester.getTopLeft(find.text('Wed')).dx,
        tester.getTopLeft(find.text('Mon')).dx,
      );
    });
  });

  testWidgets('the page puts directions under the name, then hours',
      (tester) async {
    await _pumpDetails(tester, createTestFacility());
    final l10n = _l10n(tester);
    expect(find.text(l10n.cardDirections), findsOneWidget);
    expect(find.text(l10n.cardHours), findsOneWidget);
    expect(find.text(l10n.cardContactForHours), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(l10n.cardDirections)).dy,
      lessThan(tester.getTopLeft(find.text(l10n.cardHours)).dy),
    );
  });

  testWidgets('only "yes" eligibility attributes become chips', (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(
        services: const [],
        eligibility: const FacilityEligibility(
          acceptsWalkins: EligibilityValue.yes,
          telehealthAvailable: EligibilityValue.yes,
          wheelchairAccessible: EligibilityValue.no,
        ),
      ),
    );
    final l10n = _l10n(tester);
    expect(find.text(l10n.cardAtAGlance), findsOneWidget);
    expect(find.byType(TagChip), findsNWidgets(2));
    expect(find.text(l10n.chipWalkIns), findsOneWidget);
    expect(find.text(l10n.chipTelehealth), findsOneWidget);
    expect(find.text(l10n.chipAccessible), findsNothing);
  });

  testWidgets('services render as chips without a summary', (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(services: const ['Primary Care', 'Dental']),
    );
    expect(find.byType(TagChip), findsNWidgets(2));
    expect(find.text('Dental'), findsOneWidget);
  });

  testWidgets('a services summary replaces the chips and adds a disclaimer',
      (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(
        services: const ['Primary Care'],
        servicesSummary: 'Free checkups for adults.',
      ),
    );
    expect(find.text('Free checkups for adults.'), findsOneWidget);
    expect(
      find.text(_l10n(tester).cardServicesAiDisclaimer),
      findsOneWidget,
    );
    expect(find.byType(TagChip), findsNothing);
  });

  testWidgets('Medicaid shows as a chip only when accepted', (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(
        eligibility: const FacilityEligibility(
          acceptsMedicaid: EligibilityValue.yes,
        ),
      ),
    );
    expect(
      find.widgetWithText(TagChip, _l10n(tester).chipMedicaid),
      findsOneWidget,
    );

    for (final value in [EligibilityValue.no, EligibilityValue.unknown]) {
      await _pumpDetails(
        tester,
        createTestFacility(
          eligibility: FacilityEligibility(acceptsMedicaid: value),
        ),
      );
      expect(
        find.widgetWithText(TagChip, _l10n(tester).chipMedicaid),
        findsNothing,
        reason: value.name,
      );
    }
  });

  testWidgets('income limit and service area show as labelled lines',
      (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(
        eligibility: const FacilityEligibility(
          incomeLimit: 'At or below 200% of the Federal Poverty Level',
          serviceArea: 'DeKalb County residents only',
        ),
      ),
    );
    final l10n = _l10n(tester);

    expect(find.text(l10n.cardAtAGlance), findsOneWidget);
    expect(
      find.textContaining(
        'Income limit: At or below 200% of the Federal Poverty Level',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Service area: DeKalb County residents only',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('a facility with none of the new fields shows no empty section',
      (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(eligibility: const FacilityEligibility()),
    );

    expect(find.text(_l10n(tester).cardAtAGlance), findsNothing);
    expect(
        find.textContaining('Income limit', findRichText: true), findsNothing);
  });

  testWidgets('rate and correction rows appear only with their callbacks',
      (tester) async {
    await _pumpDetails(tester, createTestFacility());
    final l10n = _l10n(tester);
    expect(
        find.text(l10n.cardRatePromptAction, findRichText: true), findsNothing);

    var rated = 0;
    var corrected = 0;
    await _pumpDetails(
      tester,
      createTestFacility(),
      onRate: () => rated++,
      onSubmitCorrection: () => corrected++,
    );
    await tester.tap(find.byIcon(Icons.thumbs_up_down_outlined));
    await tester.tap(find.byIcon(Icons.edit_note_outlined));
    expect((rated, corrected), (1, 1));
  });

  testWidgets('the heart follows the favorites, not the page', (tester) async {
    var taps = 0;
    final provider = await _pumpDetails(
      tester,
      createTestFacility(id: 'carpls', name: 'CARPLS'),
      onToggleFavorite: () => taps++,
    );
    final l10n = _l10n(tester);
    await tester.tap(find.byTooltip(l10n.cardSave('CARPLS')));
    expect(taps, 1);

    provider.applyFavoriteIds({'carpls'});
    await tester.pump();
    expect(find.byTooltip(l10n.cardUnsave('CARPLS')), findsOneWidget);
  });

  testWidgets('no Walk-ins tag where the listing also says to book',
      (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(
        eligibility: const FacilityEligibility(
          acceptsWalkins: EligibilityValue.yes,
          appointmentOnly: EligibilityValue.yes,
          telehealthAvailable: EligibilityValue.yes,
        ),
      ),
    );
    final l10n = _l10n(tester);
    expect(find.text(l10n.chipTelehealth), findsOneWidget);
    expect(find.text(l10n.chipWalkIns), findsNothing);
  });

  testWidgets('who a place is for is under At a glance', (tester) async {
    await _pumpDetails(
      tester,
      createTestFacility(
        eligibility: const FacilityEligibility(restrictedGroups: 'men only'),
      ),
    );
    expect(find.text(_l10n(tester).cardAtAGlance), findsOneWidget);
    expect(find.textContaining('Men only'), findsOneWidget);
  });
}

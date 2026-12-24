import 'package:beacon_app/core/services/facility_request_service.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/core/widgets/empty_state.dart';
import 'package:beacon_app/core/widgets/sign_in_prompt_dialog.dart';
import 'package:beacon_app/features/auth/presentation/pages/location_choice_page.dart';
import 'package:beacon_app/features/auth/presentation/pages/login_page.dart';
import 'package:beacon_app/features/auth/presentation/pages/zip_entry_page.dart';
import 'package:beacon_app/features/map/constants/facility_categories.dart';
import 'package:beacon_app/features/map/data/facility_repository.dart';
import 'package:beacon_app/features/map/domain/models/eligibility_model.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/pages/facility_details_page.dart';
import 'package:beacon_app/features/map/presentation/pages/place_page.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_card.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_list_panel.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/components/filter_modal.dart';
import 'package:beacon_app/features/map/utils/facility_formatting.dart';
import 'package:beacon_app/features/profile/presentation/pages/profile_page.dart';
import 'package:beacon_app/features/settings/presentation/pages/my_requests_page.dart';
import 'package:beacon_app/features/settings/presentation/pages/settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/app_shell.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_facility.dart';

/// Every screen, at the text sizes people actually set: 200% (Android's
/// largest) and 310% (iOS's largest accessibility size), on a small phone and
/// in the language with the longest strings.
///
/// A layout that can't hold its text throws an overflow error, which fails
/// the test. The test font is also wider than Inter, so a screen that passes
/// here has room to spare on a device.
void main() {
  const smallPhone = Size(360, 640);
  // A saved location a little off the map's built-in default, so the map
  // goes to it at street zoom as it does for a real user.
  const home = LatLng(41.8850, -87.6220);
  const scales = [2.0, 3.1];

  /// A facility with every section the card can show.
  final busy = createTestFacility(
    id: 'busy',
    name: 'First Baptist Congregational Church of Chicago Community Pantry',
    description: 'Food pantry and hot meals, with referrals to housing help.',
    address: '1613 W Washington Blvd, Chicago, IL 60612',
    categoryBroad: FacilityCategories.categoryBroadValues.first,
    categoryDetail: 'Crisis & Mental Health Support',
    lastCheckedAt: DateTime(2026, 10, 3),
    website: 'https://example.org',
    phones: const [PhoneContact(number: '3125550100')],
    services: const ['Food pantry', 'Hot meals', 'Housing referrals'],
    servicesSummary: 'Groceries twice a month and a hot lunch on weekdays.',
    otherEligibilitySummary: 'Bring a bag. Open to anyone in Cook County.',
    hours: const [
      OperatingHours(day: 'mon', opensAt: '09:00', closesAt: '17:00'),
      OperatingHours(day: 'wed', opensAt: '09:00', closesAt: '17:00'),
      OperatingHours(day: 'sat'),
    ],
    eligibility: const FacilityEligibility(
      acceptsMedicaid: EligibilityValue.yes,
      acceptsWalkins: EligibilityValue.yes,
      insuranceRequired: EligibilityValue.no,
      proofOfResidency: EligibilityValue.yes,
      slidingScaleAvailable: EligibilityValue.yes,
      freeServicesAvailable: EligibilityValue.yes,
      otherLanguages: EligibilityValue.yes,
      incomeLimit: 'At or below 200% of the Federal Poverty Level',
      serviceArea: 'Cook County residents',
    ),
    location: LatLng(home.latitude + 0.001, home.longitude),
  );

  void useTextScale(WidgetTester tester, double scale) {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  for (final scale in scales) {
    group('at ${(scale * 100).round()}% text', () {
      for (final locale in const [Locale('en'), Locale('es')]) {
        final language = locale.languageCode;

        Future<void> pumpPage(WidgetTester tester, Widget page) async {
          useTextScale(tester, scale);
          await pumpThemed(tester, page, size: smallPhone, locale: locale);
        }

        testWidgets('onboarding fits ($language)', (tester) async {
          await resetAppState(tester);
          for (final Widget page in const [
            LoginPage(),
            LocationChoicePage(),
            ZipEntryPage(locationOff: true),
          ]) {
            await pumpPage(tester, page);
            expect(tester.takeException(), isNull, reason: '$page');
          }
        }, variant: shippingPlatforms);

        testWidgets('a facility link that leads nowhere fits ($language)',
            (tester) async {
          await resetAppState(tester);
          final repository = FakeFacilityRepository([]);
          Future<void> pumpPlace() async {
            await pumpPage(
              tester,
              Provider<FacilityRepositoryBase>.value(
                value: repository,
                child: ChangeNotifierProvider<RecentFacilitiesService>.value(
                  value: RecentFacilitiesService(),
                  child: PlacePage(key: UniqueKey(), facilityId: 'gone'),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byType(EmptyState), findsOneWidget);
          }

          await pumpPlace();
          repository.offline = true;
          await pumpPlace();
        });

        testWidgets('Settings fits ($language)', (tester) async {
          await resetAppState(tester);
          await pumpPage(tester, const SettingsPage());
          await tester.drag(find.byType(ListView), const Offset(0, -2000));
          await tester.pumpAndSettle();
        });

        testWidgets('Profile fits, guest and signed in ($language)',
            (tester) async {
          await resetAppState(tester);
          await pumpPage(tester, const ProfilePage());
          await tester.drag(find.byType(ListView), const Offset(0, -3000));
          await tester.pumpAndSettle();

          GuestModeService().debugUser = testUser(
            email: 'a.very.long.address@example.org',
            name: 'Maria Guadalupe Rodriguez Hernandez',
          );
          await pumpPage(tester, const ProfilePage());
          await tester.drag(find.byType(ListView), const Offset(0, -6000));
          await tester.pumpAndSettle();
        });

        testWidgets('Your requests fits, with one open ($language)',
            (tester) async {
          await resetAppState(tester);
          await pumpPage(tester, MyRequestsPage(requestService: _Requests()));
          for (final type in ['new', 'correction']) {
            await tester.ensureVisible(find.text('A pending $type'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('A pending $type'));
            await tester.pumpAndSettle();
            expect(find.byType(AlertDialog), findsOneWidget);
            await tester.tapAt(Offset.zero);
            await tester.pumpAndSettle();
          }
          await tester.drag(find.byType(ListView), const Offset(0, -2000));
          await tester.pumpAndSettle();
          expect(find.text('A withdrawn correction'), findsOneWidget);
        });

        testWidgets('the sign-in prompt fits ($language)', (tester) async {
          await resetAppState(tester);
          await pumpPage(
            tester,
            Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showSignInPromptDialog(context),
                  child: const Text('open'),
                ),
              ),
            ),
          );
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
          expect(find.byType(Dialog), findsOneWidget);
        });

        testWidgets('the filter sheet fits ($language)', (tester) async {
          await resetAppState(tester);
          await pumpPage(
            tester,
            Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => FilterModal(
                      selectedCategories: const {'medical_clinic'},
                      availableCategories: FacilityCategories.serviceTagKeys,
                      selectedPreferenceRequirements: const {},
                      showFavoritesOnly: false,
                      showOpenNowOnly: true,
                      resultCount: (_) => 128,
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          );
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
          expect(find.byType(FilterModal), findsOneWidget);
        });
      }

      testWidgets('Home and Map fit, with a facility open', (tester) async {
        useTextScale(tester, scale);
        await resetAppState(tester);
        await saveLocation(home);
        final maps = await pumpAppShell(
          tester,
          repository: FakeFacilityRepository([
            busy,
            createTestFacility(
              id: 'other',
              name: 'Near North Health Service',
              location: LatLng(home.latitude + 0.004, home.longitude),
            ),
          ]),
          size: smallPhone,
        );
        final map = maps.mapStartingAtZoom(12);

        // Home, top to bottom.
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -2000),
        );
        await settle(tester);

        // Map: the list, a row opened in place, then the facility sheet.
        await openTab(tester, 'Map');
        // The row's icon, at its top: the rest of a row can sit below the
        // fold of the panel at these sizes, and the whole row is the button.
        final rowIcon = find
            .descendant(
              of: find.byType(FacilityListPanel),
              matching: find.byType(CategoryIcon),
            )
            .first;
        await tester.tap(rowIcon);
        await settle(tester);
        expect(find.text('Directions'), findsOneWidget);
        await tester.tap(rowIcon);
        await settle(tester);

        maps.tapMarker(map, const MarkerId('busy'));
        await settle(tester);
        expect(find.byType(FacilityCard), findsOneWidget);
        expect(find.textContaining('200%'), findsOneWidget);

        // And everything else, on its own page.
        await tester.ensureVisible(find.text('View more details'));
        await settle(tester);
        await tester.tap(find.text('View more details'));
        await settle(tester);
        expect(find.byType(FacilityDetailsPage), findsOneWidget);
        await tester.drag(
          find.byType(SingleChildScrollView).last,
          const Offset(0, -6000),
        );
        await settle(tester);
      });
    });
  }
}

class _Requests extends FacilityRequestService {
  @override
  Future<List<FacilityRequestEntry>> getMine() async => [
        for (final (status, type) in const [
          ('pending', 'new'),
          ('pending', 'correction'),
          ('rejected', 'new'),
          ('withdrawn', 'correction'),
        ])
          FacilityRequestEntry(
            id: '$status $type',
            facilityName: 'A $status $type',
            status: status,
            requestType: type,
            website: 'https://example.org',
            createdAt: DateTime(2026, 12, 24),
          ),
      ];
}

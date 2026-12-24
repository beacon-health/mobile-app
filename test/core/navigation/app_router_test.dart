import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/navigation/app_router.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/features/auth/presentation/pages/login_page.dart';
import 'package:beacon_app/features/home/presentation/widgets/main_nav_bar.dart';
import 'package:beacon_app/features/map/presentation/pages/facility_details_page.dart';
import 'package:beacon_app/features/map/presentation/pages/map_page.dart';
import 'package:beacon_app/features/map/presentation/pages/place_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/app_shell.dart';
import '../../helpers/test_facility.dart';

/// Opening screens by address, as a browser does.
void main() {
  group('redirectFor', () {
    String? go(String path, {bool isOnboarded = true, bool isGuest = false}) =>
        redirectFor(Uri.parse(path),
            isOnboarded: isOnboarded, isGuest: isGuest);

    test('the first screen depends on whether Beacon knows where to look', () {
      expect(go('/'), AppRoutes.home);
      expect(go('/welcome'), AppRoutes.home);
      expect(go('/', isOnboarded: false), AppRoutes.welcome);
      expect(go('/welcome', isOnboarded: false), isNull);
    });

    test('no tab opens before onboarding', () {
      for (final path in [...AppRoutes.tabs, AppRoutes.myRatings]) {
        expect(go(path, isOnboarded: false), AppRoutes.welcome, reason: path);
        expect(go(path), isNull, reason: path);
      }
    });

    test('a guest is kept out of what belongs to an account', () {
      expect(go(AppRoutes.eligibility, isGuest: true), AppRoutes.location);
      expect(go(AppRoutes.myRatings, isGuest: true), AppRoutes.profile);
      expect(go(AppRoutes.myRequests, isGuest: true), AppRoutes.profile);
      expect(go(AppRoutes.map, isGuest: true), isNull);
    });

    test("a facility's page opens for anyone", () {
      expect(
        go(AppRoutes.place('a'), isOnboarded: false, isGuest: true),
        isNull,
      );
    });
  });

  group('by address', () {
    late FakeFacilityRepository repository;

    setUp(() {
      repository = FakeFacilityRepository([
        createTestFacility(id: 'a', name: 'Loop Clinic', location: chicago),
      ]);
    });

    String address(WidgetTester tester) => GoRouter.of(
          tester.element(find.byType(Scaffold).first),
        ).routerDelegate.currentConfiguration.uri.path;

    testWidgets('each tab has its own', (tester) async {
      await resetAppState(tester);
      await pumpAppShell(
        tester,
        repository: repository,
        location: AppRoutes.settings,
      );
      expect(selectedTab(tester), NavTab.settings);

      await openTab(tester, 'Map');
      expect(address(tester), AppRoutes.map);
    });

    testWidgets('changing tabs keeps the map as it was', (tester) async {
      await resetAppState(tester);
      await pumpAppShell(tester, repository: repository);
      await openTab(tester, 'Map');
      final map = tester.state(find.byType(MapPage));

      await openTab(tester, 'Settings');
      await openTab(tester, 'Map');

      expect(tester.state(find.byType(MapPage)), same(map));
    });

    testWidgets('one Beacon does not have leads to the first screen',
        (tester) async {
      await resetAppState(tester);
      await pumpAppShell(
        tester,
        repository: repository,
        location: '/no/such/page',
      );
      expect(selectedTab(tester), NavTab.home);
    });

    testWidgets('a guest who types an account page gets the Profile tab',
        (tester) async {
      await resetAppState(tester);
      await pumpAppShell(
        tester,
        repository: repository,
        location: AppRoutes.myRatings,
      );
      expect(selectedTab(tester), NavTab.profile);
      expect(GuestModeService().isGuest, isTrue);
    });
  });

  testWidgets('a sign-in that failed says so, and a guest can carry on',
      (tester) async {
    await resetAppState(tester);
    await pumpAppShell(
      tester,
      repository: FakeFacilityRepository(),
      location: '${AppRoutes.signedIn}?error=server_error',
    );
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Sign-in failed. Please try again.'), findsOneWidget);

    // Already set up, so there is no location to ask for again.
    await tester.tap(find.text('Continue as guest'));
    await settle(tester);
    expect(selectedTab(tester), NavTab.home);
  });

  group("a facility's link", () {
    late FakeFacilityRepository repository;

    Future<void> open(WidgetTester tester, String id) async {
      await resetAppState(tester);
      repository = FakeFacilityRepository([
        createTestFacility(id: 'a', name: 'Loop Clinic', location: chicago),
      ]);
      await pumpAppShell(
        tester,
        repository: repository,
        location: AppRoutes.place(id),
      );
    }

    testWidgets('looks the facility up and shows it', (tester) async {
      await open(tester, 'a');

      expect(find.byType(FacilityDetailsPage), findsOneWidget);
      expect(find.text('Loop Clinic'), findsOneWidget);
      expect(RecentFacilitiesService().recentFacilities.single.id, 'a');

      // Nothing is beneath it, so back leads to the map.
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(selectedTab(tester), NavTab.map);
    });

    testWidgets('opens before onboarding, and leads there', (tester) async {
      await resetAppState(tester);
      await ZipCodeService().clear();
      await pumpAppShell(
        tester,
        repository: FakeFacilityRepository([
          createTestFacility(id: 'a', name: 'Loop Clinic', location: chicago),
        ]),
        location: AppRoutes.place('a'),
      );
      expect(find.text('Loop Clinic'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('says so when the facility is gone', (tester) async {
      await open(tester, 'closed');

      expect(find.text("This place isn't in Beacon"), findsOneWidget);
      await tester.tap(find.text('Find care near you'));
      await settle(tester);
      expect(selectedTab(tester), NavTab.map);
    });

    testWidgets('a failed look-up is not "gone", and can be retried',
        (tester) async {
      await resetAppState(tester);
      repository = FakeFacilityRepository([
        createTestFacility(id: 'a', name: 'Loop Clinic', location: chicago),
      ])
        ..offline = true;
      await pumpAppShell(
        tester,
        repository: repository,
        location: AppRoutes.place('a'),
      );
      expect(find.text("Couldn't load this place"), findsOneWidget);
      expect(find.text("This place isn't in Beacon"), findsNothing);

      repository.offline = false;
      await tester.tap(find.text('Retry'));
      await settle(tester);
      expect(find.text('Loop Clinic'), findsOneWidget);
    });

    testWidgets('a look-up over the search limit says to wait', (tester) async {
      await resetAppState(tester);
      repository = FakeFacilityRepository([])..limited = true;
      await pumpAppShell(
        tester,
        repository: repository,
        location: AppRoutes.place('a'),
      );

      expect(find.text("Couldn't load this place"), findsOneWidget);
      expect(
        find.text(
          'Too many searches in a short time. Wait a minute, then try again.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a guest who saves it is asked to sign in', (tester) async {
      await open(tester, 'a');
      expect(find.byType(PlacePage), findsOneWidget);
      await tester.tap(find.byTooltip('Save Loop Clinic'));
      await settle(tester);
      expect(find.byType(Dialog), findsOneWidget);
    });
  });
}

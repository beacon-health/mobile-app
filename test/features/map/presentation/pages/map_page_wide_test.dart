import 'package:beacon_app/core/services/accessibility_settings.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/maps_availability.dart';
import 'package:beacon_app/features/home/presentation/widgets/main_nav_bar.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/presentation/pages/managed_facility_page.dart';
import 'package:beacon_app/features/map/constants/map_constants.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_details.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_list_panel.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/components/filter_chip.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/components/filter_modal.dart';
import 'package:beacon_app/features/map/utils/map_geometry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/app_shell.dart';
import '../../../../helpers/fake_google_maps.dart';
import '../../../../helpers/fake_listings.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_facility.dart';

/// The list beside the map: a laptop browser, or a folding phone opened and
/// turned sideways. And under it: a tablet held upright.

void main() {
  const home = LatLng(41.8850, -87.6220);
  final near = createTestFacility(
    id: 'near',
    name: 'Near Clinic',
    location: LatLng(home.latitude + 0.0010, home.longitude),
  );
  final mid = createTestFacility(
    id: 'mid',
    name: 'Mid Pantry',
    location: LatLng(home.latitude + 0.0060, home.longitude + 0.0030),
  );

  late FakeGoogleMaps maps;
  late FakeMap map;

  Future<void> pumpMap(
    WidgetTester tester, {
    Size size = wideSize,
    ListingRepository listings = const NoListingBackend(),
  }) async {
    await resetAppState(tester);
    if (listings.isAvailable) GuestModeService().debugUser = testUser();
    await saveLocation(home);
    maps = await pumpAppShell(
      tester,
      repository: FakeFacilityRepository([near, mid]),
      size: size,
      listings: listings,
    );
    await openTab(tester, 'Map');
    map = maps.tabMap;
  }

  Rect listRect(WidgetTester tester) =>
      tester.getRect(find.byType(FacilityListPanel));
  Rect mapRect(WidgetTester tester) => tester.getRect(
        find.byWidgetPredicate(
          (w) =>
              w is GoogleMap &&
              w.initialCameraPosition.zoom != MapConstants.homeCutoutZoom,
        ),
      );

  void expectCenteredOn(LatLng point) {
    expect(map.camera.target.latitude, closeTo(point.latitude, 1e-6));
    expect(map.camera.target.longitude, closeTo(point.longitude, 1e-6));
  }

  testWidgets('tabs, list, and map stand side by side', (tester) async {
    await pumpMap(tester);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    final rail = tester.getRect(find.byType(NavigationRail));
    expect(listRect(tester).left, greaterThanOrEqualTo(rail.right));
    expect(mapRect(tester).left, listRect(tester).right);
    expect(mapRect(tester).size.height, wideSize.height);
    expect(find.text('Near Clinic'), findsOneWidget);
  });

  testWidgets('every filter is in view without scrolling sideways',
      (tester) async {
    await pumpMap(tester);

    final list = listRect(tester);
    for (final chip in tester.widgetList(find.byType(CustomFilterChip))) {
      final rect = tester.getRect(find.byWidget(chip));
      expect(rect.left, greaterThanOrEqualTo(list.left));
      expect(rect.right, lessThanOrEqualTo(list.right));
    }
  });

  for (final size in [phoneSize, wideSize]) {
    testWidgets('without Google Maps the list still works (${size.width})',
        (tester) async {
      MapsAvailability.isMissing = true;
      addTearDown(() => MapsAvailability.isMissing = false);
      await resetAppState(tester);
      await saveLocation(home);
      await pumpAppShell(
        tester,
        repository: FakeFacilityRepository([near, mid]),
        size: size,
      );
      await openTab(tester, 'Map');

      expect(find.byType(GoogleMap), findsNothing);
      expect(find.text("The map couldn't load"), findsOneWidget);
      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      expect(find.text('Directions'), findsOneWidget);
    });
  }

  for (final size in [phoneSize, wideSize]) {
    testWidgets('the notice replaces a map Google refuses (${size.width})',
        (tester) async {
      addTearDown(() => MapsAvailability.isMissing = false);
      await pumpMap(tester, size: size);
      expect(find.byType(GoogleMap), findsOneWidget);

      // Google only turns the key down once the map is up.
      MapsAvailability.isMissing = true;
      await settle(tester);

      expect(find.byType(GoogleMap, skipOffstage: false), findsNothing);
      expect(find.text("The map couldn't load"), findsOneWidget);
      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      expect(find.text('Directions'), findsOneWidget);
    });
  }

  testWidgets('opening a row centers its pin, and closing it goes back',
      (tester) async {
    await pumpMap(tester);
    final before = map.camera;

    await tester.tap(find.text('Mid Pantry'));
    await settle(tester);
    expect(find.text('Directions'), findsOneWidget);
    expectCenteredOn(mid.location);

    await pressBack(tester);
    expect(find.text('Directions'), findsNothing);
    expect(map.camera, before);
    expect(selectedTab(tester), NavTab.map);

    // Nothing is left open, so back leaves the tab.
    await pressBack(tester);
    expect(selectedTab(tester), NavTab.home);
  });

  testWidgets('a pin opens in place of the list, with a way back',
      (tester) async {
    await pumpMap(tester);

    maps.tapMarker(map, const MarkerId('near'));
    await settle(tester);
    expect(find.text('Directions'), findsOneWidget);
    expect(find.byType(FacilityListPanel), findsNothing);
    expectCenteredOn(near.location);

    await tester.tap(find.text('Back to list'));
    await settle(tester);
    expect(find.byType(FacilityListPanel), findsOneWidget);

    maps.tapMarker(map, const MarkerId('near'));
    await settle(tester);
    await pressBack(tester);
    expect(find.byType(FacilityListPanel), findsOneWidget);
    expect(selectedTab(tester), NavTab.map);
  });

  testWidgets('tapping the map closes the card and leaves the list up',
      (tester) async {
    await pumpMap(tester);
    maps.tapMarker(map, const MarkerId('near'));
    await settle(tester);

    maps.tapMap(map, home);
    await settle(tester);
    expect(find.text('Near Clinic'), findsOneWidget);
    expect(find.text('Directions'), findsNothing);

    maps.tapMap(map, home);
    await settle(tester);
    expect(find.text('Near Clinic'), findsOneWidget);
  });

  testWidgets('"Open Map as a list" doesn\'t trap the back button',
      (tester) async {
    await pumpMap(tester);
    await AccessibilitySettings().setOpenMapAsList(true);
    await settle(tester);

    await pressBack(tester);

    expect(selectedTab(tester), NavTab.home);
  });

  testWidgets('unfolding keeps the map, the camera, and the open facility',
      (tester) async {
    await pumpMap(tester, size: phoneSize);
    maps.tapMarker(map, const MarkerId('near'));
    await settle(tester);
    final camera = map.camera;

    await resizeWindow(tester, wideSize);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Directions'), findsOneWidget);
    expect(map.disposed, isFalse);
    expect(map.camera, camera);
    expect(maps.maps, hasLength(2), reason: 'Home and Map, neither rebuilt');

    await resizeWindow(tester, phoneSize);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Directions'), findsOneWidget);
    expect(map.disposed, isFalse);
    expect(selectedTab(tester), NavTab.map);
  });

  testWidgets('nothing overflows on a short, wide screen with large text',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    // An iPhone Duo, open and turned sideways.
    await pumpMap(tester, size: const Size(951, 669));
    maps.tapMarker(map, const MarkerId('near'));
    await settle(tester);

    expect(find.text('Directions'), findsOneWidget);
  });

  /// An iPad held upright.
  const upright = Size(834, 1194);

  /// An iPhone Duo, open and upright.
  const openDuo = Size(669, 951);

  for (final (size, columns) in [(upright, 2), (openDuo, 1)]) {
    testWidgets('$size: the list is under the map, in $columns column(s)',
        (tester) async {
      await pumpMap(tester, size: size);

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(listRect(tester).top, mapRect(tester).bottom);
      expect(listRect(tester).width, size.width);
      expect(
        tester.getRect(find.byType(TextField)).bottom,
        lessThan(mapRect(tester).bottom),
      );
      final first = tester.getRect(find.text('Near Clinic'));
      final second = tester.getRect(find.text('Mid Pantry'));
      if (columns == 2) {
        expect(second.top, first.top);
        expect(second.left, greaterThan(size.width / 2));
      } else {
        expect(second.top, greaterThan(first.top));
      }
    });

    testWidgets('$size: the saved area opens clear of the search bar',
        (tester) async {
      await pumpMap(tester, size: size);

      // The camera points north of the area, which puts it lower on screen.
      final pixelsLower = MapGeometry.distanceMeters(home, map.camera.target) /
          MapGeometry.metersPerPixel(home.latitude, map.camera.zoom);
      expect(map.camera.target.latitude, greaterThan(home.latitude));
      final view = mapRect(tester);
      final chrome = tester.getRect(find.text('Filters')).bottom;
      final onScreen = view.center.dy + pixelsLower;
      expect(onScreen, greaterThan(chrome));
      expect(onScreen, closeTo((chrome + view.bottom) / 2, 24));
    });
  }

  testWidgets('a window as short as a phone on its side keeps them abreast',
      (tester) async {
    await pumpMap(tester, size: const Size(700, 390));

    expect(listRect(tester).right, mapRect(tester).left);
    expect(tester.takeException(), isNull);
  });

  for (final size in [wideSize, upright, openDuo]) {
    testWidgets('$size: an open facility offers whoever runs it a way in',
        (tester) async {
      final listings = FakeListings()
        ..listings['mid'] = testListing(id: 'mid', name: 'Mid Pantry')
        ..accessNow = const ListingAccess(
          facilities: [ManagedFacility(id: 'mid', name: 'Mid Pantry')],
        );
      await pumpMap(tester, size: size, listings: listings);

      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      final ask = find.textContaining('Are you a facility admin?');
      await tester.ensureVisible(ask);
      await settle(tester);
      await tester.tap(ask);
      await settle(tester);
      expect(find.text('Send request'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);

      await tester.tap(find.text('Back to list'));
      await settle(tester);
      await tester.tap(find.text('Mid Pantry'));
      await settle(tester);
      final manage = find.textContaining('You manage this facility');
      await tester.ensureVisible(manage);
      await settle(tester);
      await tester.tap(manage);
      await settle(tester);
      expect(find.byType(ManagedFacilityPage), findsOneWidget);
    });

    testWidgets("$size: a row opens in the list's place, with everything",
        (tester) async {
      await pumpMap(tester, size: size);

      await tester.tap(find.text('Mid Pantry'));
      await settle(tester);

      expect(find.byType(FacilityListPanel), findsNothing);
      expect(find.byType(FacilityDetails), findsOneWidget);
      expect(find.text('View more details'), findsNothing);
      // Under the search bar, "centered" is centered in what it leaves.
      if (size == wideSize) expectCenteredOn(mid.location);

      // Looking around the map doesn't close it.
      maps.userMovesCamera(
        map,
        CameraPosition(target: near.location, zoom: map.camera.zoom),
      );
      await settle(tester);
      expect(find.byType(FacilityDetails), findsOneWidget);

      await tester.tap(find.text('Back to list'));
      await settle(tester);
      expect(find.byType(FacilityListPanel), findsOneWidget);
    });

    testWidgets("$size: the filters open in the list's place", (tester) async {
      await pumpMap(tester, size: size);
      final list = listRect(tester);

      await tester.tap(find.text('Filters').first);
      await settle(tester);
      expect(find.byType(FilterModal), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(FacilityListPanel), findsNothing);
      final filters = tester.getRect(find.byType(FilterModal));
      expect(filters.left, greaterThanOrEqualTo(list.left));
      expect(filters.right, lessThanOrEqualTo(list.right));

      // Back closes them and nothing else.
      await pressBack(tester);
      expect(find.byType(FilterModal), findsNothing);
      expect(find.text('Near Clinic'), findsOneWidget);
      expect(selectedTab(tester), NavTab.map);

      await tester.tap(find.text('Filters').first);
      await settle(tester);
      await tester.tap(find.widgetWithText(SwitchListTile, 'Open now'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No results'));
      await settle(tester);
      expect(find.byType(FilterModal), findsNothing);
      expect(find.text('Near Clinic'), findsNothing);
    });
  }

  testWidgets('choices not yet applied survive a change of size',
      (tester) async {
    await pumpMap(tester);
    await tester.tap(find.text('Filters'));
    await settle(tester);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Open now'));
    await tester.pumpAndSettle();

    for (final size in [phoneSize, upright, wideSize]) {
      await resizeWindow(tester, size);
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Open now'),
            )
            .value,
        isTrue,
        reason: '$size',
      );
    }
    await pressBack(tester);
    expect(find.byType(FacilityListPanel), findsOneWidget);
  });

  testWidgets("a search takes the list's place back from an open facility",
      (tester) async {
    await pumpMap(tester, size: upright);
    await tester.tap(find.text('Mid Pantry'));
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'Near');
    await settle(tester);

    expect(find.byType(FacilityListPanel), findsOneWidget);
    expect(find.text('Near Clinic'), findsOneWidget);
    expect(find.text('Mid Pantry'), findsNothing);
  });

  testWidgets('the list is where it was after a place is closed',
      (tester) async {
    await resetAppState(tester);
    await saveLocation(home);
    maps = await pumpAppShell(
      tester,
      repository: FakeFacilityRepository([
        for (var i = 0; i < 30; i++)
          createTestFacility(
            id: 'f$i',
            name: 'Place $i',
            location: LatLng(home.latitude + i * 0.0001, home.longitude),
          ),
      ]),
      size: wideSize,
    );
    await openTab(tester, 'Map');
    await tester.drag(find.byType(FacilityListPanel), const Offset(0, -900));
    await settle(tester);
    final row = find.textContaining('Place ').hitTestable().at(3);
    final name = tester.widget<Text>(row).data!;
    final before = tester.getTopLeft(row);

    await tester.tap(row);
    await settle(tester);
    await tester.tap(find.text('Back to list'));
    await settle(tester);

    expect(tester.getTopLeft(find.text(name)), before);
  });

  testWidgets('nothing overflows under the map with large text',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpMap(tester, size: openDuo);
    await tester.tap(find.text('Filters'));
    await settle(tester);
    await pressBack(tester);
    maps.tapMarker(map, const MarkerId('near'));
    await settle(tester);

    expect(find.text('Directions'), findsOneWidget);
  });
}

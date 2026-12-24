import 'package:beacon_app/core/services/accessibility_settings.dart';
import 'package:beacon_app/core/services/maps_availability.dart';
import 'package:beacon_app/features/home/presentation/widgets/main_nav_bar.dart';
import 'package:beacon_app/features/map/constants/map_constants.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_list_panel.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/components/filter_chip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/app_shell.dart';
import '../../../../helpers/fake_google_maps.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_facility.dart';

/// The list beside the map: a laptop browser, or a folding phone opened and
/// turned sideways.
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

  Future<void> pumpMap(WidgetTester tester, {Size size = wideSize}) async {
    await resetAppState(tester);
    await saveLocation(home);
    maps = await pumpAppShell(
      tester,
      repository: FakeFacilityRepository([near, mid]),
      size: size,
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
}

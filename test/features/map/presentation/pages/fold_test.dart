import 'package:beacon_app/features/home/presentation/widgets/main_nav_bar.dart';
import 'package:beacon_app/features/map/constants/map_constants.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_list_panel.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/components/filter_modal.dart';
import 'package:duo_kit/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/app_shell.dart';
import '../../../../helpers/fake_google_maps.dart';
import '../../../../helpers/test_facility.dart';

/// iPhone Duo: the tabs take the strip the system keeps free for them, and
/// nothing on the map page lies across the fold while the phone is half open.
void main() {
  const home = LatLng(41.8850, -87.6220);
  final near = createTestFacility(
    id: 'near',
    name: 'Near Clinic',
    location: LatLng(home.latitude + 0.0010, home.longitude),
  );

  late FakeGoogleMaps maps;
  late FakeMap map;

  /// Folds, opens, or turns the phone under the running app.
  Future<void> pose(WidgetTester tester, FoldTestPose pose) async {
    final data = pose.data;
    FakeViewPadding insets(EdgeInsets e) => FakeViewPadding(
          left: e.left,
          top: e.top,
          right: e.right,
          bottom: e.bottom,
        );
    tester.view
      ..physicalSize = data.size
      ..padding = insets(data.padding)
      ..viewPadding = insets(data.viewPadding)
      ..displayFeatures = data.displayFeatures;
    await settle(tester);
  }

  Future<void> pumpMap(WidgetTester tester, FoldTestPose start) async {
    await resetAppState(tester);
    await saveLocation(home);
    maps = await pumpAppShell(
      tester,
      repository: FakeFacilityRepository([near]),
      size: start.data.size,
    );
    await pose(tester, start);
    await openTab(tester, 'Map');
    map = maps.tabMap;
  }

  Rect tabs(WidgetTester tester) => tester.getRect(find.byType(NavigationRail));
  Rect list(WidgetTester tester) =>
      tester.getRect(find.byType(FacilityListPanel));
  Rect mapRect(WidgetTester tester) => tester.getRect(
        find.byWidgetPredicate(
          (w) =>
              w is GoogleMap &&
              w.initialCameraPosition.zoom != MapConstants.homeCutoutZoom,
        ),
      );
  Rect fold(FoldTestPose pose) => pose.data.displayFeatures.last.bounds;

  final onIPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

  testWidgets(
    'closed, the tabs sit in the strip, below the camera and clock',
    (tester) async {
      const closed = FoldTestPose.duoCoverWithOcclusions;
      await pumpMap(tester, closed);

      expect(find.byType(NavigationBar), findsNothing);
      expect(tabs(tester).right, closed.data.size.width);
      expect(
        tabs(tester).width,
        greaterThanOrEqualTo(closed.data.padding.right),
      );
      expect(
        tester.getRect(find.text('Home')).top,
        greaterThan(closed.data.displayFeatures.last.bounds.bottom),
      );
      expect(mapRect(tester).left, 0);
      expect(mapRect(tester).right, tabs(tester).left);
    },
    variant: onIPhone,
  );

  testWidgets(
    'open and upright, the tabs run along the bottom',
    (tester) async {
      await pumpMap(tester, FoldTestPose.duoInnerPortrait);

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    },
    variant: onIPhone,
  );

  testWidgets(
    'open and sideways, the list stands beside the map and the tabs keep to '
    'the strip',
    (tester) async {
      await pumpMap(tester, FoldTestPose.duoInnerLandscape);

      expect(tabs(tester).right, 951);
      expect(list(tester).left, 0);
      expect(mapRect(tester).left, list(tester).right);
      expect(mapRect(tester).right, tabs(tester).left);
    },
    variant: onIPhone,
  );

  testWidgets(
    'half open like a book, the list ends where the fold starts',
    (tester) async {
      const book = FoldTestPose.duoHalfOpenedLandscape;
      await pumpMap(tester, book);

      expect(list(tester).right, fold(book).left);
      expect(mapRect(tester).left, fold(book).left);

      maps.tapMarker(map, const MarkerId('near'));
      await settle(tester);
      expect(
        tester.getRect(find.text('Directions')).right,
        lessThan(fold(book).left),
      );
    },
    variant: onIPhone,
  );

  testWidgets(
    'half open like a laptop, the map is above the fold and the list below',
    (tester) async {
      const laptop = FoldTestPose.duoHalfOpenedPortrait;
      await pumpMap(tester, laptop);

      expect(mapRect(tester).bottom, fold(laptop).top);
      expect(list(tester).top, fold(laptop).bottom);
      expect(
        tester.getRect(find.text('Open now')).bottom,
        lessThan(fold(laptop).top),
      );

      // A pin takes the list's place, and back returns to it.
      maps.tapMarker(map, const MarkerId('near'));
      await settle(tester);
      expect(
        tester.getRect(find.text('Directions')).top,
        greaterThan(fold(laptop).bottom),
      );
      await pressBack(tester);
      expect(find.byType(FacilityListPanel), findsOneWidget);
      expect(selectedTab(tester), NavTab.map);

      // A sheet opens in the half that lies flat, a prompt in the half that
      // stands up.
      await tester.tap(find.text('Filters'));
      await settle(tester);
      expect(
        tester.getRect(find.byType(FilterModal)).top,
        greaterThanOrEqualTo(fold(laptop).bottom),
      );
      await pressBack(tester);
      await tester.tap(find.text('Favorites'));
      await settle(tester);
      expect(
        tester.getRect(find.byType(Dialog)).bottom,
        lessThanOrEqualTo(fold(laptop).top),
      );
    },
    variant: onIPhone,
  );

  testWidgets(
    'folding and turning keep the map, the camera, and the open facility',
    (tester) async {
      await pumpMap(tester, FoldTestPose.duoCoverWithOcclusions);
      maps.tapMarker(map, const MarkerId('near'));
      await settle(tester);
      final camera = map.camera;

      for (final next in [
        FoldTestPose.duoHalfOpenedLandscape,
        FoldTestPose.duoInnerLandscape,
        // Not a turn a hand makes, but the tabs change sides in one step.
        FoldTestPose.duoCoverLandscapeLeft,
        FoldTestPose.duoCoverLandscapeRight,
        FoldTestPose.duoInnerPortrait,
        FoldTestPose.duoHalfOpenedPortrait,
        FoldTestPose.duoCoverWithOcclusions,
      ]) {
        await pose(tester, next);
        expect(find.text('Directions'), findsOneWidget, reason: next.name);
        expect(map.disposed, isFalse, reason: next.name);
        expect(map.camera, camera, reason: next.name);
        expect(selectedTab(tester), NavTab.map, reason: next.name);
      }
      expect(maps.maps, hasLength(2), reason: 'Home and Map, neither rebuilt');
    },
    variant: onIPhone,
  );

  testWidgets(
    'on an Android foldable the fold is measured from beside the tabs',
    (tester) async {
      const book = FoldTestPose.duoHalfOpenedLandscape;
      await pumpMap(tester, book);

      // Android has no strip: the tabs go down the left, as in any wide
      // window.
      expect(tabs(tester).left, 0);
      expect(list(tester).left, tabs(tester).right);
      expect(list(tester).right, fold(book).left);
    },
  );

  for (final pose in [
    FoldTestPose.duoCoverWithOcclusions,
    FoldTestPose.duoHalfOpenedLandscape,
    FoldTestPose.duoHalfOpenedPortrait,
  ]) {
    testWidgets(
      'nothing overflows with large text (${pose.name})',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpMap(tester, pose);
        maps.tapMarker(map, const MarkerId('near'));
        await settle(tester);

        expect(find.text('Directions'), findsOneWidget);
      },
      variant: onIPhone,
    );
  }
}

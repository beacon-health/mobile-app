import 'dart:async';

import 'package:beacon_app/core/services/accessibility_settings.dart';
import 'package:beacon_app/core/services/eligibility_preferences_service.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/core/widgets/drag_handle.dart';
import 'package:beacon_app/features/map/constants/map_constants.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/pages/map_page.dart';
import 'package:beacon_app/features/map/presentation/services/marker_management_service.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_card.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_list_panel.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/components/filter_bar.dart';
import 'package:beacon_app/features/map/utils/map_geometry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/app_shell.dart';
import '../../../../helpers/fake_google_maps.dart';
import '../../../../helpers/test_facility.dart';

/// The map page inside the real tab shell, over a fake map and data source.
void main() {
  // The user's saved location. The map opens on it at zoom 15, where the
  // view is about 1.4 km wide and 2.8 km tall.
  const home = LatLng(41.8850, -87.6220);

  LatLng offset(double north, double east) =>
      LatLng(home.latitude + north, home.longitude + east);

  // Distances from `home`: near 110 m, the twins 555 m, mid 710 m, far 3.3 km.
  final near = createTestFacility(
    id: 'near',
    name: 'Near Clinic',
    location: offset(0.0010, 0),
  );
  final mid = createTestFacility(
    id: 'mid',
    name: 'Mid Pantry',
    location: offset(0.0060, 0.0030),
  );
  final far = createTestFacility(
    id: 'far',
    name: 'Far Shelter',
    location: offset(0.0300, 0),
  );
  // Two programs at one street address — about one facility in ten is.
  final twinA = createTestFacility(
    id: 'twin-a',
    name: 'Twin A',
    location: offset(-0.0040, -0.0040),
  );
  final twinB = createTestFacility(
    id: 'twin-b',
    name: 'Twin B',
    location: offset(-0.0040, -0.0040),
  );
  final everything = [near, mid, far, twinA, twinB];

  late FakeFacilityRepository repository;
  late FakeGoogleMaps maps;
  late FakeMap map;

  Future<void> pumpMap(
    WidgetTester tester, {
    List<Facility>? facilities,
    LocationPermission locationPermission = LocationPermission.denied,
  }) async {
    await resetAppState(tester, locationPermission: locationPermission);
    await saveLocation(home);
    repository = FakeFacilityRepository(facilities ?? everything);
    maps = await pumpAppShell(tester, repository: repository);
    map = maps.mapStartingAtZoom(MapConstants.defaultZoom);
    await openTab(tester, 'Map');
  }

  List<String> listed(WidgetTester tester) => [
        for (final f in tester
            .widget<FacilityListPanel>(find.byType(FacilityListPanel))
            .facilities)
          f.id,
      ];

  bool raised(WidgetTester tester) => tester
      .widget<FacilityListPanel>(find.byType(FacilityListPanel))
      .isFullyExpanded;

  Future<void> userMoves(
    WidgetTester tester,
    LatLng target,
    double zoom,
  ) async {
    maps.userMovesCamera(map, CameraPosition(target: target, zoom: zoom));
    await settle(tester);
  }

  Matcher isNear(LatLng point, {double meters = 30}) => predicate<LatLng>(
        (actual) => MapGeometry.distanceMeters(actual, point) <= meters,
        'within $meters m of $point',
      );

  group('the list follows the map', () {
    testWidgets('opens on the saved location, nearest first', (tester) async {
      await pumpMap(tester);

      expect(map.camera.target, isNear(home));
      expect(map.camera.zoom, MapConstants.detailZoom);
      // `far` is loaded and has a marker, but is off screen.
      expect(listed(tester), ['near', 'twin-a', 'twin-b', 'mid']);
      expect(find.text('4 resources in this area'), findsOneWidget);
    });

    testWidgets('sorts from the saved location while it is on screen',
        (tester) async {
      // Rows show the distance from there, so the order has to agree with it.
      await pumpMap(tester);

      await userMoves(tester, mid.location, 15);

      expect(listed(tester).first, 'near');
      expect(listed(tester), contains('mid'));
    });

    testWidgets('sorts from the middle of the map once it is off screen',
        (tester) async {
      final between = createTestFacility(
        id: 'between',
        name: 'Between Clinic',
        location: offset(0.0220, 0),
      );
      await pumpMap(tester, facilities: [...everything, between]);

      await userMoves(tester, far.location, 15);

      // `between` is the closer one to the saved location.
      expect(listed(tester), ['far', 'between']);
    });

    testWidgets('drops what leaves the view and picks up what enters it',
        (tester) async {
      await pumpMap(tester);

      await userMoves(tester, far.location, 16);
      expect(listed(tester), ['far']);
      expect(find.text('1 resource in this area'), findsOneWidget);

      await userMoves(tester, home, 12);
      expect(listed(tester), hasLength(5));
    });

    testWidgets('says to zoom out when matches exist but none are on screen',
        (tester) async {
      await pumpMap(tester);

      // Open water, well away from every facility.
      await userMoves(tester, offset(0, 0.05), 17);

      expect(listed(tester), isEmpty);
      expect(find.text('Nothing in this part of the map'), findsOneWidget);
      // Not the "no facilities / request one" state: there are facilities.
      expect(find.text('No facilities in this area'), findsNothing);
    });

    testWidgets('says there are none when the area has none', (tester) async {
      await pumpMap(tester, facilities: []);

      expect(find.text('No facilities in this area'), findsOneWidget);
      expect(find.text('Nothing in this part of the map'), findsNothing);
    });

    testWidgets('a text search lists matches that are off screen',
        (tester) async {
      await pumpMap(tester);
      expect(listed(tester), isNot(contains('far')));

      await tester.enterText(find.byType(TextField), 'shelter');
      await settle(tester);

      expect(listed(tester), ['far']);
    });

    testWidgets('a search finds places beyond the loaded area', (tester) async {
      // The loaded area is a few miles around the ZIP code; people look up
      // places elsewhere in the state by name and couldn't find them.
      await pumpMap(tester);
      repository.elsewhere = [
        createTestFacility(
          id: 'downstate',
          name: 'Springfield Free Clinic',
          location: const LatLng(39.8000, -89.6500),
        ),
      ];

      // Typed a letter at a time: one search once typing pauses, not one
      // per keystroke.
      for (final words in ['Sp', 'Spring', 'Springfield']) {
        await tester.enterText(find.byType(TextField), words);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await settle(tester);

      expect(repository.searches, ['Springfield']);
      expect(listed(tester), ['downstate']);
      expect(find.text('1 result'), findsOneWidget);

      // Opening it takes the map there.
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      await tester.tap(find.text('Springfield Free Clinic'));
      await settle(tester);
      expect(
        map.camera.target.longitude,
        moreOrLessEquals(-89.6500, epsilon: 0.01),
      );
      await tester.tap(find.text('Springfield Free Clinic'));
      await settle(tester);

      // Cleared, the list is the map's view again, without the far place.
      await tester.enterText(find.byType(TextField), '');
      await settle(tester);
      expect(listed(tester), isNot(contains('downstate')));
      expect(find.text('4 resources in this area'), findsOneWidget);
    });

    testWidgets('"Search this area" queries the map center, not the camera',
        (tester) async {
      await pumpMap(tester);
      final queriesBefore = repository.queries.length;

      // Panning alone never queries.
      await userMoves(tester, offset(0.05, 0), 13);
      expect(repository.queries, hasLength(queriesBefore));
      expect(find.text('Search this area'), findsOneWidget);

      repository.facilities = [
        createTestFacility(
          id: 'north',
          name: 'North Clinic',
          location: offset(0.05, 0),
        ),
      ];
      final animationsBefore = map.animations.length;
      await tester.tap(find.text('Search this area'));
      await settle(tester);

      expect(repository.queries.last, isNear(offset(0.05, 0)));
      expect(listed(tester), ['north']);
      expect(find.text('Search this area'), findsNothing);
      expect(map.animations, hasLength(animationsBefore));
    });
  });

  group('clusters', () {
    testWidgets(
        'facilities at one address stay a bubble until pins can fan out',
        (tester) async {
      await pumpMap(tester);

      // Zoom 15 draws pins individually, but two pins 25 m apart would sit
      // on top of each other there and read as one.
      expect(map.clusterMarkers, hasLength(1));
      expect(
        map.facilityMarkers.map((m) => m.markerId.value),
        unorderedEquals(['near', 'mid', 'far']),
      );
    });

    testWidgets('tapping a same-address bubble zooms to where the pins part',
        (tester) async {
      await pumpMap(tester);

      maps.tapMarker(map, map.clusterMarkers.single.markerId);
      await settle(tester);

      final revealZoom = MarkerManagementService.fanOutRevealZoom(
        twinA.location.latitude,
      );
      expect(map.camera.zoom, closeTo(revealZoom, 0.01));
      expect(map.clusterMarkers, isEmpty);
      final twins = [
        for (final m in map.facilityMarkers)
          if (m.markerId.value.startsWith('twin')) m.position,
      ];
      expect(twins, hasLength(2));
      expect(twins.first, isNot(twins.last));
      // And the list is down to what the bubble held.
      expect(listed(tester), ['twin-a', 'twin-b']);
    });

    testWidgets('tapping a cluster frames its members and lists them',
        (tester) async {
      await pumpMap(tester);
      await userMoves(tester, home, 11);

      // Whatever the grid made of them at this zoom, take the biggest group.
      final groups = MarkerManagementService.groupForZoom(everything, 11)
        ..sort((a, b) => b.length.compareTo(a.length));
      final members = groups.first;
      expect(members.length, greaterThan(1));
      final bubble = map.clusterMarkers.firstWhere(
        (m) => m.markerId.value.endsWith('_${members.length}'),
      );

      maps.tapMarker(map, bubble.markerId);
      await settle(tester);

      expect(map.camera.zoom, greaterThan(12));
      expect(listed(tester), containsAll(members.map((f) => f.id)));
      final visible = await maps.getVisibleRegion(mapId: map.mapId);
      for (final member in members) {
        expect(visible.contains(member.location), isTrue, reason: member.id);
      }
    });

    testWidgets('pins follow a zoom the map never reported moving to',
        (tester) async {
      await pumpMap(tester);
      maps.userMovesCamera(map, const CameraPosition(target: home, zoom: 11));
      await settle(tester);
      expect(map.clusterMarkers, isNotEmpty, reason: 'zoom 11 groups pins');

      // On Android a cold first launch ended like this: the camera at street
      // level, the page still believing zoom 11, and its far-apart count
      // bubbles left on a map that looked empty until the user moved it.
      maps.cameraSettlesUnannounced(
        map,
        CameraPosition(target: twinA.location, zoom: 18),
      );
      await settle(tester);

      expect(map.clusterMarkers, isEmpty, reason: 'zoom 18 draws every pin');
      expect(map.facilityMarkers, hasLength(5));
    });

    testWidgets('a refresh requested mid-refresh is not lost', (tester) async {
      await pumpMap(tester);

      // The first refresh is under way, having read zoom 11, when the camera
      // lands at zoom 18. That second request used to be dropped, leaving
      // zoom 11's clusters on a map that had moved on.
      map.zoomAnswerGate = Completer<void>();
      maps.userMovesCamera(map, const CameraPosition(target: home, zoom: 11));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      maps.userMovesCamera(
        map,
        CameraPosition(target: twinA.location, zoom: 18),
      );
      await tester.pump();
      map.zoomAnswerGate!.complete();
      map.zoomAnswerGate = null;
      await settle(tester);

      expect(map.clusterMarkers, isEmpty, reason: 'zoom 18 draws every pin');
      expect(map.facilityMarkers, hasLength(5));
    });
  });

  group('selecting a facility', () {
    testWidgets('a marker tap opens the card and brings the pin into view',
        (tester) async {
      await pumpMap(tester);

      maps.tapMarker(map, const MarkerId('mid'));
      await settle(tester);

      expect(find.byType(FacilityCard), findsOneWidget);
      expect(find.text('Mid Pantry'), findsOneWidget);
      expect(map.camera.zoom, MapConstants.markerZoom);
      // Centered in the strip above the card, so the camera itself points
      // south of the pin.
      expect(map.camera.target.latitude, lessThan(mid.location.latitude));
      expect(map.camera.target.longitude, mid.location.longitude);
    });

    testWidgets('closing the card returns the map to where it was',
        (tester) async {
      await pumpMap(tester);
      final before = map.camera;

      maps.tapMarker(map, const MarkerId('mid'));
      await settle(tester);
      expect(map.camera, isNot(before));

      await pressBack(tester);

      expect(map.camera, before);
      expect(listed(tester), ['near', 'twin-a', 'twin-b', 'mid']);
    });

    testWidgets('…unless the user moved the map while the card was open',
        (tester) async {
      await pumpMap(tester);

      maps.tapMarker(map, const MarkerId('mid'));
      await settle(tester);
      await userMoves(tester, far.location, 16);
      final animationsBefore = map.animations.length;

      await pressBack(tester);

      expect(map.animations, hasLength(animationsBefore));
      expect(map.camera.target, isNear(far.location));
      expect(listed(tester), ['far']);
    });

    testWidgets('expanding a row centers its pin without reshuffling the list',
        (tester) async {
      await pumpMap(tester);
      final before = map.camera;
      final orderBefore = listed(tester);

      await tester.tap(find.text('Near Clinic'));
      await settle(tester);

      expect(find.text('Directions'), findsOneWidget);
      expect(map.camera.zoom, 15, reason: 'never zooms out of a closer view');
      expect(map.camera.target, isNot(before.target));
      expect(listed(tester), orderBefore);

      await tester.tap(find.text('Near Clinic'));
      await settle(tester);

      expect(find.text('Directions'), findsNothing);
      expect(map.camera, before);
    });

    testWidgets('opening a row raises the list, and closing it lowers it',
        (tester) async {
      await pumpMap(tester);
      expect(raised(tester), isFalse);

      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      expect(raised(tester), isTrue);
      expect(find.text('Before you go').hitTestable(), findsOneWidget);

      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      expect(raised(tester), isFalse);
    });

    testWidgets('closing a row leaves a list the user raised where it was',
        (tester) async {
      await pumpMap(tester);

      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      await tester.fling(
        find.text('4 resources in this area'),
        const Offset(0, -200),
        1500,
      );
      await settle(tester);
      expect(raised(tester), isTrue);

      // Raised by hand, so it isn't the row's to lower.
      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      expect(raised(tester), isTrue);
    });

    testWidgets('going from row to row keeps the list raised', (tester) async {
      await pumpMap(tester);

      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      await tester.dragUntilVisible(
        find.text('Twin A'),
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      await settle(tester);
      await tester.tap(find.text('Twin A'));
      await settle(tester);
      expect(find.text('Directions'), findsOneWidget);
      expect(raised(tester), isTrue);
      // The row above it closed, which used to carry this one off the top.
      expect(find.text('Twin A').hitTestable(), findsOneWidget);

      // By now the raised list is what they are reading.
      await tester.tap(find.text('Twin A'));
      await settle(tester);
      expect(find.text('Directions'), findsNothing);
      expect(raised(tester), isTrue);
    });

    testWidgets('a row opened while typing raises the list too',
        (tester) async {
      await pumpMap(tester);

      await tester.enterText(find.byType(TextField), 'clinic');
      await settle(tester);
      await tester.tap(find.text('Near Clinic'));
      await settle(tester);

      final panel =
          tester.widget<FacilityListPanel>(find.byType(FacilityListPanel));
      expect(panel.isFullyExpanded, isTrue);
      expect(panel.isSearchActive, isFalse);
      expect(find.text('Before you go').hitTestable(), findsOneWidget);
    });

    testWidgets('moving the map yourself closes the expanded row',
        (tester) async {
      await pumpMap(tester);

      await tester.tap(find.text('Near Clinic'));
      await settle(tester);
      await userMoves(tester, mid.location, 16);

      expect(find.text('Directions'), findsNothing);
      expect(raised(tester), isFalse);
      expect(listed(tester), contains('mid'));
    });

    testWidgets('tapping the map closes the card', (tester) async {
      await pumpMap(tester);

      maps.tapMarker(map, const MarkerId('near'));
      await settle(tester);
      maps.tapMap(map, home);
      await settle(tester);

      expect(find.byType(FacilityCard), findsNothing);
      expect(find.byType(FacilityListPanel), findsOneWidget);
    });
  });

  group('location', () {
    testWidgets('a new saved location reloads both maps and moves the camera',
        (tester) async {
      await pumpMap(tester);
      const springfield = LatLng(39.7817, -89.6501);
      repository.queries.clear();

      await saveLocation(springfield, zip: '62701');
      await settle(tester);

      // Home's map cutout and the Map tab each re-query. Home used to keep
      // showing the old area until the app was restarted.
      expect(
        repository.queries.where((q) => q == springfield),
        hasLength(2),
      );
      expect(map.camera.target, springfield);
      expect(maps.mapStartingAtZoom(14).camera.target, springfield);
    });

    testWidgets(
        '"Use my location" lands where pins are apart but still unnamed',
        (tester) async {
      // It framed the whole search radius, where pins cluster.
      await pumpMap(tester, locationPermission: LocationPermission.whileInUse);

      await tester.tap(find.byTooltip('Use my location'));
      await settle(tester);

      final zoom = map.lastAnimation!.zoom;
      expect(zoom, greaterThanOrEqualTo(MapConstants.clusterZoomThreshold));
      expect(zoom, lessThan(MapConstants.detailZoom));
    });

    testWidgets('the blue dot shows only in GPS mode', (tester) async {
      await pumpMap(tester, locationPermission: LocationPermission.whileInUse);
      final homeMap = maps.mapStartingAtZoom(MapConstants.homeCutoutZoom);

      // Permission is granted, but the user chose a ZIP.
      expect(map.configuration.myLocationEnabled, isFalse);
      expect(homeMap.configuration.myLocationEnabled, isFalse);

      await ZipCodeService().setCurrentLocation(
        latitude: 41.9,
        longitude: -87.65,
        syncToCloud: false,
      );
      await settle(tester);
      expect(map.configuration.myLocationEnabled, isTrue);
      expect(homeMap.configuration.myLocationEnabled, isTrue);

      await ZipCodeService().disableLocationSearch(syncToCloud: false);
      await settle(tester);
      expect(map.configuration.myLocationEnabled, isFalse);
      expect(homeMap.configuration.myLocationEnabled, isFalse);
    });

    testWidgets('no dot in GPS mode without permission', (tester) async {
      await pumpMap(tester);

      await ZipCodeService().setCurrentLocation(
        latitude: 41.9,
        longitude: -87.65,
        syncToCloud: false,
      );
      await settle(tester);

      expect(map.configuration.myLocationEnabled, isFalse);
    });
  });

  group('guests', () {
    testWidgets('locked chips prompt for sign-in and change nothing',
        (tester) async {
      await pumpMap(tester);

      for (final chip in ['Favorites', 'Preferences']) {
        // The chip row scrolls sideways; Preferences starts off screen.
        await tester.scrollUntilVisible(
          find.text(chip),
          100,
          scrollable: find.descendant(
            of: find.byType(FilterBar),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(chip));
        await settle(tester);
        expect(find.byType(Dialog), findsOneWidget, reason: chip);
        await pressBack(tester);
      }

      expect(listed(tester), hasLength(4));
    });

    testWidgets('the filter pane cannot empty the list through Favorites',
        (tester) async {
      await pumpMap(tester);

      await tester.tap(find.text('Filters'));
      await settle(tester);
      await tester.tap(find.text('Favorites').last);
      await settle(tester);
      // The prompt, not a toggle.
      expect(find.byType(Dialog), findsOneWidget);
      await pressBack(tester);

      // The button counts everything loaded: all five, one of them off
      // screen.
      await tester.tap(find.text('Show 5 results'));
      await settle(tester);

      expect(listed(tester), hasLength(4));
    });

    testWidgets('a heart offers sign-in and saves nothing', (tester) async {
      // It used to be greyed out, as if broken.
      await pumpMap(tester);

      await tester.tap(find.byTooltip('Save Near Clinic'));
      await settle(tester);

      expect(find.byType(Dialog), findsOneWidget);
      await pressBack(tester);
      expect(find.byIcon(Icons.favorite), findsNothing);
    });
  });

  group('favorites (signed in)', () {
    testWidgets('a heart tapped in the list shows at once and filters',
        (tester) async {
      await resetAppState(tester);
      await saveLocation(home);
      GuestModeService().debugUser = testUser();
      repository = FakeFacilityRepository(everything);
      maps = await pumpAppShell(
        tester,
        repository: repository,
        home: const MapPage(),
      );
      map = maps.mapStartingAtZoom(MapConstants.defaultZoom);

      await tester.tap(find.byTooltip('Save Near Clinic'));
      await settle(tester);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.byTooltip('Remove Near Clinic from favorites'), findsOne);

      await tester.ensureVisible(find.text('Favorites'));
      await tester.tap(find.text('Favorites'));
      await settle(tester);

      expect(listed(tester), ['near']);
    });
  });

  testWidgets('a result says which chosen filters nobody has confirmed',
      (tester) async {
    await resetAppState(tester);
    await saveLocation(home);
    GuestModeService().debugUser = testUser();
    Facility clinic(String name, double north, {bool? telehealth}) =>
        createTestFacility(
          id: name,
          name: name,
          location: offset(north, 0),
          eligibilityRequirements: {
            if (telehealth != null) 'telehealth_available': telehealth,
          },
        );
    repository = FakeFacilityRepository([
      clinic('Offers', 0.0010, telehealth: true),
      clinic('Unknown', 0.0020),
      clinic('Refuses', 0.0030, telehealth: false),
    ]);
    await pumpAppShell(tester, repository: repository, home: const MapPage());
    const note = 'Not confirmed: Telehealth';
    expect(find.text(note), findsNothing);

    await tester.ensureVisible(find.text('Preferences'));
    await tester.tap(find.text('Preferences'));
    await settle(tester);
    // The chip opens the sheet at its section, not at the top.
    expect(
      find.textContaining("Places we're not sure about").hitTestable(),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Offer telehealth'));
    await settle(tester);
    await tester.tap(find.text('Offer telehealth'));
    await settle(tester);
    await tester.tap(find.text('Show 2 results'));
    await settle(tester);

    expect(listed(tester), ['Offers', 'Unknown']);
    // On the one place it is true of.
    expect(
      find.descendant(
        of: find.widgetWithText(FacilityCard, 'Unknown'),
        matching: find.text(note),
      ),
      findsOneWidget,
    );
    expect(find.text(note), findsOneWidget);
  });

  group('eligibility', () {
    final needsReferral = createTestFacility(
      id: 'referral',
      name: 'Referral Clinic',
      location: offset(0.0020, 0),
      eligibilityRequirements: {'referral_required': true},
    );
    final noReferral = createTestFacility(
      id: 'walk-in',
      name: 'Walk-in Clinic',
      location: offset(0.0030, 0),
      eligibilityRequirements: {'referral_required': false},
    );

    Future<void> setEligibility(
      WidgetTester tester,
      EligibilityState state,
    ) async {
      await EligibilityPreferencesService()
          .updateEligibility(state, syncToCloud: false);
      await settle(tester);
    }

    Future<void> pumpSignedIn(WidgetTester tester) async {
      await resetAppState(tester);
      await saveLocation(home);
      GuestModeService().debugUser = testUser();
      repository = FakeFacilityRepository([needsReferral, noReferral]);
      maps = await pumpAppShell(
        tester,
        repository: repository,
        home: const MapPage(),
      );
      map = maps.mapStartingAtZoom(MapConstants.defaultZoom);
    }

    testWidgets('an unchecked box hides what requires it; checked shows it too',
        (tester) async {
      await pumpSignedIn(tester);

      // Answered, with nothing checked: "I don't have a referral".
      await setEligibility(
        tester,
        const EligibilityState(applyToSearch: true),
      );
      expect(listed(tester), ['walk-in']);

      // Checking it adds the facility that asks for a referral and keeps the
      // one that doesn't.
      await setEligibility(
        tester,
        const EligibilityState(referralRequired: true, applyToSearch: true),
      );
      expect(listed(tester), ['referral', 'walk-in']);

      await setEligibility(tester, const EligibilityState());
      expect(listed(tester), ['referral', 'walk-in']);
    });

    testWidgets('nothing is hidden from someone who has not answered',
        (tester) async {
      // Neither a guest nor a new account: unchecked boxes mean "I don't have
      // it" only once the person has been asked.
      await pumpMap(tester, facilities: [needsReferral, noReferral]);
      expect(listed(tester), ['referral', 'walk-in']);

      await pumpSignedIn(tester);
      expect(listed(tester), ['referral', 'walk-in']);
    });

    testWidgets('guests are shown everything, whatever was left behind',
        (tester) async {
      // Answers belong to an account. A guest can't see or change them, so
      // stale ones on the device must not hide anything.
      await pumpMap(tester, facilities: [needsReferral, noReferral]);

      await setEligibility(
        tester,
        const EligibilityState(applyToSearch: true),
      );
      expect(listed(tester), ['referral', 'walk-in']);
    });
  });

  group('the facility sheet', () {
    testWidgets('a swipe on the band around the handle moves the sheet',
        (tester) async {
      // Below the band the sheet scrolls, so the band is the only place a
      // swipe moves it: it was just the handle and a few pixels of padding.
      await pumpMap(tester);
      maps.tapMarker(map, const MarkerId('near'));
      await settle(tester);
      expect(find.byType(FacilityCard), findsOneWidget);

      final handle = tester.getCenter(find.byType(DragHandle));
      // Well clear of the handle itself, still in the band.
      final grip = handle + const Offset(120, 16);
      await tester.flingFrom(grip, const Offset(0, 300), 1500);
      await settle(tester);
      expect(find.byType(FacilityCard), findsNothing);
    });

    testWidgets('a tapped pin opens the same full-width sheet as the list',
        (tester) async {
      // It used to be an inset floating card: a second surface for the same
      // facility.
      await pumpMap(tester);
      final listWidth = tester.getSize(find.byType(FacilityListPanel)).width;

      maps.tapMarker(map, const MarkerId('near'));
      await settle(tester);

      final sheet = tester.getRect(find.byType(FacilityCard));
      expect(sheet.left, 0);
      expect(sheet.width, listWidth);
      // Directions sits under the name, above everything else.
      expect(
        tester.getTopLeft(find.text('Directions')).dy,
        lessThan(tester.getTopLeft(find.text('Before you go')).dy),
      );
    });
  });

  group('accessibility settings', () {
    testWidgets('"Open Map as a list" starts with the list raised',
        (tester) async {
      await resetAppState(tester);
      await saveLocation(home);
      await AccessibilitySettings().setOpenMapAsList(true);
      repository = FakeFacilityRepository(everything);
      maps = await pumpAppShell(tester, repository: repository);
      await openTab(tester, 'Map');

      final panel =
          tester.widget<FacilityListPanel>(find.byType(FacilityListPanel));
      expect(panel.isFullyExpanded, isTrue);
      // Still one back press from the map.
      await pressBack(tester);
      expect(
        tester
            .widget<FacilityListPanel>(find.byType(FacilityListPanel))
            .isFullyExpanded,
        isFalse,
      );
    });

    testWidgets('switching "Open Map as a list" shows at once', (tester) async {
      // The tab is built at launch, so the switch used to do nothing until
      // the app restarted.
      await resetAppState(tester);
      await saveLocation(home);
      repository = FakeFacilityRepository(everything);
      maps = await pumpAppShell(tester, repository: repository);
      await openTab(tester, 'Map');
      bool raised() => tester
          .widget<FacilityListPanel>(find.byType(FacilityListPanel))
          .isFullyExpanded;
      expect(raised(), isFalse);

      await AccessibilitySettings().setOpenMapAsList(true);
      await settle(tester);
      expect(raised(), isTrue);

      await AccessibilitySettings().setOpenMapAsList(false);
      await settle(tester);
      expect(raised(), isFalse);
    });

    testWidgets('with motion reduced the camera cuts instead of flying',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpMap(tester);
      final flights = map.animations.length;
      final before = map.camera;

      maps.tapMarker(map, const MarkerId('near'));
      await settle(tester);

      expect(map.camera, isNot(before));
      expect(map.animations, hasLength(flights));
      expect(find.byType(FacilityCard), findsOneWidget);
    });
  });

  group('mapBackTarget', () {
    test('closes the innermost open layer first', () {
      MapBackTarget target({
        bool card = false,
        bool row = false,
        bool search = false,
        bool panel = false,
      }) =>
          mapBackTarget(
            cardOpen: card,
            rowExpanded: row,
            hasSearchText: search,
            panelFullyExpanded: panel,
          );

      expect(target(), MapBackTarget.nothing);
      expect(target(search: true), MapBackTarget.searchText);
      // A raised list comes down before the search that filled it is cleared.
      expect(target(panel: true, search: true), MapBackTarget.expandedPanel);
      expect(
        target(panel: true, search: true, row: true),
        MapBackTarget.expandedRow,
      );
      expect(
        target(panel: true, search: true, row: true, card: true),
        MapBackTarget.facilityCard,
      );
    });
  });
}

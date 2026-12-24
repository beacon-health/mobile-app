import 'dart:async';

import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/map_launcher_service.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/pages/map_page.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../helpers/app_shell.dart';
import '../../../../helpers/test_facility.dart';

/// What the tabs do when facilities can't be read, or are read out of order.
void main() {
  const peoria = LatLng(40.7, -89.6);
  const springfield = LatLng(39.8, -89.6);
  const failed = 'Failed to load facilities. Please try again.';
  const limited =
      'Too many searches in a short time. Wait a minute, then try again.';

  late FakeFacilityRepository repository;

  setUp(() {
    repository = FakeFacilityRepository([
      createTestFacility(id: 'loop', name: 'Loop Clinic', location: chicago),
    ]);
  });

  List<String> loadedNames(WidgetTester tester) => [
        for (final f in tester
            .element(find.byType(MapPage))
            .read<FacilityProvider>()
            .facilities)
          f.name,
      ];

  testWidgets('offline, the Map says so and Retry brings it back',
      (tester) async {
    await resetAppState(tester);
    repository.offline = true;
    await pumpAppShell(tester, repository: repository, home: const MapPage());

    expect(find.text(failed), findsOneWidget);
    expect(find.text('No facilities in this area'), findsNothing);
    expect(tester.takeException(), isNull);

    repository.offline = false;
    await tester.tap(find.text('Retry'));
    await settle(tester);

    expect(find.text(failed), findsNothing);
    expect(find.byType(GoogleMap), findsOneWidget);
    expect(loadedNames(tester), ['Loop Clinic']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline, search and the filters stay, and search still finds',
      (tester) async {
    await resetAppState(tester);
    repository.offline = true;
    await pumpAppShell(tester, repository: repository, home: const MapPage());

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Filters'), findsOneWidget);
    expect(find.byType(GoogleMap), findsOneWidget);

    // Back online, but nobody has pressed Retry.
    repository
      ..offline = false
      ..elsewhere = [
        createTestFacility(
          id: 'far',
          name: 'Faraway Clinic',
          location: springfield,
        ),
      ];
    await tester.enterText(find.byType(TextField).first, 'Faraway');
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);

    expect(find.text('Faraway Clinic'), findsOneWidget);
    expect(find.text(failed), findsNothing);
  });

  testWidgets('an area that fails to load does not list the last one',
      (tester) async {
    await resetAppState(tester);
    await pumpAppShell(tester, repository: repository, home: const MapPage());
    expect(find.text('Loop Clinic'), findsOneWidget);

    repository.offline = true;
    await saveLocation(peoria, zip: '61602');
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'Loop');
    await settle(tester);

    expect(find.text('Loop Clinic'), findsNothing);
    expect(find.text(failed), findsWidgets);
  });

  testWidgets('over the search limit, the Map says to wait', (tester) async {
    await resetAppState(tester);
    repository.limited = true;
    await pumpAppShell(tester, repository: repository, home: const MapPage());

    expect(find.text(limited), findsOneWidget);
    expect(find.text(failed), findsNothing);

    repository.limited = false;
    await tester.tap(find.text('Retry'));
    await settle(tester);

    expect(find.text(limited), findsNothing);
    expect(loadedNames(tester), ['Loop Clinic']);
  });

  testWidgets('over the search limit, Home says to wait', (tester) async {
    await resetAppState(tester);
    repository.limited = true;
    await pumpAppShell(tester, repository: repository);

    expect(find.widgetWithText(SnackBar, limited), findsOneWidget);
  });

  testWidgets('a search over the limit says to wait and keeps the map',
      (tester) async {
    await resetAppState(tester);
    await pumpAppShell(tester, repository: repository, home: const MapPage());

    repository.limited = true;
    await tester.enterText(find.byType(TextField).first, 'Faraway');
    await tester.pump(const Duration(seconds: 2));

    expect(find.widgetWithText(SnackBar, limited), findsOneWidget);
    expect(find.byType(GoogleMap), findsOneWidget);
    await settle(tester);
  });

  testWidgets('offline, a new ZIP code tries again', (tester) async {
    await resetAppState(tester);
    repository.offline = true;
    await pumpAppShell(tester, repository: repository, home: const MapPage());

    repository.offline = false;
    await saveLocation(peoria, zip: '61602');
    await settle(tester);

    expect(find.text(failed), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline, Home says so and offers Retry', (tester) async {
    await resetAppState(tester);
    repository.offline = true;
    await pumpAppShell(tester, repository: repository);

    final retry = find.widgetWithText(SnackBarAction, 'Retry');
    expect(retry, findsOneWidget);

    repository.offline = false;
    final before = repository.queries.length;
    await tester.tap(retry);
    await settle(tester);
    expect(repository.queries.length, before + 1);
  });

  testWidgets('the message on Home goes away by itself', (tester) async {
    await resetAppState(tester);
    repository.offline = true;
    await pumpAppShell(tester, repository: repository);
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a search that fails says so and keeps the map', (tester) async {
    await resetAppState(tester);
    await pumpAppShell(tester, repository: repository, home: const MapPage());

    repository.offline = true;
    await tester.enterText(find.byType(TextField).first, 'Faraway');
    await tester.pump(const Duration(seconds: 2));

    expect(find.widgetWithText(SnackBar, failed), findsOneWidget);
    expect(find.byType(GoogleMap), findsOneWidget);
    await settle(tester);
  });

  testWidgets('an answer for a ZIP already left is dropped', (tester) async {
    await resetAppState(tester);
    await pumpAppShell(tester, repository: repository, home: const MapPage());

    Facility clinic(String name, LatLng at) =>
        createTestFacility(id: name, name: name, location: at);
    final slow = Completer<void>();
    final fast = Completer<void>();

    repository
      ..gate = slow
      ..facilities = [clinic('Peoria Clinic', peoria)];
    await saveLocation(peoria, zip: '61602');
    await tester.pump();
    repository
      ..gate = fast
      ..facilities = [clinic('Springfield Clinic', springfield)];
    await saveLocation(springfield, zip: '62701');
    await tester.pump();

    fast.complete();
    await tester.pump(const Duration(milliseconds: 100));
    slow.complete();
    await settle(tester);

    expect(loadedNames(tester), ['Springfield Clinic']);
  });

  testWidgets('the heart works on a search result outside the loaded area',
      (tester) async {
    await resetAppState(tester);
    GuestModeService().debugUser = testUser();
    repository.elsewhere = [
      createTestFacility(
        id: 'far',
        name: 'Faraway Clinic',
        location: springfield,
      ),
    ];
    await pumpAppShell(tester, repository: repository, home: const MapPage());
    await tester.enterText(find.byType(TextField).first, 'Faraway');
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);

    await tester.tap(find.byTooltip('Save Faraway Clinic'));
    await settle(tester);

    expect(find.byTooltip('Save Faraway Clinic'), findsNothing);
    expect(
      tester.element(find.byType(MapPage)).read<FacilityProvider>().favoriteIds,
      {'far'},
    );
  });

  testWidgets('Settings follows the directions app once one is remembered',
      (tester) async {
    await resetAppState(
      tester,
      installedUrlSchemes: {'waze', 'google.navigation', 'comgooglemaps'},
    );
    await pumpAppShell(tester, repository: repository);
    await openTab(tester, 'Settings');
    expect(find.text('Ask each time'), findsOneWidget);

    await MapLauncherService.setPreferredApp(MapApp.waze);
    await settle(tester);

    expect(find.text('Waze'), findsOneWidget);
    expect(find.text('Ask each time'), findsNothing);
  });
}

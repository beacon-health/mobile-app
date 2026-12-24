import 'dart:async';

import 'package:beacon_app/features/map/constants/filter_constants.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:beacon_app/features/map/presentation/providers/map_facilities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../helpers/app_shell.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/test_facility.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const peoria = LatLng(40.7, -89.6);

  late FakeFacilityRepository repository;
  late FacilityProvider provider;
  late MapFacilities facilities;

  Facility place(String name, {Map<String, bool> fields = const {}}) =>
      createTestFacility(id: name, name: name, eligibilityRequirements: fields);

  List<String> shown({bool isGuest = false}) {
    facilities.refilter(isGuest: isGuest);
    return [for (final f in facilities.filtered) f.name];
  }

  setUp(() {
    mockPlatformServices();
    repository = FakeFacilityRepository([place('Loop'), place('Pilsen')])
      ..elsewhere = [place('Faraway')];
    provider = FacilityProvider(repository: repository);
    facilities = MapFacilities(repository: repository, provider: provider);
    addTearDown(provider.dispose);
  });

  group('loading', () {
    test('ends with the places, and shares them with the other tabs', () async {
      expect(facilities.isLoading, isTrue);
      expect(await facilities.load(chicago), FacilitiesResult.loaded);

      expect(facilities.isLoading, isFalse);
      expect(shown(), ['Loop', 'Pilsen']);
      expect(provider.facilities, hasLength(2));
      expect(repository.queries, [chicago]);
    });

    test('that fails says so, and can be tried again', () async {
      repository.offline = true;
      expect(await facilities.load(chicago), FacilitiesResult.failed);
      expect(facilities.loadFailed, isTrue);

      repository.offline = false;
      expect(await facilities.load(chicago), FacilitiesResult.loaded);
      expect(facilities.loadFailed, isFalse);
    });

    test('drops an answer, or a failure, that a newer one overtook', () async {
      final slow = repository.gate = Completer<void>();
      final first = facilities.load(chicago);
      repository
        ..gate = null
        ..facilities = [place('Peoria')];
      expect(await facilities.load(peoria), FacilitiesResult.loaded);

      repository.offline = true;
      slow.complete();
      expect(await first, FacilitiesResult.outdated);
      expect(facilities.loadFailed, isFalse);
      expect(shown(), ['Peoria']);
    });

    test('ends quietly once the page is gone', () async {
      final slow = repository.gate = Completer<void>();
      final loading = facilities.load(chicago);
      facilities.dispose();
      slow.complete();
      expect(await loading, FacilitiesResult.outdated);
      expect(provider.facilities, isEmpty);
    });
  });

  group('searching every covered state', () {
    setUp(() => facilities.load(chicago));

    Future<FacilitiesResult> search(String text) {
      facilities.searchText = text;
      return facilities.searchCoveredStates(text, center: chicago);
    }

    test('adds places only while their words are in the bar', () async {
      expect(await search('Faraway'), FacilitiesResult.loaded);
      expect(shown(), ['Faraway']);

      facilities.searchText = '';
      expect(shown(), ['Loop', 'Pilsen']);
    });

    test('lists a place once when it is loaded too', () async {
      await search('Loop');
      expect(shown(), ['Loop']);
    });

    test('ignores an answer, or a failure, for old words', () async {
      final slow = search('Faraway');
      facilities.searchText = 'Loop';
      expect(await slow, FacilitiesResult.outdated);

      repository.offline = true;
      final failing = search('Faraway');
      facilities.searchText = '';
      expect(await failing, FacilitiesResult.outdated);
      expect(await search('Faraway'), FacilitiesResult.failed);
    });
  });

  group('filtering', () {
    test('a guest is never filtered by what an account left behind', () async {
      repository.facilities = [
        place('Offers', fields: {'telehealth_available': true}),
        place('Refuses', fields: {'telehealth_available': false}),
      ];
      await facilities.load(chicago);
      facilities
        ..preferences = {PreferenceRequirement.telehealthAvailable: true}
        ..favoritesOnly = true;

      expect(shown(isGuest: true), ['Offers', 'Refuses']);
      expect(shown(), isEmpty);
      facilities.favoritesOnly = false;
      expect(shown(), ['Offers']);
    });

    test('trying out filters changes nothing', () async {
      await facilities.load(chicago);
      facilities.refilter(isGuest: false);
      final preview = facilities.matching(
        categories: {},
        preferences: {},
        favoritesOnly: true,
        openNowOnly: false,
        isGuest: false,
      );
      expect(preview, isEmpty);
      expect(facilities.filtered, hasLength(2));
    });
  });
}

import 'package:beacon_app/features/map/data/facility_repository.dart';
import 'package:beacon_app/features/map/data/search_limit_exception.dart';
import 'package:beacon_app/features/map/data/supabase_facility_service.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The data layer around the `facilities_near` query: what it asks for, what
/// it caches, and how it copes with bad rows and failures.
void main() {
  Map<String, dynamic> row(String id) => {
        'id': id,
        'facility_name': 'Facility $id',
        'latitude': 41.88,
        'longitude': -87.63,
        'city': 'Chicago',
        'state': 'IL',
      };

  late List<Map<String, dynamic>> calls;
  late List<dynamic> response;

  SupabaseFacilityService service() => SupabaseFacilityService(
        nearbyQuery: (params) async {
          calls.add(params);
          return response;
        },
      );

  setUp(() {
    calls = [];
    response = [row('a'), row('b')];
  });

  group('SupabaseFacilityService.searchFacilities', () {
    test('with a location and no radius, searches every covered state',
        () async {
      final searches = <Map<String, dynamic>>[];
      final service = SupabaseFacilityService(
        searchQuery: (params) async {
          searches.add(params);
          return [row('far')];
        },
      );

      final found = await service.searchFacilities(
        '  Springfield ',
        latitude: 41.88,
        longitude: -87.63,
      );

      expect(found.map((f) => f.id), ['far']);
      expect(searches.single, {
        'q': 'Springfield',
        'lat': 41.88,
        'lng': -87.63,
        'max_results': 50,
      });
    });

    test('finds a name with either kind of apostrophe', () async {
      final searches = <Object?>[];
      final service = SupabaseFacilityService(
        searchQuery: (params) async {
          searches.add(params['q']);
          return [
            row('both'),
            row(params['q'] == "Sarah's" ? 'straight' : 'curly'),
          ];
        },
      );

      for (final typed in ["Sarah's", 'Sarah’s']) {
        searches.clear();
        final found = await service.searchFacilities(
          typed,
          latitude: 41.88,
          longitude: -87.63,
        );
        expect(searches, ["Sarah's", 'Sarah’s']);
        expect(found.map((f) => f.id), ['both', 'straight', 'curly']);
      }
    });

    test('a single letter asks nothing', () async {
      final searches = <Map<String, dynamic>>[];
      final service = SupabaseFacilityService(
        searchQuery: (params) async {
          searches.add(params);
          return [row('x')];
        },
      );

      expect(
        await service.searchFacilities('a', latitude: 41.88, longitude: -87.63),
        isEmpty,
      );
      expect(searches, isEmpty);
    });
  });

  group('SupabaseFacilityService.getFacilitiesNearLocation', () {
    test('asks for a bounded, metric query', () async {
      final facilities = await service().getFacilitiesNearLocation(
        latitude: 41.88,
        longitude: -87.63,
        radiusKm: 8,
      );

      expect(facilities.map((f) => f.id), ['a', 'b']);
      expect(calls.single, {
        'lat': 41.88,
        'lng': -87.63,
        'radius_m': 8000.0,
        'max_results': 250,
      });
    });

    test('answers a repeat of the same search from memory', () async {
      final s = service();
      await s.getFacilitiesNearLocation(
        latitude: 41.88,
        longitude: -87.63,
        radiusKm: 8,
      );
      // A few hundred metres away rounds to the same region.
      await s.getFacilitiesNearLocation(
        latitude: 41.8812,
        longitude: -87.6311,
        radiusKm: 8,
      );

      expect(calls, hasLength(1));
    });

    test('queries again for a different place or radius', () async {
      final s = service();
      await s.getFacilitiesNearLocation(
        latitude: 41.88,
        longitude: -87.63,
        radiusKm: 8,
      );
      await s.getFacilitiesNearLocation(
        latitude: 41.95,
        longitude: -87.63,
        radiusKm: 8,
      );
      await s.getFacilitiesNearLocation(
        latitude: 41.88,
        longitude: -87.63,
        radiusKm: 16,
      );

      expect(calls, hasLength(3));
    });

    test('clearCache forgets everything', () async {
      final s = service();
      await s.getFacilitiesNearLocation(
        latitude: 41.88,
        longitude: -87.63,
        radiusKm: 8,
      );
      s.clearCache();
      await s.getFacilitiesNearLocation(
        latitude: 41.88,
        longitude: -87.63,
        radiusKm: 8,
      );

      expect(calls, hasLength(2));
    });

    test('keeps a bounded number of regions', () async {
      final s = service();
      // More distinct regions than the cache holds, then the first again.
      for (var i = 0; i < 20; i++) {
        await s.getFacilitiesNearLocation(
          latitude: 40 + i * 0.5,
          longitude: -87.63,
          radiusKm: 8,
        );
      }
      await s.getFacilitiesNearLocation(
        latitude: 40,
        longitude: -87.63,
        radiusKm: 8,
      );

      expect(calls, hasLength(21), reason: 'the oldest region was evicted');
    });

    test('skips a row it cannot read and keeps the rest', () async {
      response = [
        row('a'),
        {'id': 12345, 'facility_name': 'Wrong type for id'},
        row('c'),
      ];

      final facilities = await service().getFacilitiesNearLocation(
        latitude: 41.88,
        longitude: -87.63,
        radiusKm: 8,
      );

      expect(facilities.map((f) => f.id), ['a', 'c']);
    });

    test('an empty or missing response is an empty list', () async {
      response = [];
      expect(
        await service().getFacilitiesNearLocation(
          latitude: 1,
          longitude: 1,
          radiusKm: 8,
        ),
        isEmpty,
      );
    });

    test('carries the eligibility columns through', () async {
      response = [
        {
          ...row('a'),
          'operational': 'Y',
          'accepts_medicaid': 'Y',
          'income_limit': 'Below 200% FPL',
          'service_area': 'Cook County',
        },
      ];

      final facility = (await service().getFacilitiesNearLocation(
        latitude: 41.88,
        longitude: -87.63,
        radiusKm: 8,
      ))
          .single;

      expect(facility.eligibilityRequirements['accepts_medicaid'], isTrue);
      expect(facility.eligibility!.incomeLimit, 'Below 200% FPL');
      expect(facility.eligibility!.serviceArea, 'Cook County');
    });
  });

  group('SupabaseFacilityService lookups by id', () {
    late List<List<String>> asked;

    SupabaseFacilityService service() => SupabaseFacilityService(
          idsQuery: (params) async {
            final ids = params['ids'] as List<String>;
            asked.add(ids);
            return [
              for (final id in ids)
                if (id != 'gone') row(id),
            ];
          },
        );

    setUp(() => asked = []);

    test('asks for exactly the ids it was given', () async {
      final found = await service().getFacilitiesByIds(['a', 'gone', 'b']);

      expect(asked, [
        ['a', 'gone', 'b'],
      ]);
      expect(found.map((f) => f.id), ['a', 'b']);
    });

    test('asks nothing when there are none', () async {
      expect(await service().getFacilitiesByIds([]), isEmpty);
      expect(asked, isEmpty);
    });

    test('splits a long list, since one call answers 100', () async {
      final ids = [for (var i = 0; i < 250; i++) 'f$i'];

      final found = await service().getFacilitiesByIds(ids);

      expect(asked.map((a) => a.length), [100, 100, 50]);
      expect(found.map((f) => f.id), ids);
    });

    test('one facility, or null when Beacon has none by that id', () async {
      expect((await service().getFacilityById('a'))!.id, 'a');
      expect(await service().getFacilityById('gone'), isNull);
    });
  });

  group('SupabaseFacilityService over the search limit', () {
    Future<List<Facility>> nearby(PostgrestException answer) =>
        SupabaseFacilityService(nearbyQuery: (_) async => throw answer)
            .getFacilitiesNearLocation(
          latitude: 41.88,
          longitude: -87.63,
          radiusKm: 8,
        );

    test('says so, apart from any other failure', () {
      expect(
        nearby(
          const PostgrestException(message: 'wait', code: 'rate_limited'),
        ),
        throwsA(isA<SearchLimitException>()),
      );
      expect(
        nearby(const PostgrestException(message: 'denied', code: '42501')),
        throwsA(isA<PostgrestException>()),
      );
    });
  });

  group('SupabaseFacilityService when a gateway gets no answer', () {
    const timedOut = PostgrestException(message: '', code: '504');

    /// Loads with [answers] coming back in turn, and says how many were used.
    Future<(List<Facility>?, int)> load(List<Object> answers) async {
      var asked = 0;
      final service = SupabaseFacilityService(
        nearbyQuery: (_) async {
          final answer = answers[asked++];
          return answer is PostgrestException ? throw answer : answer;
        },
      );
      try {
        final found = await service.getFacilitiesNearLocation(
          latitude: 41.88,
          longitude: -87.63,
          radiusKm: 8,
        );
        return (found, asked);
      } on PostgrestException {
        return (null, asked);
      }
    }

    test('asks once more, and carries on if that works', () async {
      final (found, asked) = await load([
        timedOut,
        [row('a')],
      ]);
      expect(found!.single.id, 'a');
      expect(asked, 2);
    });

    test('gives up after the second time', () async {
      expect(await load([timedOut, timedOut]), (null, 2));
    });

    test('does not ask again when the database refused', () async {
      const denied = PostgrestException(message: 'denied', code: '42501');
      expect(await load([denied]), (null, 1));
    });
  });

  group('FacilityRepository', () {
    test('converts miles to kilometres for the query', () async {
      final repository = FacilityRepository(service: service());

      await repository.loadFacilitiesWithDistance(
        latitude: 41.88,
        longitude: -87.63,
        radiusMiles: 5,
      );

      expect(calls.single['radius_m'], closeTo(8046.7, 0.1));
    });

    test('a failed query throws, so it never looks like an empty area', () {
      final repository = FacilityRepository(
        service: SupabaseFacilityService(
          nearbyQuery: (_) async => throw Exception('network down'),
        ),
      );

      expect(
        repository.loadFacilitiesWithDistance(
          latitude: 41.88,
          longitude: -87.63,
          radiusMiles: 5,
        ),
        throwsException,
      );
    });
  });
}

import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/app_shell.dart';
import '../../../../helpers/fake_supabase.dart';
import '../../../../helpers/test_facility.dart';

/// Favorites for a signed-in user, whose hearts live on the server.
void main() {
  late FakeSupabase server;
  late FakeFacilityRepository repository;

  /// A provider that has finished loading [saved] favorites, showing [loaded].
  Future<FacilityProvider> signedInWith({
    List<String> saved = const [],
    List<Facility> loaded = const [],
  }) async {
    server.respond = (_) async => [
          for (final id in saved) {'facility_id': id},
        ];
    final provider = FacilityProvider(repository: repository)
      ..setFacilities(List.of(loaded));
    addTearDown(provider.dispose);
    await provider.loadRemoteFavorites();
    return provider;
  }

  setUp(() async {
    server = await FakeSupabase.signedIn();
    repository = FakeFacilityRepository([
      createTestFacility(id: 'near'),
      createTestFacility(id: 'far'),
    ]);
  });

  test('a place outside the loaded area can be saved', () async {
    final provider =
        await signedInWith(loaded: [createTestFacility(id: 'near')]);

    await provider.toggleFavorite('far');

    expect(provider.favoriteIds, {'far'});
    expect(provider.favoriteFacilities.map((f) => f.id), ['far']);
    expect(server.requests.last.method, 'POST');
  });

  test('and removed again', () async {
    final provider = await signedInWith(saved: ['far']);

    await provider.toggleFavorite('far');

    expect(provider.favoriteIds, isEmpty);
    expect(provider.favoriteFacilities, isEmpty);
    expect(server.requests.last.method, 'DELETE');
  });

  test('a save the server refuses is taken back', () async {
    final provider = await signedInWith(saved: ['far']);
    server.respond = (_) async => throw Exception('offline');

    await provider.toggleFavorite('far');
    expect(provider.favoriteIds, {'far'});
    expect(provider.favoriteFacilities.map((f) => f.id), ['far']);

    await provider.toggleFavorite('near');
    expect(provider.favoriteIds, {'far'});
  });

  test('losing the connection keeps the hearts already shown', () async {
    final provider = await signedInWith(saved: ['near', 'far']);
    server.respond = (_) async => throw Exception('offline');

    await provider.loadRemoteFavorites();

    expect(provider.favoriteIds, {'near', 'far'});
    expect(provider.favoriteFacilities, hasLength(2));
    expect(provider.favoritesFailed, isTrue);

    server.respond = (_) async => [
          {'facility_id': 'near'},
        ];
    await provider.loadRemoteFavorites();
    expect(provider.favoriteIds, {'near'});
    expect(provider.favoritesFailed, isFalse);
  });
}

import 'package:beacon_app/core/services/eligibility_preferences_service.dart';
import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/features/map/constants/filter_constants.dart';
import 'package:beacon_app/features/map/constants/map_constants.dart';
import 'package:beacon_app/features/map/data/facility_repository.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:beacon_app/features/map/presentation/services/facility_filter_service.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// How a request for facilities ended.
enum FacilitiesResult {
  /// The answer is in.
  loaded,

  /// It failed, and has been reported.
  failed,

  /// Something newer was asked for meanwhile; nothing changed.
  outdated,
}

/// The facilities behind the Map: what is loaded, what a search found beyond
/// that, and which of them the filters leave.
///
/// It knows nothing of the camera, the panel, or any widget, so the same data
/// can sit under a different layout. The page calls it and then rebuilds.
class MapFacilities {
  MapFacilities({
    required FacilityRepositoryBase repository,
    required FacilityProvider provider,
  })  : _repository = repository,
        _provider = provider;

  final FacilityRepositoryBase _repository;
  final FacilityProvider _provider;

  List<Facility> _loaded = [];

  /// Matches for [_foundFor] from every covered state, beyond the loaded area,
  /// so a place in another ZIP code can be found by name.
  List<Facility> _found = const [];
  String _foundFor = '';

  /// The facilities around the last place asked about.
  List<Facility> get loaded => _loaded;

  /// What the filters leave, as of the last [refilter].
  List<Facility> get filtered => _filtered;
  List<Facility> _filtered = [];

  bool get isLoading => _isLoading;
  bool _isLoading = true;

  bool get loadFailed => _loadFailed;
  bool _loadFailed = false;

  /// Why the latest load or search failed, for the message about it.
  Object? get lastError => _lastError;
  Object? _lastError;

  /// The text in the search bar.
  String searchText = '';

  // The filters the person has chosen.
  final Set<String> categories = {};
  Map<PreferenceRequirement, bool?> preferences = {};
  bool favoritesOnly = false;
  bool openNowOnly = false;

  /// Counts loads, so an answer for an area already left is dropped rather
  /// than shown over the current one.
  int _request = 0;

  /// Drops whatever is still on its way.
  void dispose() => _request++;

  /// Loads the facilities around [center]. The old ones leave [filtered] at
  /// once.
  ///
  /// Deliberately no provider-cache short-circuit: the provider holds the
  /// current region, not everything, so each location change must re-query.
  Future<FacilitiesResult> load(LatLng center) async {
    final request = ++_request;
    _isLoading = true;
    _loadFailed = false;
    _filtered = [];

    try {
      final facilities = await _repository
          .loadFacilitiesWithDistance(
            latitude: center.latitude,
            longitude: center.longitude,
            radiusMiles: MapConstants.defaultRadiusMiles,
          )
          .timeout(
            MapConstants.facilityQueryTimeout,
            onTimeout: () => throw Exception('Timeout loading facilities'),
          );
      if (request != _request) return FacilitiesResult.outdated;

      _provider.setFacilities(facilities);
      // A copy: the provider edits its list in place when favorites change,
      // and the page needs to see those edits as changes.
      _loaded = List.of(facilities);
      applyFavorites();
      _isLoading = false;
      return FacilitiesResult.loaded;
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'MapFacilities.load',
      );
      if (request != _request) return FacilitiesResult.outdated;
      _loadFailed = true;
      _lastError = e;
      _isLoading = false;
      return FacilitiesResult.failed;
    }
  }

  /// Searches every covered state for [query], nearest [center] first. Its
  /// matches join [pool] while [query] is still what [searchText] says.
  Future<FacilitiesResult> searchCoveredStates(
    String query, {
    required LatLng center,
  }) async {
    // The person may keep typing, or clear it: the answer is for old words.
    bool isOutdated() => searchText.trim() != query;
    try {
      final results = await _repository.searchFacilities(
        query,
        latitude: center.latitude,
        longitude: center.longitude,
      );
      if (isOutdated()) return FacilitiesResult.outdated;
      final favoriteIds = _provider.favoriteIds;
      _foundFor = query.toLowerCase();
      _found = [
        for (final f in results)
          f.copyWith(isFavorite: favoriteIds.contains(f.id)),
      ];
      return FacilitiesResult.loaded;
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'MapFacilities.searchCoveredStates',
      );
      if (isOutdated()) return FacilitiesResult.outdated;
      _lastError = e;
      return FacilitiesResult.failed;
    }
  }

  /// The loaded area, plus, while the search text is the one they were found
  /// for, matches from the rest of the covered states.
  List<Facility> get pool {
    if (_found.isEmpty || searchText.trim().toLowerCase() != _foundFor) {
      return _loaded;
    }
    final loadedIds = {for (final f in _loaded) f.id};
    return [
      ..._loaded,
      for (final f in _found)
        if (!loadedIds.contains(f.id)) f,
    ];
  }

  /// Sets each facility's heart from the provider's favorite ids. Returns
  /// whether any changed.
  bool applyFavorites() {
    final favoriteIds = _provider.favoriteIds;
    var changed = false;
    for (final (i, facility) in _loaded.indexed) {
      final isFavorite = favoriteIds.contains(facility.id);
      if (facility.isFavorite != isFavorite) {
        _loaded[i] = facility.copyWith(isFavorite: isFavorite);
        changed = true;
      }
    }
    if (_found.any((f) => f.isFavorite != favoriteIds.contains(f.id))) {
      _found = [
        for (final f in _found)
          f.copyWith(isFavorite: favoriteIds.contains(f.id)),
      ];
      changed = true;
    }
    return changed;
  }

  /// Works out [filtered] again from the chosen filters.
  void refilter({required bool isGuest, AppLocalizations? l10n}) {
    _filtered = matching(
      categories: categories,
      preferences: preferences,
      favoritesOnly: favoritesOnly,
      openNowOnly: openNowOnly,
      isGuest: isGuest,
      l10n: l10n,
    );
  }

  /// What a set of filters would leave, with the search text and the "what
  /// you can provide" answers applied on top.
  ///
  /// Guests have no favorites, no preference filters and no answers about
  /// what they can provide; ignoring any stale state here means none of them
  /// can hide a facility from someone who can't change it.
  List<Facility> matching({
    required Set<String> categories,
    required Map<PreferenceRequirement, bool?> preferences,
    required bool favoritesOnly,
    required bool openNowOnly,
    required bool isGuest,
    AppLocalizations? l10n,
  }) =>
      FacilityFilterService.filterFacilities(
        pool,
        searchText: searchText,
        selectedCategories: categories,
        selectedEligibilityRequirements: isGuest
            ? const {}
            : FacilityFilterService.eligibilityGates(
                EligibilityPreferencesService().eligibility,
              ),
        selectedPreferenceRequirements: isGuest ? const {} : preferences,
        showFavoritesOnly: favoritesOnly && !isGuest,
        showOpenNowOnly: openNowOnly,
        l10n: l10n,
      );
}

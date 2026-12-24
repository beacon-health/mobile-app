import 'dart:async';

import 'package:beacon_app/core/services/auth_stream_errors.dart';
import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/user_favorites_service.dart';
import 'package:beacon_app/features/map/data/facility_repository.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FacilityProvider extends ChangeNotifier {
  FacilityProvider({FacilityRepositoryBase? repository})
      : _repository = repository ?? FacilityRepository() {
    _subscribeToAuth();
  }

  final FacilityRepositoryBase _repository;

  List<Facility> _facilities = [];

  /// The signed-in user's favorited facilities, fetched by id from
  /// `user_favorites` — independent of the current map region. Stays empty for
  /// guests, who can't favorite (see [favoriteFacilities]).
  List<Facility> _favoriteFacilities = [];

  /// Ids of every favorite known right now, in the current region or not.
  final Set<String> _favoriteIds = {};
  bool _isLoading = false;
  bool _favoritesFailed = false;
  StreamSubscription<AuthState>? _authSubscription;

  List<Facility> get facilities => _facilities;
  bool get isLoading => _isLoading;

  /// Whether the last read of the user's favorites failed, so a screen with
  /// none to show can say why.
  bool get favoritesFailed => _favoritesFailed;

  /// What went wrong when [favoritesFailed], where that is known.
  Object? get favoritesError => _favoritesError;
  Object? _favoritesError;

  /// Ids of the user's favorites. A screen that holds its own facility list
  /// (the map) uses this to keep its hearts in step, since the favorites
  /// arrive after the facilities do.
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);

  /// Signed-in users: favorites resolved by id from the table, region-agnostic.
  /// Guests: in-memory flags on the current region list.
  List<Facility> get favoriteFacilities {
    if (UserFavoritesService.instance.currentUserId != null) {
      return List.unmodifiable(_favoriteFacilities);
    }
    return _facilities.where((f) => f.isFavorite).toList();
  }

  void _subscribeToAuth() {
    try {
      _authSubscription =
          Supabase.instance.client.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.signedIn ||
            state.event == AuthChangeEvent.initialSession) {
          unawaited(loadRemoteFavorites());
        } else if (state.event == AuthChangeEvent.signedOut) {
          clearFavorites();
        }
      }, onError: onAuthStreamError('FacilityProvider.authState'));
    } catch (_) {
      // Supabase not yet initialized — fine for tests/demo paths.
    }
  }

  void setFacilities(List<Facility> facilities) {
    _facilities = facilities;
    _isLoading = false;
    notifyListeners();
    unawaited(loadRemoteFavorites());
  }

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Optimistically flips the favorite, syncing to Supabase for signed-in
  /// users and reverting on failure. Guests stay in-memory only.
  ///
  /// The facility need not be in the loaded area: search and Home both open
  /// places from outside it.
  Future<void> toggleFavorite(String facilityId) async {
    final wasFavorite = _favoriteIds.contains(facilityId);
    final known = _facilities
        .followedBy(_favoriteFacilities)
        .where((f) => f.id == facilityId)
        .firstOrNull;
    _setFavorite(facilityId, isFavorite: !wasFavorite, facility: known);

    if (UserFavoritesService.instance.currentUserId == null) return;

    final ok = wasFavorite
        ? await UserFavoritesService.instance.removeFavorite(facilityId)
        : await UserFavoritesService.instance.addFavorite(facilityId);

    if (!ok) {
      _setFavorite(facilityId, isFavorite: wasFavorite, facility: known);
    } else if (!wasFavorite && known == null) {
      // Home lists the whole record, which nothing here has yet.
      await _loadFavoriteFacilities(Set.of(_favoriteIds));
    }
  }

  /// Marks [id] everywhere it is held: the id set, the loaded area, and —
  /// when its record is known as [facility] — the Home Favorites list, which
  /// then updates without waiting for a refetch.
  void _setFavorite(
    String id, {
    required bool isFavorite,
    Facility? facility,
  }) {
    if (isFavorite) {
      _favoriteIds.add(id);
    } else {
      _favoriteIds.remove(id);
    }
    final index = _facilities.indexWhere((f) => f.id == id);
    if (index != -1) {
      _facilities[index] = _facilities[index].copyWith(isFavorite: isFavorite);
    }
    _favoriteFacilities = [
      for (final f in _favoriteFacilities)
        if (f.id != id) f,
      if (isFavorite && facility != null) facility.copyWith(isFavorite: true),
    ];
    notifyListeners();
  }

  /// Replaces in-memory `isFavorite` flags by intersecting with
  /// [favoriteIds].
  void applyFavoriteIds(Set<String> favoriteIds) {
    var changed = !setEquals(_favoriteIds, favoriteIds);
    _favoriteIds
      ..clear()
      ..addAll(favoriteIds);
    for (var i = 0; i < _facilities.length; i++) {
      final f = _facilities[i];
      final shouldBeFavorite = favoriteIds.contains(f.id);
      if (f.isFavorite != shouldBeFavorite) {
        _facilities[i] = f.copyWith(isFavorite: shouldBeFavorite);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  /// Loads the signed-in user's favorites: flags any in-region facilities and
  /// fetches the full favorited set by id (region-independent). No-op if the
  /// user is not signed in. When the read fails, the favorites already shown
  /// stay and [favoritesFailed] is set.
  Future<void> loadRemoteFavorites() async {
    final userId = UserFavoritesService.instance.currentUserId;
    if (userId == null) return;
    final ids = await UserFavoritesService.instance.loadFavoriteIds();
    // Signed out, or in as someone else, while the answer was on its way.
    if (UserFavoritesService.instance.currentUserId != userId) return;
    if (ids == null) {
      _favoritesError = null;
      _setFavoritesFailed(true);
      return;
    }
    applyFavoriteIds(ids);
    await _loadFavoriteFacilities(ids);
  }

  /// Resolves favorite ids to full facility records via the repository so the
  /// Home Favorites list shows favorites anywhere, not just the current region.
  Future<void> _loadFavoriteFacilities(Set<String> ids) async {
    try {
      final fetched = ids.isEmpty
          ? const <Facility>[]
          : await _repository.getFacilitiesByIds(ids.toList());
      _favoriteFacilities = [
        for (final f in fetched)
          // Anything un-hearted while this was loading stays gone.
          if (_favoriteIds.contains(f.id)) f.copyWith(isFavorite: true),
      ];
      _favoritesFailed = false;
      _favoritesError = null;
      notifyListeners();
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'FacilityProvider._loadFavoriteFacilities',
      );
      _favoritesError = e;
      _setFavoritesFailed(true);
    }
  }

  void _setFavoritesFailed(bool failed) {
    if (_favoritesFailed == failed) return;
    _favoritesFailed = failed;
    notifyListeners();
  }

  /// Clears all favorite state. Called on sign-out.
  void clearFavorites() {
    var changed = _favoritesFailed;
    _favoritesFailed = false;
    if (_favoriteFacilities.isNotEmpty) {
      _favoriteFacilities = [];
      changed = true;
    }
    if (_favoriteIds.isNotEmpty) {
      _favoriteIds.clear();
      changed = true;
    }
    for (var i = 0; i < _facilities.length; i++) {
      if (_facilities[i].isFavorite) {
        _facilities[i] = _facilities[i].copyWith(isFavorite: false);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  Facility? getFacilityById(String id) {
    for (final facility in _facilities) {
      if (facility.id == id) return facility;
    }
    return null;
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}

import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/server_reach.dart';
import 'package:beacon_app/features/map/data/search_limit_exception.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/utils/search_text.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Short TTL for the in-memory region cache. Long enough to make rapid
/// pan/zoom/re-query cheap, short enough that data edits surface quickly.
const Duration _kRegionCacheTtl = Duration(minutes: 5);

/// How long to wait before asking again when a gateway couldn't get through.
const Duration _kRetryDelay = Duration(seconds: 1);

/// Queries facilities via the `facilities_near` PostGIS RPC, which bounds and
/// sorts by true distance server-side — the table is far too large to fetch
/// wholesale and filter in Dart.
class SupabaseFacilityService {
  SupabaseFacilityService({
    SupabaseClient? client,
    @visibleForTesting
    Future<dynamic> Function(Map<String, dynamic> params)? nearbyQuery,
    @visibleForTesting
    Future<dynamic> Function(Map<String, dynamic> params)? searchQuery,
    @visibleForTesting
    Future<dynamic> Function(Map<String, dynamic> params)? idsQuery,
  })  : _injectedClient = client,
        _nearbyQuery = nearbyQuery,
        _searchQuery = searchQuery,
        _idsQuery = idsQuery;

  final SupabaseClient? _injectedClient;

  /// Replaces the `facilities_near` call in tests, so the cache and the row
  /// parsing around it can be exercised without a database.
  final Future<dynamic> Function(Map<String, dynamic> params)? _nearbyQuery;

  /// Replaces the `search_facilities` call in tests.
  final Future<dynamic> Function(Map<String, dynamic> params)? _searchQuery;

  /// Replaces the `facilities_by_ids` call in tests.
  final Future<dynamic> Function(Map<String, dynamic> params)? _idsQuery;

  /// Resolved on use, so building the service never needs a live session.
  SupabaseClient get _client => _injectedClient ?? Supabase.instance.client;

  /// PostGIS proximity RPC: `facilities_near(lat, lng, radius_m, max_results)`.
  static const String _rpcName = 'facilities_near';

  /// Text search across every launched state, nearest first:
  /// `search_facilities(q, lat, lng, max_results)`. Same row shape as
  /// [_rpcName], with the same state gate.
  static const String _searchRpcName = 'search_facilities';

  /// How many matches a covered-states search returns.
  static const int _maxSearchResults = 50;

  /// Full records by id, wherever they are: `facilities_by_ids(ids)`. Same
  /// state gate as [_rpcName].
  static const String _idsRpcName = 'facilities_by_ids';

  /// How many ids one `facilities_by_ids` call answers; it ignores the rest.
  static const int _maxIds = 100;

  /// Server-side result cap. Matches the RPC default; the map/list never needs
  /// more than this for one region.
  static const int _maxResults = 250;

  /// Quantized-region → results cache, so small pans and repeat queries don't
  /// re-hit the network. Bounded + TTL'd.
  final Map<String, _CachedRegion> _regionCache = {};
  static const int _maxCacheEntries = 16;

  /// Returns facilities within [radiusKm] of a point via the server-side
  /// PostGIS RPC, already sorted by distance and capped.
  Future<List<Facility>> getFacilitiesNearLocation({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) async {
    final key = _regionKey(latitude, longitude, radiusKm);
    final cached = _regionCache[key];
    if (cached != null && !cached.isExpired) return cached.facilities;

    final params = <String, dynamic>{
      'lat': latitude,
      'lng': longitude,
      'radius_m': radiusKm * 1000.0,
      'max_results': _maxResults,
    };
    final response = await _call(_rpcName, params, _nearbyQuery);

    final facilities = _parseRows(response);
    _putCache(key, facilities);
    return facilities;
  }

  /// Fetches facilities by id, independent of the current map region — a
  /// favorite 500 mi away is still resolvable.
  Future<List<Facility>> getFacilitiesByIds(List<String> ids) async {
    final responses = await Future.wait([
      for (var i = 0; i < ids.length; i += _maxIds)
        _call(
          _idsRpcName,
          {'ids': ids.skip(i).take(_maxIds).toList()},
          _idsQuery,
        ),
    ]);
    return [for (final response in responses) ..._parseRows(response)];
  }

  /// Fetches a single facility by id (full record, lazily loaded when a card
  /// is opened).
  Future<Facility?> getFacilityById(String id) async =>
      (await getFacilitiesByIds([id])).firstOrNull;

  /// Searches facilities by text:
  /// - with a radius, within that region (by name and description, over the
  ///   cached region pool);
  /// - without one, across every launched state, by name, street, city, ZIP,
  ///   or kind of place, nearest the location first.
  Future<List<Facility>> searchFacilities(
    String query, {
    required double latitude,
    required double longitude,
    double? radiusKm,
  }) async {
    final q = query.trim();

    if (radiusKm != null) {
      final pool = await getFacilitiesNearLocation(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusKm,
      );
      if (q.isEmpty) return pool;
      final key = searchKey(q);
      return pool
          .where(
            (f) =>
                searchKey(f.name).contains(key) ||
                searchKey(f.description).contains(key),
          )
          .toList();
    }

    if (q.length < 2) return const [];
    final responses = await Future.wait([
      for (final spelling in searchSpellings(q))
        _searchCoveredStates(spelling, latitude, longitude),
    ]);
    final seen = <String>{};
    return [
      for (final response in responses)
        for (final facility in _parseRows(response))
          if (seen.add(facility.id)) facility,
    ];
  }

  Future<dynamic> _searchCoveredStates(
    String query,
    double latitude,
    double longitude,
  ) =>
      _call(
        _searchRpcName,
        {
          'q': query,
          'lat': latitude,
          'lng': longitude,
          'max_results': _maxSearchResults,
        },
        _searchQuery,
      );

  /// Calls [function], or [standIn] in tests. Throws a
  /// [SearchLimitException] when the database says to slow down.
  ///
  /// Asks a second time when a gateway couldn't reach the database, which is
  /// usually over in a moment. Supabase's own retries leave these calls out,
  /// because it can't know that they only read.
  Future<dynamic> _call(
    String function,
    Map<String, dynamic> params,
    Future<dynamic> Function(Map<String, dynamic> params)? standIn,
  ) async {
    Future<dynamic> ask() async => await (standIn?.call(params) ??
        _client.rpc<dynamic>(function, params: params));

    try {
      try {
        return await ask();
      } on PostgrestException catch (e) {
        if (!isGatewayFailure(e)) rethrow;
        await Future<void>.delayed(_kRetryDelay);
        return await ask();
      }
    } on PostgrestException catch (e) {
      if (e.code == SearchLimitException.code) {
        throw const SearchLimitException();
      }
      rethrow;
    }
  }

  List<Facility> _parseRows(dynamic response) {
    final rows = (response as List?) ?? const [];
    final facilities = <Facility>[];
    for (final row in rows) {
      try {
        facilities.add(
          Facility.fromSupabase(Map<String, dynamic>.from(row as Map)),
        );
      } catch (e, stackTrace) {
        ErrorReporter.instance.report(
          e,
          stackTrace,
          context: 'SupabaseFacilityService._parseRows',
        );
      }
    }
    return facilities;
  }

  /// Clears the region cache (e.g. after a data refresh).
  void clearCache() => _regionCache.clear();

  /// Quantizes the query to ~0.01° (~1.1 km) so near-identical centers reuse
  /// the same cache entry.
  String _regionKey(double lat, double lng, double radiusKm) {
    String q(double v) => (v / 0.01).round().toString();
    return '${q(lat)}:${q(lng)}:${radiusKm.toStringAsFixed(1)}';
  }

  void _putCache(String key, List<Facility> facilities) {
    if (_regionCache.length >= _maxCacheEntries &&
        !_regionCache.containsKey(key)) {
      // Evict the oldest entry.
      final oldest = _regionCache.entries.reduce(
        (a, b) => a.value.fetchedAt.isBefore(b.value.fetchedAt) ? a : b,
      );
      _regionCache.remove(oldest.key);
    }
    _regionCache[key] = _CachedRegion(facilities, DateTime.now());
  }
}

class _CachedRegion {
  _CachedRegion(this.facilities, this.fetchedAt);

  final List<Facility> facilities;
  final DateTime fetchedAt;

  bool get isExpired => DateTime.now().difference(fetchedAt) > _kRegionCacheTtl;
}

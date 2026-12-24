import 'package:beacon_app/features/map/data/supabase_facility_service.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';

/// Abstract interface for facility data access, kept as a seam so the Supabase
/// implementation can be swapped (e.g. for an offline cache). Every method
/// throws when the data can't be read.
abstract class FacilityRepositoryBase {
  Future<List<Facility>> loadFacilitiesWithDistance({
    required double latitude,
    required double longitude,
    required double radiusMiles,
  });

  Future<List<Facility>> loadFacilitiesNearLocation({
    required double latitude,
    required double longitude,
    double radiusInKm = 50.0,
  });

  Future<List<Facility>> searchFacilities(
    String query, {
    required double latitude,
    required double longitude,
    double? radiusMiles,
  });

  Future<List<Facility>> getFacilitiesByIds(List<String> ids);

  Future<Facility?> getFacilityById(String id);
}

/// Facility data from Supabase. Failures reach the caller, who reports them
/// and says so on screen: an empty list means there is nothing there, never
/// that the question couldn't be asked.
class FacilityRepository implements FacilityRepositoryBase {
  FacilityRepository({SupabaseFacilityService? service})
      : _service = service ?? SupabaseFacilityService();

  final SupabaseFacilityService _service;

  static const double _milesToKm = 1.60934;

  @override
  Future<List<Facility>> loadFacilitiesWithDistance({
    required double latitude,
    required double longitude,
    required double radiusMiles,
  }) =>
      _service.getFacilitiesNearLocation(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusMiles * _milesToKm,
      );

  @override
  Future<List<Facility>> loadFacilitiesNearLocation({
    required double latitude,
    required double longitude,
    double radiusInKm = 50.0,
  }) =>
      _service.getFacilitiesNearLocation(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusInKm,
      );

  /// Searches facilities by text. With a location and no [radiusMiles], it
  /// covers every launched state, nearest the location first — how the Map's
  /// search bar finds places outside the loaded area.
  @override
  Future<List<Facility>> searchFacilities(
    String query, {
    required double latitude,
    required double longitude,
    double? radiusMiles,
  }) =>
      _service.searchFacilities(
        query,
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusMiles == null ? null : radiusMiles * _milesToKm,
      );

  /// Gets multiple facilities by ID (used for region-independent Favorites).
  @override
  Future<List<Facility>> getFacilitiesByIds(List<String> ids) =>
      _service.getFacilitiesByIds(ids);

  @override
  Future<Facility?> getFacilityById(String id) => _service.getFacilityById(id);
}

import 'package:beacon_app/core/services/eligibility_preferences_service.dart';
import 'package:beacon_app/features/map/constants/facility_categories.dart';
import 'package:beacon_app/features/map/constants/filter_constants.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/domain/models/visit_facts.dart';
import 'package:beacon_app/features/map/utils/facility_formatting.dart';
import 'package:beacon_app/features/map/utils/map_geometry.dart';
import 'package:beacon_app/features/map/utils/search_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class FacilityFilterService {
  static final AppLocalizations _english =
      lookupAppLocalizations(const Locale('en'));

  /// A chip's names to search: English, which other fields are in too, and
  /// the reader's language.
  static Iterable<String> _tagNames(String tag, AppLocalizations? l10n) => {
        FacilityCategoryIcons.tagLabel(_english, tag),
        if (l10n != null) FacilityCategoryIcons.tagLabel(l10n, tag),
      };

  /// Orders [facilities] nearest to [center] first and, when [within] is
  /// given, keeps only those inside it — what the list shows, so it matches
  /// what is on the map. With no [center] (the map hasn't reported its view
  /// yet) everything passes in its original order.
  ///
  /// Ties break on name then id: facilities that share an address are the
  /// same distance away, and without a tiebreak they would swap places on
  /// every refresh.
  static List<Facility> nearestFirst(
    List<Facility> facilities, {
    required LatLng? center,
    LatLngBounds? within,
  }) {
    if (center == null) return List.of(facilities);

    final distance = <String, double>{};
    final kept = <Facility>[];
    for (final facility in facilities) {
      if (within != null && !within.contains(facility.location)) continue;
      kept.add(facility);
      distance[facility.id] =
          MapGeometry.distanceMeters(center, facility.location);
    }
    kept.sort((a, b) {
      final byDistance = distance[a.id]!.compareTo(distance[b.id]!);
      if (byDistance != 0) return byDistance;
      final byName = a.name.compareTo(b.name);
      return byName != 0 ? byName : a.id.compareTo(b.id);
    });
    return kept;
  }

  /// What a facility's eligibility fields must be for someone who answered
  /// [state] to be shown it, in the form [filterFacilities] takes: a facility
  /// passes a gate when its value matches or isn't known.
  ///
  /// The four "required" switches say what the person can provide. Left off,
  /// facilities that require it are hidden; switched on, they are shown along
  /// with everything else — a switch never hides a facility that doesn't ask
  /// for it. Medicaid runs the other way: accepting it turns nobody away, so
  /// only switching it on filters, hiding the places known not to take it.
  static Map<EligibilityRequirement, bool?> eligibilityGates(
    EligibilityState state,
  ) {
    if (!state.applyToSearch) return const {};
    return {
      if (!state.proofOfIncome) EligibilityRequirement.proofOfIncome: false,
      if (!state.proofOfResidency)
        EligibilityRequirement.proofOfResidency: false,
      if (!state.insuranceRequired)
        EligibilityRequirement.insuranceRequired: false,
      if (!state.referralRequired)
        EligibilityRequirement.referralRequired: false,
      if (state.acceptsMedicaid) EligibilityRequirement.acceptsMedicaid: true,
    };
  }

  /// The preferences switched on that [facility]'s listing doesn't bear out.
  /// It passed the filter because an unknown always does, so the result says
  /// which ones to ask about.
  static List<PreferenceRequirement> unconfirmed(
    Facility facility,
    Map<PreferenceRequirement, bool?> preferences,
  ) =>
      [
        for (final preference in FilterConstants.preferenceRequirements)
          if ((preferences[preference] ?? false) &&
              !_confirms(facility, preference))
            preference,
      ];

  static bool _confirms(Facility facility, PreferenceRequirement preference) =>
      switch (preference) {
        // A listing can claim walk-ins and appointments only; the card then
        // says to book, so walking in isn't confirmed.
        PreferenceRequirement.acceptsWalkins =>
          VisitFacts.of(facility).canWalkIn,
        _ => facility.eligibilityRequirements[preference.fieldKey] ?? false,
      };

  /// Filters by search text, categories, and preferences.
  /// [selectedCategories] holds `service_tags` chip keys; Home quick-actions
  /// expand a group into all of its chips first. Search matches a chip's
  /// name in English and, given [l10n], in the reader's language.
  static List<Facility> filterFacilities(
    List<Facility> allFacilities, {
    required String searchText,
    required Set<String> selectedCategories,
    Map<EligibilityRequirement, bool?>? selectedEligibilityRequirements,
    Map<PreferenceRequirement, bool?>? selectedPreferenceRequirements,
    required bool showFavoritesOnly,
    required bool showOpenNowOnly,
    AppLocalizations? l10n,
  }) {
    return allFacilities.where((facility) {
      // Client-side over the loaded region pool (≤250 rows), so matching
      // across every field costs nothing server-side.
      final q = searchKey(searchText);
      final matchesSearch = q.isEmpty ||
          searchKey(facility.name).contains(q) ||
          searchKey(facility.description).contains(q) ||
          facility.services.any(
            (s) => searchKey(s).contains(q),
          ) ||
          searchKey(facility.servicesSummary ?? '').contains(q) ||
          facility.serviceTags.any(
            (t) => _tagNames(t, l10n).any((n) => searchKey(n).contains(q)),
          ) ||
          searchKey(facility.categoryBroad ?? '').contains(q) ||
          searchKey(facility.categoryDetail ?? '').contains(q) ||
          searchKey(facility.city).contains(q) ||
          searchKey(facility.address).contains(q) ||
          (facility.postalCode?.startsWith(q) ?? false);

      // Favorites filter
      final matchesFavorites = !showFavoritesOnly || facility.isFavorite;

      // Open Now filter
      final matchesOpenNow = !showOpenNowOnly || facility.isOpenNow;

      // Category filter — the chips; an untagged facility still matches a
      // whole group through its category_broad.
      final matchesCategory = FacilityCategories.matchesSelection(
        facility.serviceTags,
        facility.categoryBroad,
        selectedCategories,
      );

      // Eligibility requirements filter
      // null values are unset and always pass through.
      bool matchesRequirements = true;
      if (selectedEligibilityRequirements != null) {
        for (final entry in selectedEligibilityRequirements.entries) {
          if (entry.value == null) continue;
          final facilityValue =
              facility.eligibilityRequirements[entry.key.fieldKey];
          if (facilityValue == null) continue;
          if (facilityValue != entry.value) {
            matchesRequirements = false;
            break;
          }
        }
      }

      // Preference requirements filter — same logic as eligibility.
      bool matchesPreferences = true;
      if (selectedPreferenceRequirements != null) {
        for (final entry in selectedPreferenceRequirements.entries) {
          if (entry.value == null) continue;
          final facilityValue =
              facility.eligibilityRequirements[entry.key.fieldKey];
          if (facilityValue == null) continue;
          if (facilityValue != entry.value) {
            matchesPreferences = false;
            break;
          }
        }
      }

      return matchesSearch &&
          matchesFavorites &&
          matchesOpenNow &&
          matchesCategory &&
          matchesRequirements &&
          matchesPreferences;
    }).toList();
  }
}

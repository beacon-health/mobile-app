/// Represents a tri-state eligibility value from the database.
///
/// Most eligibility fields use Y (yes), N (no), or U (unknown).
enum EligibilityValue {
  yes,
  no,
  unknown;

  /// Parses a Y/N/U string into an [EligibilityValue].
  static EligibilityValue fromString(String? value) {
    if (value == null) return EligibilityValue.unknown;
    switch (value.toUpperCase()) {
      case 'Y':
        return EligibilityValue.yes;
      case 'N':
        return EligibilityValue.no;
      default:
        return EligibilityValue.unknown;
    }
  }

  /// Converts to a nullable bool for filtering.
  ///
  /// Y → true, N → false, U → null (passes through all filters).
  bool? toBool() {
    switch (this) {
      case EligibilityValue.yes:
        return true;
      case EligibilityValue.no:
        return false;
      case EligibilityValue.unknown:
        return null;
    }
  }
}

/// Structured eligibility data, joined into the `fct_supabase_full` view.
class FacilityEligibility {
  final EligibilityValue operational;
  final EligibilityValue proofOfIncome;
  final EligibilityValue proofOfResidency;
  final EligibilityValue insuranceRequired;
  final EligibilityValue referralRequired;
  final EligibilityValue acceptsWalkins;
  final EligibilityValue appointmentOnly;
  final EligibilityValue openToImmigrants;
  final EligibilityValue freeServicesAvailable;
  final EligibilityValue slidingScaleAvailable;
  final EligibilityValue otherLanguages;
  final EligibilityValue telehealthAvailable;
  final EligibilityValue wheelchairAccessible;
  final EligibilityValue servesOutsideArea;
  final EligibilityValue directServices;
  final EligibilityValue hoursListed;

  /// Whether the facility takes Medicaid. Known for a minority of facilities;
  /// unknown passes every filter, like the other gates.
  final EligibilityValue acceptsMedicaid;

  /// Free text: who qualifies by income ("At or below 200% of the Federal
  /// Poverty Level").
  final String? incomeLimit;

  /// Free text: who the facility serves by geography ("DeKalb County
  /// residents only").
  final String? serviceArea;

  /// Free text: the ages the facility serves ("60+", "Children only").
  final String? ageRestriction;

  /// Free text: whom the facility is for ("Veterans only").
  final String? restrictedGroups;
  final String? operatingHours;
  final String? otherEligibilitySummary;
  final String? servicesSummary;
  final String? facilityCategory;
  final String? extractionDate;

  const FacilityEligibility({
    this.operational = EligibilityValue.unknown,
    this.proofOfIncome = EligibilityValue.unknown,
    this.proofOfResidency = EligibilityValue.unknown,
    this.insuranceRequired = EligibilityValue.unknown,
    this.referralRequired = EligibilityValue.unknown,
    this.acceptsWalkins = EligibilityValue.unknown,
    this.appointmentOnly = EligibilityValue.unknown,
    this.openToImmigrants = EligibilityValue.unknown,
    this.freeServicesAvailable = EligibilityValue.unknown,
    this.slidingScaleAvailable = EligibilityValue.unknown,
    this.otherLanguages = EligibilityValue.unknown,
    this.telehealthAvailable = EligibilityValue.unknown,
    this.wheelchairAccessible = EligibilityValue.unknown,
    this.servesOutsideArea = EligibilityValue.unknown,
    this.directServices = EligibilityValue.unknown,
    this.hoursListed = EligibilityValue.unknown,
    this.acceptsMedicaid = EligibilityValue.unknown,
    this.incomeLimit,
    this.serviceArea,
    this.ageRestriction,
    this.restrictedGroups,
    this.operatingHours,
    this.otherEligibilitySummary,
    this.servicesSummary,
    this.facilityCategory,
    this.extractionDate,
  });

  /// Creates a [FacilityEligibility] from a flat `fct_supabase_full` row.
  factory FacilityEligibility.fromSupabase(Map<String, dynamic> data) {
    return FacilityEligibility(
      operational: EligibilityValue.fromString(
        data['operational'] as String?,
      ),
      proofOfIncome: EligibilityValue.fromString(
        data['proof_of_income'] as String?,
      ),
      proofOfResidency: EligibilityValue.fromString(
        data['proof_of_residency'] as String?,
      ),
      insuranceRequired: EligibilityValue.fromString(
        data['insurance_required'] as String?,
      ),
      referralRequired: EligibilityValue.fromString(
        data['referral_required'] as String?,
      ),
      acceptsWalkins: EligibilityValue.fromString(
        data['accepts_walkins'] as String?,
      ),
      appointmentOnly: EligibilityValue.fromString(
        data['appointment_only'] as String?,
      ),
      openToImmigrants: EligibilityValue.fromString(
        data['open_to_immigrants'] as String?,
      ),
      freeServicesAvailable: EligibilityValue.fromString(
        data['free_services_available'] as String?,
      ),
      slidingScaleAvailable: EligibilityValue.fromString(
        data['sliding_scale_available'] as String?,
      ),
      otherLanguages: EligibilityValue.fromString(
        data['other_languages'] as String?,
      ),
      telehealthAvailable: EligibilityValue.fromString(
        data['telehealth_available'] as String?,
      ),
      wheelchairAccessible: EligibilityValue.fromString(
        data['wheelchair_accessible'] as String?,
      ),
      servesOutsideArea: EligibilityValue.fromString(
        data['serves_outside_area'] as String?,
      ),
      directServices: EligibilityValue.fromString(
        data['direct_services'] as String?,
      ),
      hoursListed: EligibilityValue.fromString(
        data['hours_listed'] as String?,
      ),
      acceptsMedicaid: EligibilityValue.fromString(
        data['accepts_medicaid'] as String?,
      ),
      incomeLimit: _cleanSummary(data['income_limit'] as String?),
      serviceArea: _cleanSummary(data['service_area'] as String?),
      ageRestriction: _cleanSummary(data['age_restriction'] as String?),
      restrictedGroups: _cleanSummary(data['restricted_groups'] as String?),
      operatingHours: _nullIfN(data['operating_hours'] as String?),
      otherEligibilitySummary: _cleanSummary(
        data['other_eligibility_summary'] as String?,
      ),
      servicesSummary: _cleanSummary(data['services_summary'] as String?),
      facilityCategory: data['facility_category'] as String?,
      extractionDate: data['extraction_date'] as String?,
    );
  }

  /// Eligibility field keys (snake_case, matching DB columns) to nullable
  /// bools. Unknown values are omitted, so null passes every filter.
  Map<String, bool> toFilterMap() {
    final map = <String, bool>{};
    _addIfKnown(map, 'proof_of_income', proofOfIncome);
    _addIfKnown(map, 'proof_of_residency', proofOfResidency);
    _addIfKnown(map, 'insurance_required', insuranceRequired);
    _addIfKnown(map, 'referral_required', referralRequired);
    _addIfKnown(map, 'accepts_medicaid', acceptsMedicaid);
    _addIfKnown(map, 'accepts_walkins', acceptsWalkins);
    _addIfKnown(map, 'appointment_only', appointmentOnly);
    _addIfKnown(map, 'open_to_immigrants', openToImmigrants);
    _addIfKnown(map, 'free_services_available', freeServicesAvailable);
    _addIfKnown(map, 'sliding_scale_available', slidingScaleAvailable);
    _addIfKnown(map, 'other_languages', otherLanguages);
    _addIfKnown(map, 'telehealth_available', telehealthAvailable);
    _addIfKnown(map, 'wheelchair_accessible', wheelchairAccessible);
    _addIfKnown(map, 'serves_outside_area', servesOutsideArea);
    return map;
  }

  static void _addIfKnown(
    Map<String, bool> map,
    String key,
    EligibilityValue value,
  ) {
    final b = value.toBool();
    if (b != null) map[key] = b;
  }

  static String? _nullIfN(String? value) {
    if (value == null || value.toUpperCase() == 'N') return null;
    return value;
  }

  /// Cleans a free-text summary field: trims, and treats single-letter
  /// sentinels (Y/N/U) and "none"-like placeholders as absent so they aren't
  /// rendered as if they were a real summary (e.g. the stray italic "N").
  static String? _cleanSummary(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    const sentinels = {'N', 'U', 'Y', 'NONE', 'N/A', 'NA'};
    if (sentinels.contains(trimmed.toUpperCase())) return null;
    return trimmed;
  }
}

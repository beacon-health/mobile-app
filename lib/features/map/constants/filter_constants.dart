/// What someone can ask of a place in the Map's Filters: that it doesn't ask
/// for something they may not have, or that it offers something they want.
enum PreferenceRequirement {
  noProofOfIncome,
  noProofOfResidency,
  noInsurance,
  noReferral,
  acceptsMedicaid,
  acceptsWalkins,
  appointmentOnly,
  openToImmigrants,
  freeServicesAvailable,
  slidingScaleAvailable,
  otherLanguages,
  telehealthAvailable,
  wheelchairAccessible,
  servesOutsideArea,
}

extension PreferenceRequirementExtension on PreferenceRequirement {
  /// Maps to the snake_case keys used in [FacilityEligibility.toFilterMap]
  /// and the Supabase column names.
  String get fieldKey {
    switch (this) {
      case PreferenceRequirement.noProofOfIncome:
        return 'proof_of_income';
      case PreferenceRequirement.noProofOfResidency:
        return 'proof_of_residency';
      case PreferenceRequirement.noInsurance:
        return 'insurance_required';
      case PreferenceRequirement.noReferral:
        return 'referral_required';
      case PreferenceRequirement.acceptsMedicaid:
        return 'accepts_medicaid';
      case PreferenceRequirement.acceptsWalkins:
        return 'accepts_walkins';
      case PreferenceRequirement.appointmentOnly:
        return 'appointment_only';
      case PreferenceRequirement.openToImmigrants:
        return 'open_to_immigrants';
      case PreferenceRequirement.freeServicesAvailable:
        return 'free_services_available';
      case PreferenceRequirement.slidingScaleAvailable:
        return 'sliding_scale_available';
      case PreferenceRequirement.otherLanguages:
        return 'other_languages';
      case PreferenceRequirement.telehealthAvailable:
        return 'telehealth_available';
      case PreferenceRequirement.wheelchairAccessible:
        return 'wheelchair_accessible';
      case PreferenceRequirement.servesOutsideArea:
        return 'serves_outside_area';
    }
  }

  /// What [fieldKey] must say for a place to fit. Four of the fields say what
  /// a place requires, so there the fit is a "no".
  bool get wanted => switch (this) {
        PreferenceRequirement.noProofOfIncome ||
        PreferenceRequirement.noProofOfResidency ||
        PreferenceRequirement.noInsurance ||
        PreferenceRequirement.noReferral =>
          false,
        _ => true,
      };
}

class FilterConstants {
  /// Most of the screen the filter sheet may take; it scrolls past that.
  static const double modalHeightRatio = 0.8;

  static const List<PreferenceRequirement> preferenceRequirements = [
    PreferenceRequirement.noProofOfIncome,
    PreferenceRequirement.noProofOfResidency,
    PreferenceRequirement.noInsurance,
    PreferenceRequirement.noReferral,
    PreferenceRequirement.acceptsMedicaid,
    PreferenceRequirement.acceptsWalkins,
    PreferenceRequirement.appointmentOnly,
    PreferenceRequirement.openToImmigrants,
    PreferenceRequirement.freeServicesAvailable,
    PreferenceRequirement.slidingScaleAvailable,
    PreferenceRequirement.otherLanguages,
    PreferenceRequirement.telehealthAvailable,
    PreferenceRequirement.wheelchairAccessible,
    PreferenceRequirement.servesOutsideArea,
  ];
}

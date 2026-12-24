import 'package:beacon_app/features/map/constants/filter_constants.dart';
import 'package:beacon_app/l10n/app_localizations.dart';

/// Localized display names for the filter enums. Kept out of
/// `filter_constants.dart` so that file stays free of l10n imports for tests.
extension PreferenceRequirementL10n on PreferenceRequirement {
  String localizedName(AppLocalizations l10n) {
    switch (this) {
      case PreferenceRequirement.noProofOfIncome:
        return l10n.prefNoProofOfIncome;
      case PreferenceRequirement.noProofOfResidency:
        return l10n.prefNoProofOfAddress;
      case PreferenceRequirement.noInsurance:
        return l10n.prefNoInsurance;
      case PreferenceRequirement.noReferral:
        return l10n.prefNoReferral;
      case PreferenceRequirement.acceptsMedicaid:
        return l10n.prefAcceptsMedicaid;
      case PreferenceRequirement.acceptsWalkins:
        return l10n.prefAcceptsWalkIns;
      case PreferenceRequirement.appointmentOnly:
        return l10n.prefAppointmentOnly;
      case PreferenceRequirement.openToImmigrants:
        return l10n.prefOpenToImmigrants;
      case PreferenceRequirement.freeServicesAvailable:
        return l10n.prefFreeServices;
      case PreferenceRequirement.slidingScaleAvailable:
        return l10n.prefSlidingScale;
      case PreferenceRequirement.otherLanguages:
        return l10n.prefOtherLanguages;
      case PreferenceRequirement.telehealthAvailable:
        return l10n.prefTelehealth;
      case PreferenceRequirement.wheelchairAccessible:
        return l10n.prefWheelchairAccessible;
      case PreferenceRequirement.servesOutsideArea:
        return l10n.prefServesOutsideArea;
    }
  }

  /// What the filter is about, for "Not confirmed: …": "Telehealth", "Proof of
  /// address". Not "No proof of address", which would read as a double no.
  String localizedFact(AppLocalizations l10n) => switch (this) {
        PreferenceRequirement.noProofOfIncome => l10n.eligProofOfIncome,
        PreferenceRequirement.noProofOfResidency => l10n.eligProofOfResidency,
        PreferenceRequirement.noInsurance => l10n.eligInsuranceRequired,
        PreferenceRequirement.noReferral => l10n.eligReferralRequired,
        PreferenceRequirement.acceptsMedicaid => l10n.chipMedicaid,
        PreferenceRequirement.acceptsWalkins => l10n.chipWalkIns,
        PreferenceRequirement.appointmentOnly => l10n.factByAppointment,
        PreferenceRequirement.openToImmigrants => l10n.factServesImmigrants,
        PreferenceRequirement.freeServicesAvailable => l10n.factFreeServices,
        PreferenceRequirement.slidingScaleAvailable => l10n.chipSlidingScale,
        PreferenceRequirement.otherLanguages => l10n.chipOtherLanguages,
        PreferenceRequirement.telehealthAvailable => l10n.chipTelehealth,
        PreferenceRequirement.wheelchairAccessible => l10n.chipAccessible,
        PreferenceRequirement.servesOutsideArea => l10n.factServesOutsideArea,
      };
}

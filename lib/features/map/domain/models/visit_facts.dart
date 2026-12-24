import 'package:beacon_app/features/map/domain/models/eligibility_model.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';

/// Something a facility may ask a visitor to have.
enum VisitItem {
  appointment,
  referral,
  proofOfAddress,
  proofOfIncome,
  insurance;

  /// A paper to carry, rather than something to arrange beforehand.
  bool get isPaper => this != appointment;
}

/// What a visit may cost.
enum VisitCost { freeServices, slidingScale, medicaid }

/// "Before you go", worked out from a facility's eligibility fields: what a
/// visitor doesn't need, what they do, what it costs, and anything else the
/// listing says.
///
/// Only facts on file. A field with no answer appears nowhere: "unknown" must
/// never read as "you don't need it".
class VisitFacts {
  const VisitFacts({
    this.notNeeded = const [],
    this.needed = const [],
    this.costs = const [],
    this.whoFor,
    this.incomeLimit,
    this.serviceArea,
    this.note,
  });

  factory VisitFacts.of(Facility facility) {
    final elig = facility.eligibility ?? const FacilityEligibility();
    final asked = {
      VisitItem.appointment: _appointment(elig),
      VisitItem.referral: elig.referralRequired,
      VisitItem.proofOfAddress: elig.proofOfResidency,
      VisitItem.proofOfIncome: elig.proofOfIncome,
      VisitItem.insurance: elig.insuranceRequired,
    };
    List<VisitItem> where(EligibilityValue value) => [
          for (final item in VisitItem.values)
            if (asked[item] == value) item,
        ];
    final note = facility.otherEligibilitySummary?.trim() ?? '';
    return VisitFacts(
      notNeeded: where(EligibilityValue.no),
      needed: where(EligibilityValue.yes),
      costs: [
        if (elig.freeServicesAvailable == EligibilityValue.yes)
          VisitCost.freeServices,
        if (elig.slidingScaleAvailable == EligibilityValue.yes)
          VisitCost.slidingScale,
        if (elig.acceptsMedicaid == EligibilityValue.yes) VisitCost.medicaid,
      ],
      whoFor: _whoFor(elig),
      incomeLimit: elig.incomeLimit,
      serviceArea: elig.serviceArea,
      note: note.isEmpty ? null : note,
    );
  }

  /// Whether a visit needs an appointment. Only "accepts walk-ins" says it
  /// doesn't: "not appointment-only" leaves open what a walk-in would get. A
  /// listing that claims both is read as needing one, the answer that doesn't
  /// send anybody there for nothing.
  static EligibilityValue _appointment(FacilityEligibility elig) {
    if (elig.appointmentOnly == EligibilityValue.yes) {
      return EligibilityValue.yes;
    }
    return elig.acceptsWalkins == EligibilityValue.yes
        ? EligibilityValue.no
        : EligibilityValue.unknown;
  }

  /// The age limit and the groups a place is for, as one line. The source
  /// files either under either ("women only" as an age), so telling them apart
  /// here would only mislabel them.
  static String? _whoFor(FacilityEligibility elig) {
    final limits = <String, String>{
      for (final limit in [elig.ageRestriction, elig.restrictedGroups])
        if (limit != null)
          limit.toLowerCase(): limit[0].toUpperCase() + limit.substring(1),
    };
    return limits.isEmpty ? null : limits.values.join(' • ');
  }

  final List<VisitItem> notNeeded;
  final List<VisitItem> needed;
  final List<VisitCost> costs;

  /// The listing's own words, shown as they are.
  final String? whoFor;
  final String? incomeLimit;
  final String? serviceArea;
  final String? note;

  bool get hasGoodToKnow =>
      whoFor != null ||
      incomeLimit != null ||
      serviceArea != null ||
      note != null;

  /// The listing says walk-ins are seen, and nothing in it says otherwise.
  bool get canWalkIn => notNeeded.contains(VisitItem.appointment);

  /// Nothing on file at all.
  bool get isEmpty =>
      notNeeded.isEmpty && needed.isEmpty && costs.isEmpty && !hasGoodToKnow;

  /// How many papers to carry.
  int get paperCount => needed.where((item) => item.isPaper).length;
}

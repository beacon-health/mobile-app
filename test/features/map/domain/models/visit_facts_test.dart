import 'package:beacon_app/features/map/domain/models/eligibility_model.dart';
import 'package:beacon_app/features/map/domain/models/visit_facts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/test_facility.dart';

void main() {
  const yes = EligibilityValue.yes;
  const no = EligibilityValue.no;

  VisitFacts of(FacilityEligibility? eligibility, {String? note}) =>
      VisitFacts.of(
        createTestFacility(
          eligibility: eligibility,
          otherEligibilitySummary: note,
        ),
      );

  test('a "no" is not needed, a "yes" is needed', () {
    final facts = of(
      const FacilityEligibility(
        insuranceRequired: no,
        referralRequired: no,
        proofOfResidency: yes,
        proofOfIncome: yes,
      ),
    );
    expect(facts.notNeeded, [VisitItem.referral, VisitItem.insurance]);
    expect(facts.needed, [VisitItem.proofOfAddress, VisitItem.proofOfIncome]);
    expect(facts.paperCount, 2);
  });

  test('unknown is said nowhere, least of all as "not needed"', () {
    for (final facts in [of(const FacilityEligibility()), of(null)]) {
      expect(facts.notNeeded, isEmpty);
      expect(facts.needed, isEmpty);
      expect(facts.costs, isEmpty);
      expect(facts.isEmpty, isTrue);
    }
  });

  group('an appointment', () {
    test('is needed where it is the only way in', () {
      final facts = of(const FacilityEligibility(appointmentOnly: yes));
      expect(facts.needed, [VisitItem.appointment]);
      // Something to arrange, not a paper to carry.
      expect(facts.paperCount, 0);
    });

    test('is not needed only where walk-ins are accepted', () {
      expect(
        of(const FacilityEligibility(acceptsWalkins: yes)).notNeeded,
        [VisitItem.appointment],
      );
      // "Not appointment-only" doesn't promise that walk-ins are seen.
      expect(
          of(const FacilityEligibility(appointmentOnly: no)).isEmpty, isTrue);
      expect(of(const FacilityEligibility(acceptsWalkins: no)).isEmpty, isTrue);
    });

    test('is needed when the listing claims both', () {
      final facts = of(
        const FacilityEligibility(acceptsWalkins: yes, appointmentOnly: yes),
      );
      expect(facts.needed, [VisitItem.appointment]);
      expect(facts.notNeeded, isEmpty);
    });
  });

  test('costs list free services first', () {
    expect(
      of(
        const FacilityEligibility(
          acceptsMedicaid: yes,
          slidingScaleAvailable: yes,
          freeServicesAvailable: yes,
        ),
      ).costs,
      [VisitCost.freeServices, VisitCost.slidingScale, VisitCost.medicaid],
    );
  });

  test("a note alone is something, and a blank one isn't", () {
    final facts = of(null, note: 'Photo ID required.');
    expect(facts.isEmpty, isFalse);
    expect(facts.note, 'Photo ID required.');
    expect(of(null, note: '  ').isEmpty, isTrue);
  });

  group('who a place is for', () {
    String? whoFor(String? age, String? groups) => of(
          FacilityEligibility.fromSupabase({
            'age_restriction': age,
            'restricted_groups': groups,
          }),
        ).whoFor;

    test('is its age limit and its groups, in its own words', () {
      expect(whoFor('60+', 'veterans only'), '60+ • Veterans only');
      expect(whoFor('children only', 'N'), 'Children only');
      expect(whoFor('N', 'Men only'), 'Men only');
    });

    test('is said once when both fields say it', () {
      expect(whoFor('Seniors only', 'seniors only'), 'Seniors only');
    });

    test('is nothing for a placeholder, or a row without the fields', () {
      expect(whoFor('N', 'U'), isNull);
      expect(whoFor(null, ' '), isNull);
      expect(of(FacilityEligibility.fromSupabase(const {})).isEmpty, isTrue);
    });
  });
}

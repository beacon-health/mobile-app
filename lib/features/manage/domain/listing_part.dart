import 'package:beacon_app/features/manage/domain/listing.dart';

/// A listing's parts in the order the edit page shows them. Each opens as one
/// form, so its fields are saved together.
enum ListingPart {
  status([ListingField.closure]),
  name([ListingField.name]),
  address([ListingField.address]),
  contact([ListingField.phone, ListingField.website]),
  hours([ListingField.hours]),
  visit([
    ListingField.walkIns,
    ListingField.appointmentOnly,
    ListingField.referral,
    ListingField.proofOfAddress,
    ListingField.proofOfIncome,
    ListingField.insurance,
  ]),
  cost([
    ListingField.freeServices,
    ListingField.slidingScale,
    ListingField.medicaid,
  ]),
  audience([
    ListingField.ages,
    ListingField.incomeLimit,
    ListingField.serviceArea,
    ListingField.goodToKnow,
  ]),
  services([ListingField.services]),
  access([
    ListingField.otherLanguages,
    ListingField.telehealth,
    ListingField.wheelchair,
  ]);

  const ListingPart(this.fields);

  final List<ListingField> fields;

  static ListingPart of(ListingField field) =>
      values.firstWhere((part) => part.fields.contains(field));
}

/// "Can visitors walk in?" asks for two of the database's fields at once.
/// Answered apart, they could contradict each other.
enum WalkInAnswer {
  yes('Y', 'N'),
  byAppointment('N', 'Y'),
  unanswered('U', 'U');

  const WalkInAnswer(this.walkIns, this.appointmentOnly);

  /// Reads a listing the way visitors do: one that claims both needs an
  /// appointment.
  factory WalkInAnswer.of(Object? walkIns, Object? appointmentOnly) {
    if (appointmentOnly == 'Y' || walkIns == 'N') return byAppointment;
    return walkIns == 'Y' ? yes : unanswered;
  }

  final String walkIns;
  final String appointmentOnly;
}

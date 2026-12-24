import 'package:flutter/foundation.dart';

/// The parts of a listing a manager can change. [key] is what the database
/// calls it; it refuses any other.
enum ListingField {
  name('name'),
  address('address'),
  phone('phone'),
  website('website'),
  closure('closure'),
  hours('hours'),
  walkIns('accepts_walkins', isAnswer: true),
  appointmentOnly('appointment_only', isAnswer: true),
  referral('referral_required', isAnswer: true),
  proofOfAddress('proof_of_residency', isAnswer: true),
  proofOfIncome('proof_of_income', isAnswer: true),
  insurance('insurance_required', isAnswer: true),
  freeServices('free_services_available', isAnswer: true),
  slidingScale('sliding_scale_available', isAnswer: true),
  medicaid('accepts_medicaid', isAnswer: true),
  ages('age_restriction', maxLength: 200),
  incomeLimit('income_limit', maxLength: 200),
  serviceArea('service_area', maxLength: 200),
  goodToKnow('other_eligibility_summary', maxLength: 600),
  services('services_summary', maxLength: 600),
  otherLanguages('other_languages', isAnswer: true),
  telehealth('telehealth_available', isAnswer: true),
  wheelchair('wheelchair_accessible', isAnswer: true);

  const ListingField(this.key, {this.isAnswer = false, this.maxLength});

  final String key;

  /// Answered "Y", "N" or "U" (not known).
  final bool isAnswer;

  /// For free text, the most the database takes.
  final int? maxLength;

  static ListingField? parse(Object? key) =>
      values.where((field) => field.key == key).firstOrNull;
}

/// What someone may do beyond using the app: the facilities they manage, and
/// whether they are on the Beacon team.
@immutable
class ListingAccess {
  const ListingAccess({
    this.isBeaconAdmin = false,
    this.waitingForReview = 0,
    this.waitingForAccess = 0,
    this.facilities = const [],
    this.requests = const [],
  });

  factory ListingAccess.fromJson(Map<String, dynamic> json) => ListingAccess(
        isBeaconAdmin: json['beacon_admin'] == true,
        waitingForReview: json['waiting_for_review'] as int? ?? 0,
        waitingForAccess: json['access_requests'] as int? ?? 0,
        requests: [
          for (final row in json['requests'] as List? ?? const [])
            AccessRequest.fromJson(Map<String, dynamic>.from(row as Map)),
        ],
        facilities: [
          for (final row in json['facilities'] as List? ?? const [])
            ManagedFacility.fromJson(Map<String, dynamic>.from(row as Map)),
        ],
      );

  static const none = ListingAccess();

  final bool isBeaconAdmin;

  /// Edits waiting for a Beacon Admin, all facilities together.
  final int waitingForReview;

  /// People waiting to hear whether they may manage a facility.
  final int waitingForAccess;
  final List<ManagedFacility> facilities;

  /// What this person has asked for and doesn't have yet.
  final List<AccessRequest> requests;

  bool manages(String facilityId) =>
      facilities.any((facility) => facility.id == facilityId);

  AccessRequest? waitingFor(String facilityId) => requests
      .where((request) => request.isPending && request.facilityId == facilityId)
      .firstOrNull;
}

/// The signed-in person's own request to manage a facility: still waiting, or
/// lately declined.
@immutable
class AccessRequest {
  const AccessRequest({
    required this.id,
    required this.facilityId,
    required this.facilityName,
    this.isPending = true,
    this.number,
    this.note,
  });

  factory AccessRequest.fromJson(Map<String, dynamic> json) => AccessRequest(
        id: json['id'] as String,
        facilityId: json['facility_id'] as String,
        facilityName: json['name'] as String? ?? '',
        isPending: json['status'] == 'pending',
        number: json['number'] as String?,
        note: json['review_note'] as String?,
      );

  final String id;
  final String facilityId;
  final String facilityName;

  /// Still waiting, rather than declined.
  final bool isPending;

  /// What the person reads out when Beacon calls the facility. Only there
  /// during the call.
  final String? number;

  /// What Beacon said when declining it.
  final String? note;

  /// "482 913", easier to read out.
  String get spokenNumber => switch (number) {
        final String n when n.length == 6 =>
          '${n.substring(0, 3)} ${n.substring(3)}',
        final n => n ?? '',
      };
}

/// Someone asking to manage a facility, as the Beacon team sees it.
@immutable
class AccessRequestItem {
  const AccessRequestItem({
    required this.id,
    required this.facilityId,
    required this.facilityName,
    required this.name,
    required this.role,
    required this.createdAt,
    this.contact,
    this.note,
    this.listingPhone,
    this.phoneEditedAt,
    this.phoneSharedBy = 0,
    this.managers = 0,
    this.accountEmail,
    this.accountCreatedAt,
    this.declinedBefore = 0,
    this.isOwn = false,
  });

  factory AccessRequestItem.fromJson(Map<String, dynamic> json) =>
      AccessRequestItem(
        id: json['id'] as String,
        facilityId: json['facility_id'] as String,
        facilityName: json['facility_name'] as String? ?? '',
        name: json['name'] as String? ?? '',
        role: json['role'] as String? ?? '',
        createdAt: DateTime.parse(json['created_at'] as String),
        contact: json['contact'] as String?,
        note: json['note'] as String?,
        listingPhone: json['listing_phone'] as String?,
        phoneEditedAt:
            DateTime.tryParse(json['phone_edited_at'] as String? ?? ''),
        phoneSharedBy: json['phone_shared_by'] as int? ?? 0,
        managers: json['managers'] as int? ?? 0,
        declinedBefore: json['declined_before'] as int? ?? 0,
        accountEmail: json['account_email'] as String?,
        accountCreatedAt:
            DateTime.tryParse(json['account_created_at'] as String? ?? ''),
        isOwn: json['own'] == true,
      );

  final String id;
  final String facilityId;
  final String facilityName;

  /// As the person wrote them, so not proof of anything.
  final String name;
  final String role;
  final String? contact;
  final String? note;
  final DateTime createdAt;

  /// The number to call: the listing's own.
  final String? listingPhone;

  /// When a manager's edit last changed [listingPhone].
  final DateTime? phoneEditedAt;

  /// How many other listings give the same number.
  final int phoneSharedBy;

  /// How many people manage the facility already.
  final int managers;
  final String? accountEmail;
  final DateTime? accountCreatedAt;

  /// This person's requests that were declined lately.
  final int declinedBefore;

  /// Sent by the signed-in Beacon Admin.
  final bool isOwn;
}

/// One person's access to one facility.
@immutable
class FacilityManager {
  const FacilityManager({
    required this.userId,
    required this.facilityId,
    required this.facilityName,
    required this.addedAt,
    this.name,
    this.email,
  });

  factory FacilityManager.fromJson(Map<String, dynamic> json) =>
      FacilityManager(
        userId: json['user_id'] as String,
        facilityId: json['facility_id'] as String,
        facilityName: json['facility_name'] as String? ?? '',
        addedAt: DateTime.parse(json['added_at'] as String),
        name: json['name'] as String?,
        email: json['email'] as String?,
      );

  final String userId;
  final String facilityId;
  final String facilityName;
  final DateTime addedAt;
  final String? name;
  final String? email;

  /// Whichever of the two is known.
  String get label => name ?? email ?? '';
}

/// One facility the signed-in person manages.
@immutable
class ManagedFacility {
  const ManagedFacility({
    required this.id,
    required this.name,
    this.pending = 0,
  });

  factory ManagedFacility.fromJson(Map<String, dynamic> json) =>
      ManagedFacility(
        id: json['facility_id'] as String,
        name: json['name'] as String? ?? '',
        pending: json['pending'] as int? ?? 0,
      );

  final String id;
  final String name;

  /// Edits still waiting for review.
  final int pending;
}

enum EditStatus {
  pending,
  approved,
  declined;

  static EditStatus? parse(Object? value) =>
      values.where((status) => status.name == value).firstOrNull;
}

/// One change to one field. Values are as the database sends them: text, null
/// for "nothing listed", or a map for an address or a closure.
@immutable
class ListingEdit {
  const ListingEdit({
    required this.id,
    required this.field,
    required this.newValue,
    required this.status,
    required this.createdAt,
    this.oldValue,
    this.note,
    this.isMine = false,
  });

  /// Null for a field or a status this version doesn't know, which it can
  /// neither name nor show.
  static ListingEdit? fromJson(Map<String, dynamic> json) {
    final field = ListingField.parse(json['field']);
    final status = EditStatus.parse(json['status']);
    if (field == null || status == null) return null;
    return ListingEdit(
      id: json['id'] as String,
      field: field,
      oldValue: json['old_value'],
      newValue: json['new_value'],
      status: status,
      createdAt: DateTime.parse(json['created_at'] as String),
      note: json['review_note'] as String?,
      isMine: json['mine'] == true,
    );
  }

  final String id;
  final ListingField field;
  final Object? oldValue;
  final Object? newValue;
  final EditStatus status;
  final DateTime createdAt;

  /// What the reviewer said about it.
  final String? note;

  /// Sent by the signed-in person rather than another manager.
  final bool isMine;
}

/// A facility as its managers see it: what is live, and what is waiting.
@immutable
class ManagedListing {
  const ManagedListing({
    required this.id,
    required this.name,
    required this.values,
    this.edits = const [],
    this.unsent = const {},
    this.managers = 1,
    this.confirmedAt,
  });

  factory ManagedListing.fromJson(Map<String, dynamic> json) => ManagedListing(
        id: json['facility_id'] as String,
        name: json['name'] as String? ?? '',
        managers: json['managers'] as int? ?? 1,
        confirmedAt: DateTime.tryParse(json['confirmed_at'] as String? ?? ''),
        values: {
          for (final MapEntry(:key, :value)
              in (json['values'] as Map? ?? const {}).entries)
            if (ListingField.parse(key) case final ListingField field)
              field: value,
        },
        edits: [
          for (final row in json['edits'] as List? ?? const [])
            if (ListingEdit.fromJson(Map<String, dynamic>.from(row as Map))
                case final ListingEdit edit)
              edit,
        ],
      );

  final String id;
  final String name;
  final int managers;

  /// When a manager last said everything here is right.
  final DateTime? confirmedAt;

  /// What visitors see now.
  final Map<ListingField, Object?> values;

  /// Newest first.
  final List<ListingEdit> edits;

  /// Changes saved on this device and not submitted yet.
  final Map<ListingField, Object?> unsent;

  ManagedListing withUnsent(Map<ListingField, Object?> unsent) =>
      ManagedListing(
        id: id,
        name: name,
        values: values,
        edits: edits,
        unsent: unsent,
        managers: managers,
        confirmedAt: confirmedAt,
      );

  Iterable<ListingEdit> get pending =>
      edits.where((edit) => edit.status == EditStatus.pending);

  ListingEdit? pendingFor(ListingField field) =>
      pending.where((edit) => edit.field == field).firstOrNull;

  /// What an editor starts from: the change saved but not submitted, or else
  /// what Beacon has.
  Object? draft(ListingField field) =>
      unsent.containsKey(field) ? unsent[field] : submitted(field);

  /// What Beacon has: the change already waiting, or else what is live.
  /// Submitting another replaces the one waiting.
  Object? submitted(ListingField field) {
    final waiting = pendingFor(field);
    return waiting == null ? values[field] : waiting.newValue;
  }

  /// What visitors ask about most and this listing doesn't say, nor has a
  /// change saved or waiting that would.
  List<ListingField> get unanswered => [
        for (final field in const [
          ListingField.phone,
          ListingField.website,
          ListingField.hours,
          ListingField.services,
          ListingField.proofOfIncome,
          ListingField.proofOfAddress,
          ListingField.insurance,
          ListingField.freeServices,
        ])
          if (isBlank(draft(field))) field,
        if (isBlank(draft(ListingField.walkIns)) &&
            isBlank(draft(ListingField.appointmentOnly)))
          ListingField.walkIns,
      ];

  /// Whether a value says nothing: "U" is how the database puts it.
  static bool isBlank(Object? value) =>
      value == null || value == 'U' || value == '';
}

/// An edit in the Beacon Admins' list, with who sent it and what is live now.
@immutable
class ReviewItem {
  const ReviewItem({
    required this.edit,
    required this.facilityId,
    required this.facilityName,
    this.liveValue,
    this.senderName,
    this.senderEmail,
    this.isOwn = false,
    this.hasUnusualCharacters = false,
    this.hasContactInText = false,
    this.latitude,
    this.longitude,
    this.reviewerEmail,
    this.reviewedAt,
  });

  static ReviewItem? fromJson(Map<String, dynamic> json) {
    final edit = ListingEdit.fromJson(json);
    if (edit == null) return null;
    return ReviewItem(
      edit: edit,
      facilityId: json['facility_id'] as String,
      facilityName: json['facility_name'] as String? ?? '',
      liveValue: json['live_value'],
      senderName: json['sender_name'] as String?,
      senderEmail: json['sender_email'] as String?,
      isOwn: json['own'] == true,
      hasUnusualCharacters: json['unusual_characters'] == true,
      hasContactInText: json['contact_in_text'] == true,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      reviewerEmail: json['reviewer_email'] as String?,
      reviewedAt: DateTime.tryParse(json['reviewed_at'] as String? ?? ''),
    );
  }

  final ListingEdit edit;
  final String facilityId;
  final String facilityName;

  /// What visitors see now. Sent back with an approval, so that one made on
  /// old information is refused.
  final Object? liveValue;
  final String? senderName;
  final String? senderEmail;

  /// Sent by the signed-in Beacon Admin, who can't review it themselves.
  final bool isOwn;

  /// The new value holds characters beyond plain English ones: usually an
  /// accent, sometimes a letter made to look like another.
  final bool hasUnusualCharacters;

  /// A phone number or a link sits in a field meant for something else.
  final bool hasContactInText;

  /// Where the facility's pin is now.
  final double? latitude;
  final double? longitude;
  final String? reviewerEmail;
  final DateTime? reviewedAt;
}

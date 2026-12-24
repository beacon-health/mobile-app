import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';

/// A listing with every kind of value, some of it missing.
ManagedListing testListing({
  String id = 'clinic',
  String name = 'Near North Health Service',
  Map<ListingField, Object?> values = const {},
  List<ListingEdit> edits = const [],
  DateTime? confirmedAt,
}) =>
    ManagedListing(
      id: id,
      name: name,
      managers: 2,
      confirmedAt: confirmedAt,
      edits: edits,
      values: {
        ListingField.name: name,
        ListingField.address: const {
          'street': '1 Main St',
          'city': 'Chicago',
          'state': 'IL',
          'postal_code': '60601',
        },
        ListingField.phone: '312-555-0100',
        ListingField.website: 'https://example.org',
        ListingField.closure: const {'kind': 'open'},
        ListingField.hours: 'M: 9:00AM-5:00PM, T: 9:00AM-5:00PM, '
            'W: 9:00AM-5:00PM, Th: 9:00AM-5:00PM, F: 8:00AM-3:00PM, '
            'Sa: Closed, Su: Closed',
        ListingField.services: 'Checkups, shots and dental care.',
        for (final field in ListingField.values)
          if (field.isAnswer) field: 'Y',
        ListingField.appointmentOnly: 'N',
        ListingField.proofOfIncome: 'U',
        ...values,
      },
    );

ListingEdit testEdit(
  ListingField field,
  Object? to, {
  Object? from,
  String? id,
  EditStatus status = EditStatus.pending,
  bool isMine = true,
  String? note,
}) =>
    ListingEdit(
      id: id ?? 'edit-${field.name}',
      field: field,
      oldValue: from,
      newValue: to,
      status: status,
      createdAt: DateTime(2026, 12, 24),
      isMine: isMine,
      note: note,
    );

ReviewItem testReview(
  ListingField field,
  Object? to, {
  Object? live,
  String facilityId = 'clinic',
  String facilityName = 'Near North Health Service',
  EditStatus status = EditStatus.pending,
  bool isOwn = false,
  bool isOdd = false,
}) =>
    ReviewItem(
      edit: testEdit(field, to, from: live, status: status),
      facilityId: facilityId,
      facilityName: facilityName,
      liveValue: live,
      senderName: 'Maria Lopez',
      senderEmail: 'maria@example.org',
      isOwn: isOwn,
      hasUnusualCharacters: isOdd,
      hasContactInText: isOdd,
      latitude: 41.88,
      longitude: -87.63,
      reviewerEmail: 'sam@example.org',
      reviewedAt: status == EditStatus.pending ? null : DateTime(2026, 12, 24),
    );

AccessRequestItem testAccessRequest({
  String? listingPhone = '312-555-0100',
  bool isOwn = false,
}) =>
    AccessRequestItem(
      id: 'request-1',
      facilityId: 'clinic',
      facilityName: 'Near North Health Service',
      name: 'Ana Diaz',
      role: 'Office manager',
      contact: 'ana@example.org',
      note: 'Mornings are best.',
      createdAt: DateTime(2026, 12, 24),
      listingPhone: listingPhone,
      phoneEditedAt: DateTime(2026, 12, 20),
      phoneSharedBy: 2,
      managers: 1,
      declinedBefore: 1,
      accountEmail: 'ana.diaz@example.com',
      accountCreatedAt: DateTime(2026, 12, 23),
      isOwn: isOwn,
    );

/// The database side of managing listings, for tests. Records what the app
/// asked of it in [calls].
class FakeListings implements ListingRepository {
  ListingAccess accessNow = ListingAccess.none;
  Map<String, ManagedListing> listings = {};
  List<ReviewItem> waiting = [];
  List<ReviewItem> reviewed = [];
  List<AccessRequestItem> requests = [];
  List<FacilityManager> managerList = [];

  /// While true, everything throws, as it does offline.
  bool offline = false;

  /// What the next decisions come to; "approved" and "declined" otherwise.
  ReviewResult? nextResult;
  AccessResult nextAccess = AccessResult.sent;

  final List<String> calls = [];
  Map<ListingField, Object?>? submitted;

  void _call(String what) {
    if (offline) throw Exception('offline');
    calls.add(what);
  }

  @override
  bool get isAvailable => true;

  @override
  Future<ListingAccess> access() async {
    if (offline) throw Exception('offline');
    return accessNow;
  }

  @override
  Future<ManagedListing?> listing(String facilityId) async {
    if (offline) throw Exception('offline');
    return listings[facilityId];
  }

  @override
  Future<SubmitResult> submit(
    String facilityId,
    Map<ListingField, Object?> changes,
  ) async {
    _call('submit $facilityId');
    submitted = changes;
    return SubmitResult.sent;
  }

  @override
  Future<void> confirm(String facilityId) async => _call('confirm $facilityId');

  @override
  Future<bool> withdraw(String editId) async {
    _call('withdraw $editId');
    return true;
  }

  @override
  Future<List<ReviewItem>> reviewItems({bool reviewed = false}) async {
    if (offline) throw Exception('offline');
    return reviewed ? this.reviewed : waiting;
  }

  @override
  Future<ReviewResult> approve(
    ReviewItem item, {
    double? latitude,
    double? longitude,
  }) async {
    _call('approve ${item.edit.id}'
        '${latitude == null ? '' : ' at $latitude, $longitude'}');
    return nextResult ?? ReviewResult.approved;
  }

  @override
  Future<ReviewResult> decline(ReviewItem item, {String? note}) async {
    _call('decline ${item.edit.id}: $note');
    return nextResult ?? ReviewResult.declined;
  }

  @override
  Future<AccessResult> requestAccess(
    String facilityId, {
    required String name,
    required String role,
    required String contact,
    String? note,
  }) async {
    _call('request $facilityId: $name, $role, $contact, $note');
    return nextAccess;
  }

  @override
  Future<bool> withdrawRequest(String requestId) async {
    _call('withdraw request $requestId');
    return true;
  }

  @override
  Future<List<AccessRequestItem>> accessRequests() async {
    if (offline) throw Exception('offline');
    return requests;
  }

  @override
  Future<ReviewResult?> startAccessCall(String requestId) async {
    _call('start call $requestId');
    return null;
  }

  @override
  Future<ReviewResult> giveAccess(
    String requestId, {
    required String number,
  }) async {
    _call('give access $requestId: $number');
    return nextResult ?? ReviewResult.approved;
  }

  @override
  Future<ReviewResult> declineAccess(String requestId, {String? note}) async {
    _call('decline access $requestId: $note');
    return nextResult ?? ReviewResult.declined;
  }

  @override
  Future<List<FacilityManager>> managers() async {
    if (offline) throw Exception('offline');
    return managerList;
  }

  @override
  Future<void> removeManager(FacilityManager manager) async =>
      _call('remove ${manager.userId} from ${manager.facilityId}');
}

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A user-submitted request in the `facility_requests` staging table — either
/// a **new** facility to add, or a **correction** to an existing one
/// (`requestType`). A correction can also report the facility as permanently
/// closed.
class FacilityRequestEntry {
  const FacilityRequestEntry({
    required this.id,
    required this.facilityName,
    required this.status,
    required this.requestType,
    this.reportedClosed = false,
    this.facilityId,
    this.website,
    this.phone,
    this.hours,
    this.streetAddress,
    this.createdAt,
  });

  factory FacilityRequestEntry.fromRow(Map<String, dynamic> row) {
    final created = row['created_at'] as String?;
    return FacilityRequestEntry(
      id: row['id'] as String,
      facilityName: row['facility_name'] as String? ?? '',
      status: row['status'] as String? ?? 'pending',
      requestType: row['request_type'] as String? ?? 'new',
      reportedClosed: row['reported_closed'] as bool? ?? false,
      facilityId: row['facility_id'] as String?,
      website: row['website'] as String?,
      phone: row['phone'] as String?,
      hours: row['hours'] as String?,
      streetAddress: row['street_address'] as String?,
      createdAt: created == null ? null : DateTime.tryParse(created),
    );
  }

  final String id;
  final String facilityName;

  /// Review status: `pending` | `approved` | `rejected` (set internally), or
  /// `withdrawn` (by the person who sent it).
  final String status;

  /// `new` (add a facility) or `correction` (fix an existing one).
  final String requestType;

  /// The user said this facility has permanently closed.
  final bool reportedClosed;

  /// Set for corrections — the id of the facility being corrected.
  final String? facilityId;
  final String? website;
  final String? phone;
  final String? hours;
  final String? streetAddress;
  final DateTime? createdAt;

  bool get isCorrection => requestType == 'correction';

  /// Still open to [FacilityRequestService.edit] and
  /// [FacilityRequestService.withdraw]. The database has the last word: a
  /// review may have landed since this was loaded.
  bool get isPending => status == 'pending';
}

/// What came of changing a request after sending it.
enum RequestChange {
  /// The edit was saved, or the request withdrawn.
  done,

  /// An automatic check is running on the request's details, so they can't
  /// change until it ends, a few minutes later.
  beingChecked,

  /// It was reviewed, or withdrawn elsewhere, since the list was loaded.
  noLongerPending,
}

/// Reads and writes the user's facility requests (adds + corrections) in the
/// `facility_requests` staging table. The database lets people insert and read
/// their own rows only, and a new insert column must be granted there first.
/// [edit] and [withdraw] go through functions that act on the caller's own
/// pending requests; review happens in the Supabase dashboard.
class FacilityRequestService {
  FacilityRequestService({SupabaseClient? client}) : _injectedClient = client;

  final SupabaseClient? _injectedClient;

  /// Resolved on use, not on construction, so a screen that merely holds this
  /// service can be built without a Supabase session (in tests, or before
  /// sign-in).
  SupabaseClient get _client => _injectedClient ?? Supabase.instance.client;

  static const String _table = 'facility_requests';

  static String? _clean(String? v) {
    final t = v?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('Cannot submit a facility request while signed out');
    }
    return userId;
  }

  /// Submits a request to add a facility that isn't in the dataset. Name and
  /// website are both required.
  Future<void> submitNew({
    required String facilityName,
    required String website,
  }) async {
    await _client.from(_table).insert({
      'user_id': _requireUserId(),
      'request_type': 'new',
      'facility_name': facilityName.trim(),
      'website': website.trim(),
    });
  }

  /// Submits a correction to an existing facility. Any subset of fields may be
  /// provided; blanks are dropped. [reportedClosed] flags the facility as
  /// permanently closed, alongside whatever else was corrected.
  Future<void> submitCorrection({
    required String facilityId,
    required String facilityName,
    String? website,
    String? phone,
    String? hours,
    String? address,
    bool reportedClosed = false,
  }) async {
    await _client.from(_table).insert(
          correctionRow(
            userId: _requireUserId(),
            facilityId: facilityId,
            facilityName: facilityName,
            website: website,
            phone: phone,
            hours: hours,
            address: address,
            reportedClosed: reportedClosed,
          ),
        );
  }

  /// The row [submitCorrection] inserts. Split out so its shape can be
  /// checked without a database.
  @visibleForTesting
  static Map<String, dynamic> correctionRow({
    required String userId,
    required String facilityId,
    required String facilityName,
    String? website,
    String? phone,
    String? hours,
    String? address,
    bool reportedClosed = false,
  }) {
    return {
      'user_id': userId,
      'request_type': 'correction',
      'facility_id': facilityId,
      'facility_name': facilityName.trim(),
      'website': _clean(website),
      'phone': _clean(phone),
      'hours': _clean(hours),
      'street_address': _clean(address),
      // Sent only when set, so an ordinary correction is the same row it
      // always was and the column's default stands.
      if (reportedClosed) 'reported_closed': true,
    };
  }

  /// Replaces the details of a pending request. The database trims them,
  /// stores blanks as null, and ignores everything but the name and website on
  /// a request for a new facility.
  Future<RequestChange> edit(
    String id, {
    required String facilityName,
    required String website,
    String? phone,
    String? hours,
    String? address,
    bool reportedClosed = false,
  }) async {
    _requireUserId();
    return _changeFrom(
      await _client.rpc<Object?>(
        'edit_facility_request',
        params: {
          'p_id': id,
          'p_facility_name': facilityName,
          'p_website': website,
          'p_phone': phone,
          'p_hours': hours,
          'p_street_address': address,
          'p_reported_closed': reportedClosed,
        },
      ),
    );
  }

  /// Takes a pending request back. It stays in [getMine], as `withdrawn`.
  Future<RequestChange> withdraw(String id) async {
    _requireUserId();
    return _changeFrom(
      await _client.rpc<Object?>(
        'withdraw_facility_request',
        params: {'p_id': id},
      ),
    );
  }

  static RequestChange _changeFrom(Object? answer) => switch (answer) {
        'saved' || 'withdrawn' => RequestChange.done,
        'checking' => RequestChange.beingChecked,
        'not_pending' => RequestChange.noLongerPending,
        _ => throw StateError('Unexpected answer to a request change: $answer'),
      };

  /// All of the signed-in user's requests, most recent first.
  Future<List<FacilityRequestEntry>> getMine() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const [];
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return (rows as List)
        .map(
          (r) =>
              FacilityRequestEntry.fromRow(Map<String, dynamic>.from(r as Map)),
        )
        .toList();
  }
}

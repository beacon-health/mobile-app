import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// What came of sending changes to a listing.
enum SubmitResult { sent, unchanged, notManager }

/// What came of a Beacon Admin's decision. Only [approved] and [declined]
/// changed anything.
enum ReviewResult {
  approved,
  declined,

  /// The listing moved on since the reviewer loaded it.
  changed,

  /// Reviewed, replaced or withdrawn in the meantime.
  notPending,

  /// Whoever sent it no longer manages the facility.
  senderGone,

  /// Nobody reviews their own edit.
  own,

  /// A new address needs its place on the map.
  needsPin,

  /// Not the number the person asking was shown.
  wrongNumber,

  /// The number ran out, or was wrong too often. A new call shows a new one.
  noNumber,
}

/// What came of asking to manage a facility.
enum AccessResult {
  sent,
  alreadyManager,

  /// They asked before, and it still waits.
  waiting,

  /// They have asked too often.
  tooMany,

  /// Several others are waiting for the same facility.
  busy,
}

/// Managing listings: a manager's side and the Beacon team's. Every method
/// throws when the data can't be read or written; the database decides who
/// may do what.
abstract class ListingRepository {
  /// Whether there is anything behind this at all. While there isn't, the app
  /// doesn't mention managing facilities.
  bool get isAvailable;

  /// What the signed-in person may do. [ListingAccess.none] for most people.
  Future<ListingAccess> access();

  /// Null when the person doesn't manage [facilityId] (any more).
  Future<ManagedListing?> listing(String facilityId);

  /// Sends [changes] for review. Nothing changes for visitors yet.
  Future<SubmitResult> submit(
    String facilityId,
    Map<ListingField, Object?> changes,
  );

  /// "Everything here is still right."
  Future<void> confirm(String facilityId);

  /// Takes back an edit the person sent. False when it was already reviewed.
  Future<bool> withdraw(String editId);

  /// Edits waiting, oldest first, or the latest reviewed ones.
  Future<List<ReviewItem>> reviewItems({bool reviewed = false});

  Future<ReviewResult> approve(
    ReviewItem item, {
    double? latitude,
    double? longitude,
  });

  Future<ReviewResult> decline(ReviewItem item, {String? note});

  /// Asks to manage [facilityId]. [contact] is how to reach the person; it
  /// proves nothing, which is why Beacon calls the facility.
  Future<AccessResult> requestAccess(
    String facilityId, {
    required String name,
    required String role,
    required String contact,
    String? note,
  });

  /// Takes back a request. False when it was already answered.
  Future<bool> withdrawRequest(String requestId);

  /// People asking to manage a facility, oldest first.
  Future<List<AccessRequestItem>> accessRequests();

  /// Shows the person asking a number to read out, for a few minutes. Called
  /// as Beacon rings the facility. Null when the call can go ahead.
  Future<ReviewResult?> startAccessCall(String requestId);

  /// Makes the person a manager. [number] is what they read out on the call.
  Future<ReviewResult> giveAccess(String requestId, {required String number});

  Future<ReviewResult> declineAccess(String requestId, {String? note});

  Future<List<FacilityManager>> managers();

  /// Ends someone's access, and drops the edits they have waiting.
  Future<void> removeManager(FacilityManager manager);
}

/// Turns the feature off: nobody manages anything, so nobody is shown a way
/// in. What tests start from.
class NoListingBackend implements ListingRepository {
  const NoListingBackend();

  @override
  bool get isAvailable => false;

  static Never _unavailable() =>
      throw UnsupportedError('Managing listings is not available yet');

  @override
  Future<ListingAccess> access() async => ListingAccess.none;

  @override
  Future<ManagedListing?> listing(String facilityId) async => null;

  @override
  Future<List<ReviewItem>> reviewItems({bool reviewed = false}) async =>
      const [];

  @override
  Future<SubmitResult> submit(
    String facilityId,
    Map<ListingField, Object?> changes,
  ) async =>
      _unavailable();

  @override
  Future<void> confirm(String facilityId) async => _unavailable();

  @override
  Future<bool> withdraw(String editId) async => _unavailable();

  @override
  Future<ReviewResult> approve(
    ReviewItem item, {
    double? latitude,
    double? longitude,
  }) async =>
      _unavailable();

  @override
  Future<ReviewResult> decline(ReviewItem item, {String? note}) async =>
      _unavailable();

  @override
  Future<AccessResult> requestAccess(
    String facilityId, {
    required String name,
    required String role,
    required String contact,
    String? note,
  }) async =>
      _unavailable();

  @override
  Future<bool> withdrawRequest(String requestId) async => _unavailable();

  @override
  Future<List<AccessRequestItem>> accessRequests() async => const [];

  @override
  Future<ReviewResult?> startAccessCall(String requestId) async =>
      _unavailable();

  @override
  Future<ReviewResult> giveAccess(
    String requestId, {
    required String number,
  }) async =>
      _unavailable();

  @override
  Future<ReviewResult> declineAccess(String requestId, {String? note}) async =>
      _unavailable();

  @override
  Future<List<FacilityManager>> managers() async => const [];

  @override
  Future<void> removeManager(FacilityManager manager) async => _unavailable();
}

/// [ListingRepository] over Supabase. The tables behind it aren't readable by
/// the app at all; everything goes through functions that check the caller.
class SupabaseListingRepository implements ListingRepository {
  SupabaseListingRepository({SupabaseClient? client})
      : _injectedClient = client;

  final SupabaseClient? _injectedClient;

  @override
  bool get isAvailable => true;

  SupabaseClient get _client => _injectedClient ?? Supabase.instance.client;

  Future<Object?> _call(String function, [Map<String, dynamic>? params]) =>
      _client.rpc<Object?>(function, params: params);

  static Never _unexpected(Object? answer) =>
      throw StateError('Unexpected answer about a listing: $answer');

  @override
  Future<ListingAccess> access() async => ListingAccess.fromJson(
        Map<String, dynamic>.from((await _call('my_access'))! as Map),
      );

  @override
  Future<ManagedListing?> listing(String facilityId) async {
    final row = await _call('managed_listing', {'p_facility_id': facilityId});
    return row == null
        ? null
        : ManagedListing.fromJson(Map<String, dynamic>.from(row as Map));
  }

  @override
  Future<SubmitResult> submit(
    String facilityId,
    Map<ListingField, Object?> changes,
  ) async {
    final answer = await _call('submit_facility_edits', {
      'p_facility_id': facilityId,
      'p_changes': {
        for (final MapEntry(:key, :value) in changes.entries) key.key: value,
      },
    });
    return switch (answer) {
      'sent' => SubmitResult.sent,
      'unchanged' => SubmitResult.unchanged,
      'not_manager' => SubmitResult.notManager,
      _ => _unexpected(answer),
    };
  }

  @override
  Future<void> confirm(String facilityId) async {
    final answer =
        await _call('confirm_facility', {'p_facility_id': facilityId});
    if (answer != 'confirmed') _unexpected(answer);
  }

  @override
  Future<bool> withdraw(String editId) async {
    final answer = await _call('withdraw_facility_edit', {'p_id': editId});
    return switch (answer) {
      'withdrawn' => true,
      'not_pending' => false,
      _ => _unexpected(answer),
    };
  }

  @override
  Future<List<ReviewItem>> reviewItems({bool reviewed = false}) async {
    final rows = await _call('admin_list_edits', {'p_reviewed': reviewed});
    return [
      for (final row in rows! as List)
        if (ReviewItem.fromJson(Map<String, dynamic>.from(row as Map))
            case final ReviewItem item)
          item,
    ];
  }

  @override
  Future<ReviewResult> approve(
    ReviewItem item, {
    double? latitude,
    double? longitude,
  }) async =>
      _result(
        await _call('admin_review_edit', {
          'p_id': item.edit.id,
          'p_approve': true,
          'p_seen': item.liveValue,
          'p_latitude': latitude,
          'p_longitude': longitude,
        }),
      );

  @override
  Future<ReviewResult> decline(ReviewItem item, {String? note}) async =>
      _result(
        await _call('admin_review_edit', {
          'p_id': item.edit.id,
          'p_approve': false,
          'p_seen': item.liveValue,
          'p_note': note,
        }),
      );

  @override
  Future<AccessResult> requestAccess(
    String facilityId, {
    required String name,
    required String role,
    required String contact,
    String? note,
  }) async {
    final answer = await _call('request_facility_access', {
      'p_facility_id': facilityId,
      'p_name': name,
      'p_role': role,
      'p_contact': contact,
      'p_note': note,
    });
    return switch (answer) {
      'sent' => AccessResult.sent,
      'manager' => AccessResult.alreadyManager,
      'waiting' => AccessResult.waiting,
      'too_many' => AccessResult.tooMany,
      'busy' => AccessResult.busy,
      _ => _unexpected(answer),
    };
  }

  @override
  Future<bool> withdrawRequest(String requestId) async {
    final answer = await _call('withdraw_access_request', {'p_id': requestId});
    return switch (answer) {
      'withdrawn' => true,
      'not_pending' => false,
      _ => _unexpected(answer),
    };
  }

  @override
  Future<List<AccessRequestItem>> accessRequests() async => [
        for (final row in (await _call('admin_list_access_requests'))! as List)
          AccessRequestItem.fromJson(Map<String, dynamic>.from(row as Map)),
      ];

  @override
  Future<ReviewResult?> startAccessCall(String requestId) async {
    final answer = await _call('admin_start_access_call', {'p_id': requestId});
    return answer == 'started' ? null : _result(answer);
  }

  @override
  Future<ReviewResult> giveAccess(
    String requestId, {
    required String number,
  }) async =>
      _result(
        await _call('admin_review_access_request', {
          'p_id': requestId,
          'p_approve': true,
          'p_number': number,
        }),
      );

  @override
  Future<ReviewResult> declineAccess(String requestId, {String? note}) async =>
      _result(
        await _call('admin_review_access_request', {
          'p_id': requestId,
          'p_approve': false,
          'p_note': note,
        }),
      );

  @override
  Future<List<FacilityManager>> managers() async => [
        for (final row in (await _call('admin_list_managers'))! as List)
          FacilityManager.fromJson(Map<String, dynamic>.from(row as Map)),
      ];

  @override
  Future<void> removeManager(FacilityManager manager) async {
    final answer = await _call('admin_remove_manager', {
      'p_user_id': manager.userId,
      'p_facility_id': manager.facilityId,
    });
    // Gone already is what was asked for.
    if (answer != 'removed' && answer != 'not_manager') _unexpected(answer);
  }

  static ReviewResult _result(Object? answer) => switch (answer) {
        'approved' => ReviewResult.approved,
        'declined' => ReviewResult.declined,
        'changed' => ReviewResult.changed,
        'not_pending' => ReviewResult.notPending,
        'wrong_number' => ReviewResult.wrongNumber,
        'no_number' => ReviewResult.noNumber,
        'sender_gone' => ReviewResult.senderGone,
        'own' => ReviewResult.own,
        'needs_pin' => ReviewResult.needsPin,
        _ => _unexpected(answer),
      };
}

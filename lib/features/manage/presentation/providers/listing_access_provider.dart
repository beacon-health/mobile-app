import 'dart:async';

import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:flutter/foundation.dart';

/// What the signed-in person may do beyond using the app, kept current as
/// they sign in and out. It only decides what to show: the database checks
/// every read and write itself.
class ListingAccessProvider extends ChangeNotifier {
  ListingAccessProvider({
    required ListingRepository repository,
    GuestModeService? session,
  })  : _repository = repository,
        _session = session ?? GuestModeService() {
    _session.addListener(_onSessionChanged);
    _onSessionChanged();
  }

  final ListingRepository _repository;
  final GuestModeService _session;

  String? _userId;
  bool _disposed = false;

  ListingAccess _access = ListingAccess.none;
  ListingAccess get access => _access;

  /// The last check failed, so [access] may be missing something.
  bool get hasFailed => _hasFailed;
  bool _hasFailed = false;

  /// Whether facilities can be managed in this app at all.
  bool get isAvailable => _repository.isAvailable;

  void _onSessionChanged() {
    final userId = _session.currentUser?.id;
    // Also called when a session is merely refreshed.
    if (userId == _userId) return;
    _userId = userId;
    _access = ListingAccess.none;
    _hasFailed = false;
    if (!_disposed) notifyListeners();
    if (userId != null) unawaited(refresh());
  }

  /// Asks again: after a change, or when the last check failed.
  Future<void> refresh() async {
    final userId = _userId;
    if (userId == null || !isAvailable) return;
    ListingAccess? access;
    try {
      access = await _repository.access();
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'ListingAccessProvider.refresh',
      );
    }
    // Someone else may have signed in while this was on its way.
    if (_disposed || userId != _userId) return;
    if (access != null) _access = access;
    _hasFailed = access == null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }
}

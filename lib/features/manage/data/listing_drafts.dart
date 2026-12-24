import 'dart:convert';

import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/domain/listing_input.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Changes a manager has saved but not submitted. They stay on this device,
/// so leaving the page or closing the browser doesn't lose them, until they
/// are submitted or the person signs out.
class ListingDrafts extends ChangeNotifier {
  factory ListingDrafts() => _instance;

  ListingDrafts._();

  static final ListingDrafts _instance = ListingDrafts._();

  static const String _prefix = 'listing_draft.';

  final Map<String, Map<ListingField, Object?>> _loaded = {};

  /// One person's changes never show to the next on a shared computer.
  static String _key(String facilityId) =>
      '$_prefix${GuestModeService().currentUser?.id}.$facilityId';

  /// Reads what was kept for a facility. Call it before [applyTo].
  Future<void> load(String facilityId) async {
    final key = _key(facilityId);
    if (_loaded.containsKey(key)) return;
    var changes = <ListingField, Object?>{};
    try {
      final prefs = await SharedPreferences.getInstance();
      final kept = prefs.getString(key);
      if (kept != null) {
        changes = {
          for (final MapEntry(key: name, :value)
              in (json.decode(kept) as Map<String, dynamic>).entries)
            if (ListingField.parse(name) case final ListingField field)
              field: value,
        };
      }
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'ListingDrafts.load',
      );
    }
    _loaded.putIfAbsent(key, () => changes);
  }

  /// [listing] with the changes kept for it, less those that no longer change
  /// anything or that the database would refuse by now.
  ManagedListing applyTo(ManagedListing listing) => listing.withUnsent({
        for (final MapEntry(key: field, :value)
            in (_loaded[_key(listing.id)] ?? const {}).entries)
          if (!ListingInput.isSame(field, value, listing.submitted(field)) &&
              !_isOver(field, value))
            field: value,
      });

  /// A closure whose reopening day has come.
  static bool _isOver(ListingField field, Object? value) {
    if (field != ListingField.closure || value is! Map) return false;
    final reopens = DateTime.tryParse(value['reopens_on'] as String? ?? '');
    return reopens != null && !reopens.isAfter(DateTime.now());
  }

  /// Replaces everything kept for a facility.
  Future<void> save(
    String facilityId,
    Map<ListingField, Object?> changes,
  ) async {
    final key = _key(facilityId);
    _loaded[key] = changes;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (changes.isEmpty) {
        await prefs.remove(key);
      } else {
        await prefs.setString(
          key,
          json.encode({
            for (final MapEntry(key: field, :value) in changes.entries)
              field.key: value,
          }),
        );
      }
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'ListingDrafts.save',
      );
    }
  }

  /// Forgets every facility's changes.
  Future<void> clear() async {
    _loaded.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith(_prefix)) await prefs.remove(key);
    }
  }

  /// Forgets what is in memory, as a restart does.
  @visibleForTesting
  void debugReset() => _loaded.clear();
}

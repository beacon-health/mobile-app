import 'dart:async';

import 'package:beacon_app/core/services/auth_stream_errors.dart';
import 'package:beacon_app/core/services/eligibility_preferences_service.dart';
import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/locale_provider.dart';
import 'package:beacon_app/core/services/theme_mode_provider.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/core/utils/zip_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Bridges local preferences (ZIP, theme, locale, location opt-in) with the
/// signed-in user's `user_settings` row. On sign-in it applies the remote row
/// locally (inserting one if absent); call [pushLocal] after any local change.
class UserSettingsService {
  UserSettingsService._();
  static final UserSettingsService instance = UserSettingsService._();

  static const String _table = 'user_settings';
  static const String _logContext = 'UserSettingsService';

  StreamSubscription<AuthState>? _authSubscription;

  /// Starts listening to auth state changes, and syncs a signed-in user in
  /// the background: the first screen shows this device's own settings rather
  /// than waiting on the network. Idempotent.
  Future<void> init() async {
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentUser != null) unawaited(syncOnSignIn());
      _authSubscription?.cancel();
      _authSubscription = client.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.signedIn ||
            state.event == AuthChangeEvent.initialSession ||
            state.event == AuthChangeEvent.userUpdated) {
          unawaited(syncOnSignIn());
        }
      }, onError: onAuthStreamError('$_logContext.authState'));
    } catch (e, stackTrace) {
      ErrorReporter.instance
          .report(e, stackTrace, context: '$_logContext.init');
    }
  }

  /// Loads the signed-in user's settings (if any) and applies them locally.
  /// If no row exists, inserts one with the current local values.
  ///
  /// Signing in raises more than one auth event at once (`signedIn`, then
  /// `initialSession` or `userUpdated`), so overlapping calls share one sync
  /// rather than racing each other to insert the same row.
  Future<void> syncOnSignIn() =>
      _syncing ??= _syncOnSignIn().whenComplete(() => _syncing = null);

  Future<void>? _syncing;

  /// Counts changes made on this device, so a sync that was already under way
  /// doesn't put the old value back.
  int _localChanges = 0;

  Future<void> _syncOnSignIn() async {
    final userId = _currentUserId();
    if (userId == null) return;

    final localChanges = _localChanges;
    try {
      final client = Supabase.instance.client;
      final row = await client
          .from(_table)
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (row == null) {
        await _insertCurrent(userId);
        return;
      }

      if (_localChanges != localChanges) return;
      await _applyToLocal(row);
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: '$_logContext.syncOnSignIn',
      );
    }
  }

  /// Pushes the current local provider values to Supabase via upsert.
  ///
  /// No-op if the user is not signed in.
  Future<void> pushLocal() async {
    final userId = _currentUserId();
    if (userId == null) return;
    _localChanges++;
    try {
      await Supabase.instance.client.from(_table).upsert(
            _payload(userId),
            onConflict: 'user_id',
          );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: '$_logContext.pushLocal',
      );
    }
  }

  /// Creates the user's first row. Another device or session may have made it
  /// since the read that found none; theirs stands, so a duplicate is a no-op
  /// rather than an error.
  Future<void> _insertCurrent(String userId) async {
    try {
      await Supabase.instance.client.from(_table).upsert(
            _payload(userId, includeCreatedAt: true),
            onConflict: 'user_id',
            ignoreDuplicates: true,
          );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: '$_logContext._insertCurrent',
      );
    }
  }

  Future<void> _applyToLocal(Map<String, dynamic> row) async {
    final zip = row['zip_code'] as String?;
    final themeMode = row['theme_mode'] as String?;
    final locale = row['locale'] as String?;
    final locationSearchEnabled = row['location_search_enabled'] as bool?;
    final eligibilityJson = row['eligibility'];
    final preferencesJson = row['preferences'];

    // Lat/lng are looked up again from the ZIP, so the cloud row holds no
    // device-derived coordinates that could go stale. Anything that isn't five
    // digits is a GPS label written by an older build, not a ZIP. The ZIP
    // this device already has needs no second lookup.
    if (zip != null &&
        ZipState.isWellFormed(zip) &&
        zip != ZipCodeService().zipCode) {
      // syncToCloud false: this value came from the cloud, so re-uploading it
      // would be a redundant write.
      final result = await ZipCodeService().setZipCode(
        zip,
        syncToCloud: false,
      );
      // A ZIP saved before its state was gated is expected, not a fault, and
      // so is being offline; the device keeps the location it already has.
      // A browser can't place every ZIP a phone can, which is expected too.
      // The ZIP itself stays out of the report: it says where someone lives.
      if (result == ZipResult.notFound && ZipCodeService.hasDeviceGeocoder()) {
        ErrorReporter.instance.report(
          Exception('Could not geocode the cloud-stored ZIP'),
          StackTrace.current,
          context: '$_logContext._applyToLocal',
        );
      }
    }
    if (locationSearchEnabled != null) {
      await ZipCodeService()
          .setLocationSearchEnabled(locationSearchEnabled, syncToCloud: false);
    }
    if (themeMode != null) {
      final mode = _parseThemeMode(themeMode);
      if (mode != null) {
        await ThemeModeProvider().setThemeMode(mode, syncToCloud: false);
      }
    }
    if (locale != null && locale.isNotEmpty) {
      await LocaleProvider().setLocale(Locale(locale), syncToCloud: false);
    }
    await EligibilityPreferencesService().applyFromCloud(
      eligibility: eligibilityJson is Map<String, dynamic>
          ? EligibilityState.fromJson(eligibilityJson)
          : null,
      preferences: preferencesJson is Map<String, dynamic>
          ? PreferencesState.fromJson(preferencesJson)
          : null,
    );
  }

  Map<String, dynamic> _payload(
    String userId, {
    bool includeCreatedAt = false,
  }) {
    final zip = ZipCodeService();
    final ep = EligibilityPreferencesService();
    final now = DateTime.now().toUtc().toIso8601String();
    // While GPS is in use, zipCode holds a label rather than a real ZIP.
    // Storing it would fail to geocode on the next sign-in.
    final localZip = zip.zipCode;
    final zipCode =
        localZip != null && ZipState.isWellFormed(localZip) ? localZip : null;
    return {
      'user_id': userId,
      'zip_code': zipCode,
      'theme_mode': _themeModeName(ThemeModeProvider().themeMode),
      'locale': LocaleProvider().locale.languageCode,
      'location_search_enabled': zip.locationSearchEnabled,
      'eligibility': ep.eligibility.toJson(),
      'preferences': ep.preferences.toJson(),
      'updated_at': now,
      if (includeCreatedAt) 'created_at': now,
    };
  }

  String? _currentUserId() {
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  static String _themeModeName(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  static ThemeMode? _parseThemeMode(String raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
    }
    return null;
  }

  void dispose() {
    _authSubscription?.cancel();
    _authSubscription = null;
  }
}

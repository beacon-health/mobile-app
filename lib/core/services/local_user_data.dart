import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/features/manage/data/listing_drafts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Clears every per-user value cached on the device. Shared by sign-out and
/// account deletion so the two paths can't drift apart.
///
/// Clearing the ZIP state also resets `hasCompletedOnboarding`, which is what
/// sends the user back through the location step.
Future<void> clearLocalUserData({required String logContext}) async {
  try {
    await ZipCodeService().clear();
    RecentFacilitiesService().clear();
    await ListingDrafts().clear();
  } catch (e, stackTrace) {
    ErrorReporter.instance.report(e, stackTrace, context: logContext);
  }
}

/// Removes the "what do you have access to" answers and preferences that older
/// versions kept on the device. Nothing reads them any more, and they say
/// something about the person's health cover and income.
Future<void> forgetRetiredAnswers() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final retired = prefs
        .getKeys()
        .where((key) => key.startsWith('elig.') || key.startsWith('pref.'))
        .toList();
    for (final key in retired) {
      await prefs.remove(key);
    }
  } catch (e, stackTrace) {
    ErrorReporter.instance
        .report(e, stackTrace, context: 'forgetRetiredAnswers');
  }
}

import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/services/browser.dart';
import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/sign_in_result.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sign-in in a browser. A phone shows a sheet over the app; a browser leaves
/// for Apple's or Google's own page and comes back to
/// [AppRoutes.signedIn], where [destinationFor] reads how it went.
///
/// Supabase runs the exchange, so each provider needs its web client and
/// secret in the Supabase dashboard, and every address Beacon is served from
/// has to be among the redirect addresses allowed there (README → Web).
abstract final class WebSignInService {
  /// Leaves for [provider]'s page. The result only says whether the browser
  /// went; Supabase picks up the session when it returns.
  static Future<SignInResult> signIn(OAuthProvider provider) async {
    try {
      final left = await Supabase.instance.client.auth.signInWithOAuth(
        provider,
        redirectTo: returnAddress(siteAddress),
        queryParams: {
          // On a shared or library computer, never assume the last person.
          if (provider == OAuthProvider.google) 'prompt': 'select_account',
        },
      );
      return SignInResult(
        left ? SignInOutcome.leftForProvider : SignInOutcome.failed,
      );
    } catch (e, stack) {
      ErrorReporter.instance.report(
        e,
        stack,
        context: 'WebSignInService.signIn',
      );
      return const SignInResult(SignInOutcome.failed);
    }
  }

  /// Where the provider sends the person back to, for a site at [site]. It
  /// has to match an address allowed in Supabase exactly.
  @visibleForTesting
  static String returnAddress(Uri site) =>
      site.resolve(AppRoutes.signedIn.substring(1)).toString();

  /// Where to go from [returned], the address the browser came back to: on to
  /// the location step once signed in, as on a phone. Changing one's mind
  /// leads quietly back to where it started; anything else says it failed.
  static String destinationFor(Uri returned, {required bool isGuest}) {
    if (!isGuest) return AppRoutes.location;

    // Supabase puts the reason in the query, the fragment, or both.
    final details = {
      ...Uri.splitQueryString(returned.fragment),
      ...returned.queryParameters,
    };
    final error = details['error'];
    if (error == null && !details.containsKey('code')) return AppRoutes.start;
    if (error == 'access_denied' || error == 'user_cancelled_authorize') {
      return AppRoutes.start;
    }
    ErrorReporter.instance.report(
      StateError(
        'Web sign-in came back without a session '
        '(error: $error, code: ${details['error_code']})',
      ),
      StackTrace.current,
      context: 'WebSignInService.destinationFor',
    );
    return AppRoutes.welcomeSignInFailed;
  }
}

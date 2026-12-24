/// The address of every screen. On the web these are what the browser shows,
/// so they are kept once published; on phones they only name the screens.
///
/// Nothing personal goes in one: addresses end up in browser history and in
/// server logs. A ZIP code or an answer about someone stays on the device.
abstract final class AppRoutes {
  /// Sends the person on: to [home] once set up, otherwise to [welcome].
  static const String start = '/';

  static const String welcome = '/welcome';

  /// Where Apple's and Google's pages return to in a browser. Registered with
  /// Supabase, so it can't change on its own.
  static const String signedIn = '/signed-in';

  /// [welcome], saying that signing in didn't work.
  static const String welcomeSignInFailed = '$welcome?$signInKey=failed';
  static const String signInKey = 'sign-in';

  static const String location = '/location';
  static const String zipEntry = '/location/zip';

  static const String home = '/home';
  static const String map = '/map';
  static const String profile = '/profile';
  static const String settings = '/settings';

  /// The tabs' addresses, in `NavTab` order.
  static const List<String> tabs = [home, map, profile, settings];

  static const String myRatings = '/profile/ratings';
  static const String myRequests = '/profile/requests';

  /// A facility's page for its managers, and where they edit it.
  static String managedFacility(String id) =>
      '/profile/facilities/${Uri.encodeComponent(id)}';
  static String editFacility(String id) => '${managedFacility(id)}/edit';

  /// For the Beacon team.
  static const String editReviews = '/profile/reviews';
  static const String accessRequests = '/profile/access';
  static const String facilityManagers = '/profile/managers';

  /// One facility's page, which anyone can open from a link.
  static String place(String id) => '/place/${Uri.encodeComponent(id)}';

  /// [zipEntry], reached because the device wouldn't share its location.
  static const String zipEntryLocationOff = '$zipEntry?$locationOffKey=off';
  static const String locationOffKey = 'location';
}

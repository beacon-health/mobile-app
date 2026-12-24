import 'dart:convert';

import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/web_sign_in_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/features/auth/presentation/pages/location_choice_page.dart';
import 'package:beacon_app/features/auth/presentation/pages/login_page.dart';
import 'package:beacon_app/features/auth/presentation/pages/zip_entry_page.dart';
import 'package:beacon_app/features/home/presentation/widgets/main_nav_bar.dart';
import 'package:beacon_app/features/manage/presentation/pages/access_requests_page.dart';
import 'package:beacon_app/features/manage/presentation/pages/edit_listing_page.dart';
import 'package:beacon_app/features/manage/presentation/pages/edit_reviews_page.dart';
import 'package:beacon_app/features/manage/presentation/pages/facility_managers_page.dart';
import 'package:beacon_app/features/manage/presentation/pages/managed_facility_page.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/pages/place_page.dart';
import 'package:beacon_app/features/settings/presentation/pages/my_ratings_page.dart';
import 'package:beacon_app/features/settings/presentation/pages/my_requests_page.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the app's router: every screen that has an address, and who may
/// open it. Make one and keep it; a rebuilt router forgets where it was.
///
/// Dialogs and sheets are not here. They open over whatever screen is showing
/// and have no address of their own.
GoRouter createAppRouter({
  String initialLocation = AppRoutes.start,
  List<RouteBase> extraRoutes = const [],
}) {
  // A pushed screen shows its address too, so a facility opened from the map
  // can be copied from the address bar and sent to someone.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  return GoRouter(
    initialLocation: initialLocation,
    extraCodec: const _DropExtraCodec(),
    redirect: (_, state) => redirectFor(
      state.uri,
      isOnboarded: ZipCodeService().hasCompletedOnboarding,
      isGuest: GuestModeService().isGuest,
    ),
    // An address Beacon doesn't have: a typo, or a link that has gone stale.
    onException: (_, __, router) => router.go(AppRoutes.start),
    routes: [
      GoRoute(
        path: AppRoutes.start,
        // Never shown: [redirectFor] always sends this one on.
        builder: (_, __) => const SizedBox.shrink(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (_, state) => LoginPage(
          signInFailed:
              state.uri.queryParameters[AppRoutes.signInKey] == 'failed',
        ),
      ),
      GoRoute(
        path: AppRoutes.signedIn,
        redirect: (_, state) => WebSignInService.destinationFor(
          state.uri,
          isGuest: GuestModeService().isGuest,
        ),
      ),
      GoRoute(
        path: AppRoutes.location,
        builder: (_, __) => const LocationChoicePage(),
        routes: [
          GoRoute(
            path: 'zip',
            builder: (_, state) => ZipEntryPage(
              // A guest who has just signed in starts from the ZIP they had.
              prefilledZip:
                  ZipCodeService().previousZipCode ?? ZipCodeService().zipCode,
              locationOff:
                  state.uri.queryParameters[AppRoutes.locationOffKey] == 'off',
            ),
          ),
        ],
      ),
      _tab(AppRoutes.home, NavTab.home),
      _tab(AppRoutes.map, NavTab.map),
      _tab(
        AppRoutes.profile,
        NavTab.profile,
        routes: [
          GoRoute(path: 'ratings', builder: (_, __) => const MyRatingsPage()),
          GoRoute(path: 'requests', builder: (_, __) => const MyRequestsPage()),
          GoRoute(
            path: 'facilities/:id',
            builder: (_, state) => ManagedFacilityPage(
              key: state.pageKey,
              facilityId: state.pathParameters['id']!,
            ),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, state) => EditListingPage(
                  key: state.pageKey,
                  facilityId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
          GoRoute(path: 'reviews', builder: (_, __) => const EditReviewsPage()),
          GoRoute(
            path: 'access',
            builder: (_, __) => const AccessRequestsPage(),
          ),
          GoRoute(
            path: 'managers',
            builder: (_, __) => const FacilityManagersPage(),
          ),
        ],
      ),
      _tab(AppRoutes.settings, NavTab.settings),
      GoRoute(
        path: '/place/:id',
        builder: (_, state) => PlacePage(
          key: state.pageKey,
          facilityId: state.pathParameters['id']!,
          facility: switch (state.extra) {
            final Facility facility => facility,
            _ => null,
          },
        ),
      ),
      ...extraRoutes,
    ],
  );
}

/// Four addresses, one page. Sharing the key is what keeps the tabs alive:
/// moving from one to another updates [MainNavBar] in place, so the map and
/// every scroll position stay as they were.
GoRoute _tab(String path, int tab, {List<RouteBase> routes = const []}) =>
    GoRoute(
      path: path,
      pageBuilder: (_, __) => MaterialPage<void>(
        key: const ValueKey('tabs'),
        name: path,
        child: MainNavBar(selectedTab: tab),
      ),
      routes: routes,
    );

/// Where [uri] should lead instead, or null to open it. On phones only the
/// first screen is ever in question; in a browser anyone can type anything.
@visibleForTesting
String? redirectFor(
  Uri uri, {
  required bool isOnboarded,
  required bool isGuest,
}) {
  final path = uri.path;
  if (path == AppRoutes.start || path == AppRoutes.welcome) {
    // A guest signing in from the Profile tab is already set up, but still
    // has to be told that it didn't work.
    if (uri.queryParameters.containsKey(AppRoutes.signInKey)) return null;
    if (isOnboarded) return AppRoutes.home;
    return path == AppRoutes.welcome ? null : AppRoutes.welcome;
  }
  final isTab =
      AppRoutes.tabs.any((tab) => path == tab || path.startsWith('$tab/'));
  // The tabs have nothing to show until Beacon knows where to look.
  if (isTab && !isOnboarded) return AppRoutes.welcome;

  // Everything beneath Profile belongs to an account.
  if (isGuest && path.startsWith('${AppRoutes.profile}/')) {
    return AppRoutes.profile;
  }
  return null;
}

/// Keeps what one screen hands another out of the browser's history, where a
/// facility would go stale. After a reload the screen looks it up again.
class _DropExtraCodec extends Codec<Object?, Object?> {
  const _DropExtraCodec();

  @override
  Converter<Object?, Object?> get encoder => const _ToNull();

  @override
  Converter<Object?, Object?> get decoder => const _ToNull();
}

class _ToNull extends Converter<Object?, Object?> {
  const _ToNull();

  @override
  Object? convert(Object? input) => null;
}

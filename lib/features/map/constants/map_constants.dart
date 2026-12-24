import 'package:beacon_app/core/theme/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

class MapConstants {
  static const double defaultZoom = 12.0;
  static const double detailZoom = 15.0;
  static const double markerZoom = 16.0;

  /// At or above this zoom, markers render individually; below it, nearby
  /// facilities are clustered into count bubbles.
  static const double clusterZoomThreshold = 14.0;

  /// Where the "use my location" button lands: close enough that pins are
  /// no longer clustered, not so close that their names crowd in
  /// ([detailZoom]).
  static const double myLocationZoom = clusterZoomThreshold;

  static const double searchBarAreaHeight = 160.0;
  static const double panelMinHeight = 80.0;
  static const double panelDefaultHeightRatio = 0.30;

  /// Share of the height the map takes when the list has the rest, below it.
  static const double mapAboveListHeightRatio = 0.45;

  /// From this width up the list has room for two columns of rows.
  static const double twoColumnListWidth = 720;

  /// Collapsed height of the single-facility card, as a fraction of screen
  /// height. Expanded height is computed to stop below the search/filter bars.
  static const double singleCardDefaultHeightRatio = 0.45;
  static const double panelBottomOffset = 60.0;

  static const double minFlickVelocity = 500.0;
  static const double panelDragThreshold = 3.0;

  static const double defaultLatitude = 41.8781;
  static const double defaultLongitude = -87.6298;

  /// Fixed query radius. The Distance filter was removed in favor of the
  /// "Search this area" button — every query (initial, ZIP change, search
  /// here) uses this radius.
  static const double defaultRadiusMiles = 5.0;

  /// Zoom that roughly frames a [defaultRadiusMiles] query.
  static const double radiusFramingZoom = 12.0;

  /// Zoom used when a list row is expanded — centers the facility closer than
  /// the default region view, but below the tight single-card [markerZoom].
  static const double listExpandZoom = 14.0;

  /// Zoom for the Home page map cutout. The cutout renders markers unclustered
  /// in a ~160pt-wide frame, so it needs a tight neighborhood view — anything
  /// wider stacks pins into an unreadable pile.
  static const double homeCutoutZoom = 14.0;

  /// Canonical (locale-independent) location labels. Stored/compared
  /// internally so language switches can't break the "is this a placeholder
  /// label?" logic; widgets translate them at display time.
  static const String mapAreaSentinel = 'Map area';

  /// Ceiling on a facility query before the UI gives up and shows its empty
  /// or error state, so a hung request can't spin forever.
  static const Duration facilityQueryTimeout = Duration(seconds: 30);

  /// How long typing in the search bar pauses before every covered state is
  /// searched, so each keystroke doesn't send a query.
  static const Duration searchDebounce = Duration(milliseconds: 400);

  static const Duration animationDuration = AppMotion.medium;

  /// Delay before driving the map after a tab switch, so the IndexedStack has
  /// swapped and the map controller exists.
  static const Duration navSettleDelay = Duration(milliseconds: 300);
  static const Curve animationCurve = AppMotion.curve;

  static const double panelHeaderHeight = 50.0;

  /// Bottom padding in the facility list so the last card clears the nav bar.
  static const double listBottomInset = 100.0;
}

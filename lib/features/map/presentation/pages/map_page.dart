import 'dart:async';
import 'dart:math' as math;

import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/services/accessibility_settings.dart';
import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/maps_availability.dart';
import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/utils/window_size.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/core/widgets/empty_state.dart';
import 'package:beacon_app/core/widgets/facility_request_dialog.dart';
import 'package:beacon_app/core/widgets/over_map.dart';
import 'package:beacon_app/core/widgets/sign_in_prompt_dialog.dart';
import 'package:beacon_app/features/map/constants/facility_categories.dart';
import 'package:beacon_app/features/map/constants/filter_constants.dart';
import 'package:beacon_app/features/map/constants/map_constants.dart';
import 'package:beacon_app/features/map/data/facility_repository.dart';
import 'package:beacon_app/features/map/data/search_limit_exception.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:beacon_app/features/map/presentation/providers/map_facilities.dart';
import 'package:beacon_app/features/map/presentation/services/facility_actions_service.dart';
import 'package:beacon_app/features/map/presentation/services/facility_filter_service.dart';
import 'package:beacon_app/features/map/presentation/services/location_service.dart';
import 'package:beacon_app/features/map/presentation/services/map_style_service.dart';
import 'package:beacon_app/features/map/presentation/services/marker_management_service.dart';
import 'package:beacon_app/features/map/presentation/services/url_launcher_service.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_card.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_details.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_list_panel.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/components/filter_bar.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/components/filter_modal.dart';
import 'package:beacon_app/features/map/presentation/widgets/markers/marker_icon_factory.dart';
import 'package:beacon_app/features/map/presentation/widgets/search/facility_search.dart';
import 'package:beacon_app/features/map/presentation/widgets/search/search_pill.dart';
import 'package:beacon_app/features/map/utils/facility_formatting.dart';
import 'package:beacon_app/features/map/utils/map_geometry.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:duo_kit/duo_kit.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// What a back press undoes on the map, innermost layer first.
enum MapBackTarget {
  /// The filters, standing in the list's place.
  filters,

  /// The single-facility card opened from a marker.
  facilityCard,

  /// A list row expanded in place.
  expandedRow,

  /// The list pulled up to full height.
  expandedPanel,

  /// Text in the search field.
  searchText,

  /// Nothing is open; the press belongs to whoever is above the map.
  nothing,
}

/// Which layer a back press closes, given what is open: whatever covers the
/// most goes first. A card sits on top of everything; a raised list hides the
/// map and is lowered before the search that filled it is thrown away, so one
/// press never costs both the view and the typed text.
MapBackTarget mapBackTarget({
  required bool filtersOpen,
  required bool cardOpen,
  required bool rowExpanded,
  required bool hasSearchText,
  required bool panelFullyExpanded,
}) {
  if (filtersOpen) return MapBackTarget.filters;
  if (cardOpen) return MapBackTarget.facilityCard;
  if (rowExpanded) return MapBackTarget.expandedRow;
  if (panelFullyExpanded) return MapBackTarget.expandedPanel;
  if (hasSearchText) return MapBackTarget.searchText;
  return MapBackTarget.nothing;
}

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => MapPageState();
}

class MapPageState extends State<MapPage>
    with
        AutomaticKeepAliveClientMixin,
        TickerProviderStateMixin,
        WidgetsBindingObserver {
  /// Where the map opens: on the saved area, or wide over the default one.
  ///
  /// It starts there rather than flying there. On iOS a flight asked for while
  /// the map is still being set up can be dropped or end somewhere else.
  CameraPosition get _startingCamera {
    final isDefault = _currentLatitude == MapConstants.defaultLatitude &&
        _currentLongitude == MapConstants.defaultLongitude;
    return CameraPosition(
      target: LatLng(_currentLatitude, _currentLongitude),
      zoom: isDefault ? MapConstants.defaultZoom : MapConstants.detailZoom,
    );
  }

  /// Slack allowed when asking "is the camera still where the focus put it?"
  static const double _focusTolerancePx = 24;
  static const double _focusToleranceZoom = 0.25;

  /// Margin kept around a cluster's members when the camera zooms to fit them.
  static const double _clusterFitPadding = 56;

  /// Closest the camera goes when fitting a cluster a few doors wide.
  static const double _clusterFitMaxZoom = 19;

  /// The least map kept in play when a tall sheet covers nearly all of it.
  static const double _minVisibleStrip = 80;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  /// What is loaded, found, and filtered.
  late final MapFacilities _facilities;

  Timer? _searchDebounce;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _chromeKey = GlobalKey();
  GoogleMapController? _googleMapController;
  bool _isMapCreated = false;

  /// What the list panel shows: the filtered facilities on screen, nearest
  /// first (see [_listCenter]). Markers draw all the filtered ones.
  List<Facility> _listFacilities = [];

  /// The map's last reported view, or null while it isn't known — before the
  /// map exists, or while the camera travels to a newly loaded area.
  LatLngBounds? _visibleBounds;

  bool _isPanelOpen = false;
  bool _isFullyExpanded = false;

  /// Whether opening a row is what raised the list, so closing that row
  /// lowers it again. A list the user raised stays up.
  bool _raisedForRow = false;

  /// Settings → Accessibility → "Open Map as a list", as last applied.
  bool _openMapAsList = false;
  bool _isSearchActive = false;
  bool _isKeyboardVisible = false;
  Timer? _keyboardHideDebounce;
  bool _showSingleFacility = false;

  /// Drives the slide-down exit animation for the single-facility card so a
  /// swipe (or map tap) collapses it smoothly, matching the list panel — not
  /// an instant disappear.
  bool _cardDismissing = false;

  /// Single-facility card height state: false = default (~45% h), true =
  /// expanded (~85% h). Driven by the handle-bar swipe, like the list panel.
  bool _singleCardExpanded = false;
  Facility? _selectedFacility;
  late final FacilityProvider _facilityProvider;
  final Set<Marker> _markers = {};
  double _currentZoom = MapConstants.defaultZoom;

  /// The zoom the pins now on the map were drawn for.
  double _markersZoom = MapConstants.defaultZoom;
  bool get _showFacilityNames => _currentZoom >= MapConstants.detailZoom;
  final Map<String, BitmapDescriptor> _markerIconCache = {};
  Timer? _markerUpdateDebounce;
  bool _isUpdatingMarkers = false;

  /// A marker refresh was asked for while one was running. Dropping it left
  /// the map showing clusters from a zoom level it had already left.
  bool _markerUpdateQueued = false;

  late String _currentLocation;
  Brightness? _lastBrightness;

  /// True while the my-location button (in the resources search bar) resolves
  /// GPS.
  bool _isLocatingUser = false;

  double _currentLatitude = MapConstants.defaultLatitude;
  double _currentLongitude = MapConstants.defaultLongitude;

  /// Whether the OS has already granted GPS permission. Re-checked after each
  /// prompt or external change.
  bool _locationGranted = false;

  /// Whether the user chose GPS over a ZIP. The blue dot shows only when both
  /// this and [_locationGranted] hold: someone who switched to a ZIP has said
  /// they don't want to be located, permission or not.
  bool _gpsMode = false;

  /// Center the facility list was last queried around, plus the live camera
  /// target. When the two drift apart, the "Search this area" button appears
  /// (Yelp / Google Maps pattern). We never auto-query on pan.
  LatLng? _lastQueryCenter;
  LatLng? _mapCenter;
  bool _showSearchAreaButton = false;
  bool _isSearchingArea = false;

  /// The camera as the map last reported it.
  late CameraPosition _camera = _startingCamera;

  /// Set while a facility holds the camera's attention (card open, or a list
  /// row expanded): where the camera was beforehand, and where the focus put
  /// it. Releasing the facility returns to the first — unless the user has
  /// since moved the map away from the second, in which case it stays put.
  CameraPosition? _cameraBeforeFocus;
  CameraPosition? _focusCamera;

  /// The focus animation is still running, so [_camera] can't yet be compared
  /// with [_focusCamera].
  bool _focusInFlight = false;

  /// Whether the list has a place of its own instead of rising over the map,
  /// as of the last build: beside or under the map, by the window's size, or
  /// across the fold of a phone that is half open. A place, and the filters,
  /// open where the list was, so the map stays in view.
  bool _isSplit = false;

  /// That place is under the map.
  bool _isListBelow = false;

  /// The filters stand in the list's place. Where the list has no place of
  /// its own they open as a sheet instead.
  bool _areFiltersOpen = false;
  FilterSection? _filterSection;

  /// Keeps unsaved choices when the filters move with a change of size.
  final GlobalKey _filtersKey = GlobalKey();

  /// Size of the map itself, in logical pixels.
  Size _mapSize = Size.zero;

  /// Facility to center on once the map finishes creating — set when the user
  /// taps a Home Favorite before the map controller exists (first navigation).
  Facility? _pendingFacility;

  @override
  void initState() {
    super.initState();
    _facilityProvider = context.read<FacilityProvider>();
    _facilities = MapFacilities(
      repository: context.read<FacilityRepositoryBase>(),
      provider: _facilityProvider,
    );
    _searchController.addListener(_onSearchText);

    final zipService = ZipCodeService();
    _currentLatitude = zipService.latitude;
    _currentLongitude = zipService.longitude;
    _currentLocation = zipService.zipCode?.isNotEmpty == true
        ? zipService.zipCode!
        : ZipCodeService.currentLocationSentinel;
    _gpsMode = zipService.locationSearchEnabled;

    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleKeyboardMetrics();
      _loadFacilities();
      _refreshLocationPermission();
    });
    _isPanelOpen = true;
    // Settings → Accessibility: start on the list, the part of this tab a
    // screen reader can read.
    _openMapAsList = AccessibilitySettings().openMapAsList;
    _isFullyExpanded = _openMapAsList;
    _pinScale = AccessibilitySettings().pinScale;
    _searchFocusNode.addListener(_onSearchFocusChange);

    // AutomaticKeepAlive means initState runs once, so each of these must be
    // listened to or Map drifts from Settings, Profile, and the favorites.
    zipService.addListener(_onZipServiceChanged);
    _facilityProvider.addListener(_onFavoritesChanged);
    AccessibilitySettings().addListener(_onAccessibilityChanged);
    MapsAvailability.missing.addListener(_onMapsMissing);
  }

  /// Google refused the key after the map was up: the notice takes its place,
  /// and the list stops following a map that is no longer there.
  void _onMapsMissing() {
    if (!mounted || !MapsAvailability.isMissing) return;
    // The map widget disposes of the controller itself as it goes.
    _googleMapController = null;
    _isMapCreated = false;
    _visibleBounds = null;
    _rebuildList();
  }

  /// The pin size last drawn, to tell when it changes.
  double _pinScale = 1;

  void _onAccessibilityChanged() {
    if (!mounted) return;
    final settings = AccessibilitySettings();
    // The tab is built once, at launch: without this, turning "Open Map as a
    // list" on or off showed nothing until the app restarted.
    if (settings.openMapAsList != _openMapAsList) {
      _openMapAsList = settings.openMapAsList;
      if (!_showSingleFacility) {
        setState(() {
          _isPanelOpen = true;
          _isFullyExpanded = _openMapAsList;
          _raisedForRow = false;
        });
      }
    }
    final scale = settings.pinScale;
    if (scale == _pinScale) return;
    _pinScale = scale;
    _redrawMarkers();
  }

  /// Throws away every drawn pin and draws them again — for when how a pin
  /// looks has changed, not which pins there are.
  void _redrawMarkers() {
    _markerIconCache.clear();
    unawaited(_updateMarkers());
  }

  void _onZipServiceChanged() {
    final zipService = ZipCodeService();
    final newLabel = zipService.zipCode?.isNotEmpty == true
        ? zipService.zipCode!
        : ZipCodeService.currentLocationSentinel;
    final newLat = zipService.latitude;
    final newLng = zipService.longitude;
    final gpsMode = zipService.locationSearchEnabled;

    final coordsChanged =
        newLat != _currentLatitude || newLng != _currentLongitude;
    final labelChanged = newLabel != _currentLocation;
    final modeChanged = gpsMode != _gpsMode;
    if (!coordsChanged && !labelChanged && !modeChanged) return;

    if (!mounted) return;
    setState(() {
      _currentLocation = newLabel;
      _currentLatitude = newLat;
      _currentLongitude = newLng;
      _gpsMode = gpsMode;
    });

    if (coordsChanged) {
      _forgetFocus();
      unawaited(_loadFacilities());
      final controller = _googleMapController;
      if (controller != null) {
        unawaited(
          _moveCamera(
            controller,
            _showArea(
              LatLng(newLat, newLng),
              MapConstants.radiusFramingZoom,
            ),
          ),
        );
      }
    }
  }

  Future<void> _refreshLocationPermission() async {
    final granted = await LocationService.hasPermission();
    if (mounted && granted != _locationGranted) {
      setState(() => _locationGranted = granted);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (brightness != _lastBrightness) {
      final hadStyle = _lastBrightness != null;
      _lastBrightness = brightness;
      _loadMapStyle();
      // Pin names are drawn for the map style under them.
      if (hadStyle) _redrawMarkers();
    }
  }

  /// Moves the camera: a flight, or a cut for someone who has asked the OS to
  /// reduce motion.
  Future<void> _moveCamera(
    GoogleMapController controller,
    CameraUpdate update,
  ) =>
      AppMotion.reduced(context)
          ? controller.moveCamera(update)
          : controller.animateCamera(update);

  @override
  void didChangeMetrics() {
    _handleKeyboardMetrics();
  }

  void _handleKeyboardMetrics() {
    if (!mounted) return;

    final view = View.of(context);
    final keyboardInset = view.viewInsets.bottom / view.devicePixelRatio;
    final keyboardVisibleNow = keyboardInset > 0;

    if (keyboardVisibleNow) {
      _keyboardHideDebounce?.cancel();
      if (!_isKeyboardVisible) {
        setState(() {
          _isKeyboardVisible = true;
        });
      }
      return;
    }

    _keyboardHideDebounce?.cancel();
    _keyboardHideDebounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;

      final v = View.of(context);
      final inset = v.viewInsets.bottom / v.devicePixelRatio;
      final stillHidden = inset < 1;
      if (stillHidden && _isKeyboardVisible) {
        setState(() {
          _isKeyboardVisible = false;
        });
        // Android's back button hides the keyboard but leaves the field
        // focused, and a focused search pins the list at its default height
        // where it can't be raised or scrolled. Once the keyboard is gone,
        // the typing is over.
        if (_searchFocusNode.hasFocus) _searchFocusNode.unfocus();
      }
    });
  }

  void _onSearchFocusChange() {
    final closesCard = _searchFocusNode.hasFocus && _showSingleFacility;
    setState(() {
      if (_searchFocusNode.hasFocus) {
        if (_showSingleFacility) {
          _showSingleFacility = false;
          _selectedFacility = null;
        }
        if (!_isPanelOpen) {
          _isPanelOpen = true;
          _isFullyExpanded = false;
        }
      }
      _isSearchActive = _searchFocusNode.hasFocus;
    });
    if (closesCard) _releaseFocus();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _facilities.dispose();
    _searchController.dispose();
    _searchFocusNode.removeListener(_onSearchFocusChange);
    _searchFocusNode.dispose();
    _scrollController.dispose();
    _keyboardHideDebounce?.cancel();
    _searchDebounce?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    ZipCodeService().removeListener(_onZipServiceChanged);
    _facilityProvider.removeListener(_onFavoritesChanged);
    AccessibilitySettings().removeListener(_onAccessibilityChanged);
    MapsAvailability.missing.removeListener(_onMapsMissing);
    _disposeMapController();
    _markerUpdateDebounce?.cancel();
    _markerIconCache.clear();
    super.dispose();
  }

  @override
  void deactivate() {
    _disposeMapController();
    super.deactivate();
  }

  void _disposeMapController() {
    _googleMapController?.dispose();
    _googleMapController = null;
    _isMapCreated = false;
  }

  String? _mapStyle;

  Future<void> _loadMapStyle() async {
    final brightness = _lastBrightness ?? Brightness.light;
    final style = await MapStyleService.loadMapStyle(brightness: brightness);
    if (mounted) {
      setState(() => _mapStyle = style);
    }
  }

  Future<void> _onMapCreated(GoogleMapController controller) async {
    try {
      _googleMapController = controller;

      if (!_isMapCreated) {
        _isMapCreated = true;
        _currentZoom = await _googleMapController!.getZoomLevel();
      }

      if (mounted) {
        // The saved area can change between the first build and now.
        final start = _startingCamera;
        await controller.moveCamera(_showArea(start.target, start.zoom));
        // The map may never have moved, and then never reports coming to rest.
        unawaited(_syncListToViewport(mustContain: start.target));
        _updateMarkers();

        if (_pendingFacility != null) {
          final pending = _pendingFacility!;
          _pendingFacility = null;
          await _focusOn(
            pending.location,
            minZoom: MapConstants.markerZoom,
            sheetHeight: _singleCardSheetHeight(),
          );
        }
      }
    } catch (e, stackTrace) {
      // The map went away while it was being set up; there is nothing to fix.
      if (_googleMapController != controller) return;
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'MapPage._onMapCreated',
      );
    }
  }

  Future<void> _loadFacilities() async {
    final center = LatLng(_currentLatitude, _currentLongitude);
    final loading = _facilities.load(center);
    setState(() {
      _markers.clear();
      _listFacilities = [];
    });

    final result = await loading;
    if (!mounted) return;
    switch (result) {
      case FacilitiesResult.outdated:
        return;
      case FacilitiesResult.failed:
        _filterFacilities();
        // The list says what happened, so it has to be open.
        setState(() => _isPanelOpen = true);
      case FacilitiesResult.loaded:
        setState(() {
          _applyFavoriteFlags();
          _lastQueryCenter = center;
          _showSearchAreaButton = false;
          // The camera may still be on its way here. Until it settles and
          // reports its view, list everything that came back rather than
          // filtering against wherever the map was.
          final bounds = _visibleBounds;
          if (bounds != null && !bounds.contains(center)) {
            _visibleBounds = null;
          }
        });
        _filterFacilities();
        unawaited(_syncListToViewport(mustContain: center));
    }
  }

  Future<void> _onLocationChanged(
    String displayName,
    double? latitude,
    double? longitude, {
    double zoom = MapConstants.radiusFramingZoom,
  }) async {
    if (latitude == null || longitude == null) return;
    final isCurrent = displayName == ZipCodeService.currentLocationSentinel;

    _forgetFocus();
    setState(() {
      _currentLatitude = latitude;
      _currentLongitude = longitude;
      _currentLocation = displayName;
    });

    final zipService = ZipCodeService();
    if (isCurrent) {
      await zipService.setCurrentLocation(
        latitude: latitude,
        longitude: longitude,
        displayName: displayName,
      );
    } else {
      await zipService.setZipAndLocation(displayName, latitude, longitude);
    }

    await _refreshLocationPermission();
    await _loadFacilities();

    final controller = _googleMapController;
    if (controller != null && mounted) {
      await _moveCamera(
        controller,
        _showArea(LatLng(latitude, longitude), zoom),
      );
    }
  }

  /// GPS path for the my-location button in the resources search bar. Reuses
  /// the normal location-changed pipeline (persists to ZipCodeService, reloads,
  /// re-centers).
  Future<void> _useMyLocation() async {
    if (_isLocatingUser) return;
    setState(() => _isLocatingUser = true);

    final result = await LocationService.getCurrentLocation();
    if (!mounted) return;
    setState(() => _isLocatingUser = false);

    if (result.status == LocationStatus.granted) {
      await _onLocationChanged(
        ZipCodeService.currentLocationSentinel,
        result.latitude,
        result.longitude,
        zoom: MapConstants.myLocationZoom,
      );
      return;
    }

    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.status == LocationStatus.error
              ? l10n!.locationNotFound
              : l10n!.locationPermissionDenied,
        ),
        backgroundColor: AppColors.warning,
      ),
    );
  }

  /// Reveals the "Search this area" button once the map has been panned far
  /// enough from the last query center. We never auto-query on pan — the button
  /// is the explicit, quota-friendly trigger.
  void _maybeShowSearchAreaButton() {
    if (!mounted || _showSingleFacility) return;
    final center = _mapCenter;
    final last = _lastQueryCenter;
    if (center == null || last == null) return;

    const radiusMeters = MapConstants.defaultRadiusMiles * 1609.34;
    final thresholdMeters = (radiusMeters * 0.35).clamp(300.0, 40000.0);
    final drifted = MapGeometry.distanceMeters(last, center) > thresholdMeters;

    if (drifted != _showSearchAreaButton) {
      setState(() => _showSearchAreaButton = drifted);
    }
  }

  /// Re-queries around the current map center. Deliberately does not move the
  /// camera or touch ZipCodeService, so the user's saved location survives.
  Future<void> _searchThisArea() async {
    final center = _mapCenter;
    if (center == null || _isSearchingArea) return;

    _forgetFocus();
    setState(() {
      _isSearchingArea = true;
      _clearExpandedRow();
      _currentLatitude = center.latitude;
      _currentLongitude = center.longitude;
      _currentLocation = MapConstants.mapAreaSentinel;
    });

    await _loadFacilities();

    if (mounted) {
      setState(() => _isSearchingArea = false);
    }
  }

  // --- Keeping the list, the camera, and the selection in step -------------

  /// Runs whenever the camera comes to rest, whoever moved it.
  void _onCameraIdle() {
    _focusInFlight = false;
    unawaited(_redrawMarkersIfZoomChanged());
    _maybeShowSearchAreaButton();

    // The list is hidden behind the card; it re-syncs when the card closes.
    if (_showSingleFacility) return;
    // Beside or under the map an open place hides the list too.
    if (_isSplit && _openRow != null) return;

    if (_expandedFacilityId != null) {
      // The expanded row's own camera move ends here, and the list must not
      // reshuffle under the row the user just opened.
      if (_isCameraAtFocus()) return;
      // Anything else was the user moving the map: the row gives way.
      setState(_clearExpandedRow);
      _forgetFocus();
    }
    unawaited(_syncListToViewport());
  }

  /// Redraws the pins when the map has come to rest at a zoom other than the
  /// one they were drawn for. It asks the map rather than trusting the last
  /// `onCameraMove`: Android can finish a move begun before the tab was first
  /// shown without reporting any of it, and pins drawn for the old zoom stay
  /// grouped into a few far-apart count bubbles — a map that looks empty.
  Future<void> _redrawMarkersIfZoomChanged() async {
    final controller = _googleMapController;
    if (controller == null) return;
    try {
      final zoom = await controller.getZoomLevel();
      if (!mounted) return;
      _currentZoom = zoom;
      if ((_markersZoom - zoom).abs() > 0.1) unawaited(_updateMarkers());
    } catch (e, stackTrace) {
      if (_googleMapController != controller) return;
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'MapPage._redrawMarkersIfZoomChanged',
      );
    }
  }

  /// Reads the map's view and narrows the list to it. With [mustContain], it
  /// does nothing unless the view already shows that point — used after a
  /// load, when the camera may still be travelling to the new area.
  Future<void> _syncListToViewport({LatLng? mustContain}) async {
    final controller = _googleMapController;
    if (controller == null || !mounted) return;
    try {
      final bounds = await controller.getVisibleRegion();
      if (!mounted) return;
      // A map that hasn't been laid out yet reports an empty region.
      if (bounds.northeast == bounds.southwest) return;
      if (mustContain != null && !bounds.contains(mustContain)) return;
      _visibleBounds = bounds;
      _rebuildList();
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'MapPage._syncListToViewport',
      );
    }
  }

  /// Where the list counts "nearest" from. Rows say how far they are from the
  /// saved location, so it orders them while it is on screen; looking
  /// somewhere else, the middle of the map does.
  LatLng _listCenter(LatLngBounds bounds) {
    final origin = FacilityActionsService.distanceOrigin;
    return origin != null && bounds.contains(origin)
        ? origin
        : _mapCenter ?? MapGeometry.centerOf(bounds);
  }

  /// Recomputes the list from the filtered facilities and the map's view.
  void _rebuildList() {
    final bounds = _visibleBounds;
    final isGuest = context.read<GuestModeService>().isGuest;
    // A text search, or the Favorites filter, asks about the whole loaded
    // area, so those matches list even when they're off screen.
    final asksAboutWholeArea = _searchController.text.trim().isNotEmpty ||
        (_facilities.favoritesOnly && !isGuest);

    final next = FacilityFilterService.nearestFirst(
      _facilities.filtered,
      center: bounds == null ? null : _listCenter(bounds),
      within: asksAboutWholeArea ? null : bounds,
    );

    final reordered = next.length != _listFacilities.length ||
        Iterable<int>.generate(next.length)
            .any((i) => next[i].id != _listFacilities[i].id);
    setState(() => _listFacilities = next);
    // A list that changed under the user starts from its top.
    if (reordered && _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  /// The band of the map, top to bottom in logical pixels, left visible
  /// between the search chrome and a bottom sheet [sheetHeight] tall.
  ({double top, double bottom}) _visibleStrip(double sheetHeight) {
    final top = _chromeBottom();
    return (
      top: top,
      bottom: math.max(top + _minVisibleStrip, _mapSize.height - sheetHeight),
    );
  }

  /// Bottom edge of the search bar and filter chips, measured from the top of
  /// the map.
  double _chromeBottom() {
    if (_isSplit && !_isListBelow) return 0;
    final chrome = _chromeKey.currentContext?.findRenderObject();
    final map = context.findRenderObject();
    if (chrome is! RenderBox || map is! RenderBox || !chrome.hasSize) {
      return MapConstants.searchBarAreaHeight;
    }
    return chrome
        .localToGlobal(Offset(0, chrome.size.height), ancestor: map)
        .dy;
  }

  /// How much of the map the list covers; nothing, when it stands beside it.
  double _listPanelHeight() => _isSplit
      ? 0
      : FacilityListPanel.heightFor(
          MediaQuery.of(context),
          isPanelOpen: _isPanelOpen,
          isFullyExpanded: _isFullyExpanded,
          isSearchActive: _isSearchActive,
        );

  /// How much of the map the facility sheet covers at its default size.
  double _singleCardSheetHeight() => _isSplit
      ? 0
      : MediaQuery.of(context).size.height *
          MapConstants.singleCardDefaultHeightRatio;

  /// Where the camera must point, at [zoom], for [point] to sit in the middle
  /// of the strip a sheet [sheetHeight] tall leaves visible.
  LatLng _targetShowing(LatLng point, double zoom, double sheetHeight) {
    if (_mapSize.height <= 0) return point;
    final strip = _visibleStrip(sheetHeight);
    return MapGeometry.targetShowing(
      point,
      zoom: zoom,
      pixelsAboveCenter: _mapSize.height / 2 - (strip.top + strip.bottom) / 2,
    );
  }

  /// Points the camera at the area around [center]. Above the list the map is
  /// short, and the search bar and chips cover much of it, so the area is
  /// centered in what they leave.
  CameraUpdate _showArea(LatLng center, double zoom) =>
      CameraUpdate.newLatLngZoom(
        _isListBelow ? _targetShowing(center, zoom, 0) : center,
        zoom,
      );

  /// Gives [point] the camera's attention: centers it in the visible strip,
  /// zooming in to at least [minZoom], and remembers where the camera was so
  /// [_releaseFocus] can go back.
  Future<void> _focusOn(
    LatLng point, {
    required double minZoom,
    required double sheetHeight,
  }) async {
    final controller = _googleMapController;
    if (controller == null) return;

    try {
      // Moving between facilities keeps the original starting point.
      _cameraBeforeFocus ??= _camera;
      final zoom = math.max(_camera.zoom, minZoom);
      final focus = CameraPosition(
        target: _targetShowing(point, zoom, sheetHeight),
        zoom: zoom,
      );
      _focusCamera = focus;
      _focusInFlight = true;
      await _moveCamera(controller, CameraUpdate.newCameraPosition(focus));
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'MapPage._focusOn',
      );
    }
  }

  bool _isCameraAtFocus() {
    final focus = _focusCamera;
    if (focus == null) return false;
    if (_focusInFlight) return true;
    if ((focus.zoom - _camera.zoom).abs() > _focusToleranceZoom) return false;
    final tolerance = _focusTolerancePx *
        MapGeometry.metersPerPixel(_camera.target.latitude, _camera.zoom);
    return MapGeometry.distanceMeters(focus.target, _camera.target) <=
        tolerance;
  }

  /// Ends a facility's hold on the camera. If the camera is still where the
  /// focus left it, it returns to where it was beforehand; if the user has
  /// moved the map since, it stays where they put it.
  void _releaseFocus() {
    final before = _cameraBeforeFocus;
    final shouldRestore = before != null && _isCameraAtFocus();
    _forgetFocus();

    final controller = _googleMapController;
    if (shouldRestore && controller != null) {
      // The list re-syncs when this move comes to rest.
      unawaited(
        _moveCamera(controller, CameraUpdate.newCameraPosition(before)),
      );
    } else {
      unawaited(_syncListToViewport());
    }
  }

  /// Drops any remembered camera without moving the map — for when the map is
  /// about to go somewhere else entirely.
  void _forgetFocus() {
    _cameraBeforeFocus = null;
    _focusCamera = null;
    _focusInFlight = false;
  }

  /// Zooms until a tapped cluster's members stand apart, framed in the part
  /// of the map the list leaves visible. When the camera comes to rest the
  /// markers redraw and the list narrows to what is on screen: the cluster.
  Future<void> _onClusterTap(List<Facility> members) async {
    final controller = _googleMapController;
    final bounds = MapGeometry.boundsOf(members.map((f) => f.location));
    if (controller == null || bounds == null) return;

    final center = MapGeometry.centerOf(bounds);
    final sheetHeight = _listPanelHeight();
    final strip = _visibleStrip(sheetHeight);

    // Members at one address can't be separated by framing them; they need
    // the zoom at which their pins fan out.
    final sameAddress =
        MapGeometry.distanceMeters(bounds.southwest, bounds.northeast) < 1;
    var zoom = sameAddress
        ? MarkerManagementService.fanOutRevealZoom(center.latitude)
        : math.min(
            MapGeometry.zoomToFit(
              bounds,
              Size(
                math.max(1, _mapSize.width - 2 * _clusterFitPadding),
                math.max(
                  1,
                  strip.bottom - strip.top - 2 * _clusterFitPadding,
                ),
              ),
            ),
            _clusterFitMaxZoom,
          );
    // Always make visible progress, even when the members already fit.
    zoom = math.max(zoom, _currentZoom + 1);

    _forgetFocus();
    try {
      await _moveCamera(
        controller,
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: _targetShowing(center, zoom, sheetHeight),
            zoom: zoom,
          ),
        ),
      );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'MapPage._onClusterTap',
      );
    }
  }

  /// Favorites arrive after the facilities they belong to, and from a
  /// provider this page doesn't rebuild on. Fold the hearts in when they land;
  /// without this the Favorites filter could come up empty.
  void _onFavoritesChanged() {
    if (!mounted || _facilities.isLoading) return;
    if (_applyFavoriteFlags()) _filterFacilities();
  }

  /// Sets each loaded facility's heart from the provider's favorite ids.
  /// Returns whether anything changed.
  bool _applyFavoriteFlags() {
    final favoriteIds = _facilityProvider.favoriteIds;
    var changed = _facilities.applyFavorites();

    final selected = _selectedFacility;
    if (selected != null &&
        selected.isFavorite != favoriteIds.contains(selected.id)) {
      _selectedFacility = selected.copyWith(isFavorite: !selected.isFavorite);
      changed = true;
    }
    return changed;
  }

  /// Keeps the search text with the facilities it filters, however it came to
  /// change.
  void _onSearchText() => _facilities.searchText = _searchController.text;

  /// The text filters the loaded area at once. Once typing pauses, every
  /// covered state is searched too ([_searchCoveredStates]): the loaded area
  /// is only a few miles around the ZIP code, and people look up places
  /// outside it by name.
  void _onSearchChanged() {
    // The results belong where an open place or the filters are standing.
    if (_isSplit) _backToList();
    _filterFacilities();
    _searchDebounce?.cancel();
    final query = _searchController.text.trim();
    if (query.length < 2) return;
    _searchDebounce = Timer(
      MapConstants.searchDebounce,
      () => unawaited(_searchCoveredStates(query)),
    );
  }

  Future<void> _searchCoveredStates(String query) async {
    final center = _mapCenter ?? LatLng(_currentLatitude, _currentLongitude);
    final result = await _facilities.searchCoveredStates(query, center: center);
    if (!mounted) return;
    switch (result) {
      case FacilitiesResult.outdated:
        return;
      case FacilitiesResult.failed:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(_loadFailedMessage()),
            ),
          );
      case FacilitiesResult.loaded:
        _filterFacilities();
    }
  }

  void _filterFacilities() {
    _facilities.refilter(
      isGuest: context.read<GuestModeService>().isGuest,
      l10n: AppLocalizations.of(context),
    );
    _rebuildList();
    _updateMarkers();
  }

  Future<void> _updateMarkers() async {
    if (!mounted || _googleMapController == null) return;
    if (_isUpdatingMarkers) {
      // Run again once the current pass finishes, with the zoom of that
      // moment — not the one this request was made at.
      _markerUpdateQueued = true;
      return;
    }
    _markerUpdateDebounce?.cancel();

    _markerUpdateDebounce = Timer(const Duration(milliseconds: 100), () async {
      final controller = _googleMapController;
      if (!mounted || controller == null) return;
      _isUpdatingMarkers = true;

      try {
        final zoom = await controller.getZoomLevel();
        if (!mounted) return;
        setState(() {
          _currentZoom = zoom;
        });

        final newMarkers = await MarkerManagementService.createMarkersClustered(
          _facilities.filtered,
          MarkerStyle.of(context),
          zoom: zoom,
          showFacilityNames: _showFacilityNames,
          markerIconCache: _markerIconCache,
          onFacilityTap: _showFacilityDetails,
          onClusterTap: _onClusterTap,
        );

        if (mounted) {
          setState(() {
            _markersZoom = zoom;
            _markers
              ..clear()
              ..addAll(newMarkers);
          });
        }
      } catch (e, stackTrace) {
        // The map went away while it was being asked; nothing to draw on.
        if (_googleMapController != controller) return;
        ErrorReporter.instance.report(
          e,
          stackTrace,
          context: 'MapPage._updateMarkers',
        );
      } finally {
        _isUpdatingMarkers = false;
        if (_markerUpdateQueued) {
          _markerUpdateQueued = false;
          unawaited(_updateMarkers());
        }
      }
    });
  }

  void _onMapTap(LatLng position) {
    if (_showSingleFacility) {
      _dismissSingleFacilityAnimated(showPanel: false);
    } else if (_isPanelOpen && !_isSplit) {
      setState(() {
        _isPanelOpen = false;
        _isFullyExpanded = false;
      });
    }
  }

  /// Slides the single-facility card down, then clears it — the animated
  /// counterpart of [_dismissSingleFacilityView], used for user gestures
  /// (swipe-down handle, map tap, back) so the collapse is smooth.
  void _dismissSingleFacilityAnimated({bool showPanel = false}) {
    if (!_showSingleFacility || _cardDismissing) return;
    if (_isSplit) {
      // It gives its place back to the list; nothing slides away.
      _dismissSingleFacilityView();
      return;
    }
    setState(() => _cardDismissing = true);
    Future.delayed(AppMotion.of(context, MapConstants.animationDuration), () {
      if (!mounted) return;
      _dismissSingleFacilityView(showPanel: showPanel);
    });
  }

  void _dismissSingleFacilityView({bool showPanel = true}) {
    if (!_showSingleFacility) return;
    setState(() {
      _showSingleFacility = false;
      _cardDismissing = false;
      _singleCardExpanded = false;
      _selectedFacility = null;
      _isPanelOpen = showPanel;
      _isFullyExpanded = false;
    });
    _releaseFocus();
  }

  /// Clears whatever stands in the list's place.
  void _backToList() {
    if (_areFiltersOpen) setState(() => _areFiltersOpen = false);
    if (_showSingleFacility) {
      _dismissSingleFacilityView();
    } else if (_expandedFacilityId case final String id) {
      _toggleFacilityExpansion(id);
    }
  }

  Future<void> _showFacilityDetails(Facility facility) async {
    try {
      setState(() {
        _areFiltersOpen = false;
        _showSingleFacility = true;
        _cardDismissing = false;
        _singleCardExpanded = false;
        _selectedFacility = facility;
        _isPanelOpen = false;
        _isFullyExpanded = false;
        _clearExpandedRow();
      });

      context.read<RecentFacilitiesService>().addFacility(facility);

      await _focusOn(
        facility.location,
        minZoom: MapConstants.markerZoom,
        sheetHeight: _singleCardSheetHeight(),
      );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'MapPage._showFacilityDetails',
      );
    }
  }

  void showFacilityById(String facilityId) {
    final facility =
        _facilities.loaded.where((f) => f.id == facilityId).firstOrNull;
    if (facility != null) {
      _showFacilityDetails(facility);
    }
  }

  /// Home quick-actions pass a group ("Health Care", …), which expands to all
  /// of its chip keys; a single chip key is used as-is.
  void filterByCategory(String category) {
    final values = FacilityCategories.isGroup(category)
        ? FacilityCategories.valuesForGroup(category)
        : [category];
    final hadCard = _showSingleFacility;
    setState(() {
      _areFiltersOpen = false;
      _facilities.categories
        ..clear()
        ..addAll(values);
      _searchController.clear();
      _showSingleFacility = false;
      _selectedFacility = null;
      _clearExpandedRow();
      if (hadCard) _isPanelOpen = true;
    });
    _forgetFocus();
    _filterFacilities();
  }

  /// Puts the cursor in the search bar, with whatever was open put away.
  /// Called when the user taps the search bar on Home. An earlier search
  /// stays, selected, so typing replaces it.
  void startSearch() {
    _backToList();
    _searchController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _searchController.text.length,
    );
    _searchFocusNode.requestFocus();
  }

  /// Centers the map on [facility] and shows its detail card. Called when the
  /// user taps a facility in the Home Favorites list — works even when the
  /// facility isn't in the current region, since we pass the full object.
  void showFacility(Facility facility) {
    // If the map controller isn't ready yet (first navigation), defer the
    // camera move until `_onMapCreated`.
    if (_googleMapController == null) {
      _pendingFacility = facility;
    }
    _showFacilityDetails(facility);
  }

  /// Re-centers the map on the user's saved location (GPS / ZIP) and reloads
  /// facilities there. Called when the user taps the Home map cutout.
  Future<void> recenterOnUserLocation() async {
    final zipService = ZipCodeService();
    final lat = zipService.latitude;
    final lng = zipService.longitude;
    if (!mounted) return;
    _forgetFocus();
    setState(() {
      _currentLatitude = lat;
      _currentLongitude = lng;
      _currentLocation = zipService.zipCode?.isNotEmpty == true
          ? zipService.zipCode!
          : ZipCodeService.currentLocationSentinel;
      _areFiltersOpen = false;
      _showSingleFacility = false;
      _selectedFacility = null;
      _clearExpandedRow();
    });
    await _loadFacilities();
    final controller = _googleMapController;
    if (controller != null && mounted) {
      await _moveCamera(
        controller,
        _showArea(LatLng(lat, lng), MapConstants.radiusFramingZoom),
      );
    }
  }

  /// Undoes the innermost thing open on the map — the filters, the facility
  /// card, an
  /// expanded row, the raised list, or a search — and says whether there was
  /// one. Android's back button asks here before it leaves the tab.
  bool handleBack() {
    // Android hides the keyboard on its own first, which can leave the field
    // focused with nothing showing; drop that focus without spending a press.
    if (_searchFocusNode.hasFocus) _searchFocusNode.unfocus();

    switch (mapBackTarget(
      filtersOpen: _areFiltersOpen,
      cardOpen: _showSingleFacility,
      rowExpanded: _expandedFacilityId != null,
      hasSearchText: _searchController.text.isNotEmpty,
      panelFullyExpanded: _isFullyExpanded && !_isSplit,
    )) {
      case MapBackTarget.filters:
        setState(() => _areFiltersOpen = false);
      case MapBackTarget.facilityCard:
        _dismissSingleFacilityAnimated(showPanel: true);
      case MapBackTarget.expandedRow:
        _toggleFacilityExpansion(_expandedFacilityId!);
      case MapBackTarget.expandedPanel:
        setState(() => _isFullyExpanded = false);
      case MapBackTarget.searchText:
        _searchController.clear();
        _filterFacilities();
      case MapBackTarget.nothing:
        return false;
    }
    return true;
  }

  Widget _buildFilterBar() {
    final isGuest = context.read<GuestModeService>().isGuest;
    // At large text sizes, or in a short window, the chips would stack up and
    // crowd out the list.
    final hasRoom = MediaQuery.textScalerOf(context).scale(1) <= 1.3 &&
        MediaQuery.sizeOf(context).height >= tallWindowHeight;
    return FilterBar(
      wraps: _isSplit && !_isListBelow && hasRoom,
      selectedCategories: _facilities.categories,
      selectedPreferenceRequirements: _facilities.preferences,
      showFavoritesOnly: _facilities.favoritesOnly && !isGuest,
      showOpenNowOnly: _facilities.openNowOnly,
      isGuestMode: isGuest,
      onFavoritesTap: isGuest
          ? () => showSignInPromptDialog(context)
          : _toggleFavoritesFilter,
      onOpenNowTap: _toggleOpenNowFilter,
      onFiltersTap: _showFilterModal,
      onCategoryTap: () =>
          _showFilterModal(expandedSection: FilterSection.category),
      onPreferencesTap: () =>
          _showFilterModal(expandedSection: FilterSection.preferences),
    );
  }

  /// Floating "Search this area" pill, shown under the filter bar once the map
  /// has drifted from the last query center. Tapping re-queries around the new
  /// center (Yelp / Google Maps pattern).
  Widget _buildSearchAreaButton() {
    final visible = _showSearchAreaButton && !_showSingleFacility;
    final theme = Theme.of(context);
    final onPrimary = theme.colorScheme.onPrimary;
    return AnimatedSwitcher(
      duration: AppMotion.fast,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: !visible
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Center(
                child: OverMap(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: AppRadii.pillAll,
                      onTap: _isSearchingArea ? null : _searchThisArea,
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppSizes.minTouchTarget,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                          vertical: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: AppRadii.pillAll,
                          boxShadow: AppShadows.raised,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isSearchingArea)
                              SizedBox.square(
                                dimension: AppIconSize.sm,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: onPrimary,
                                ),
                              )
                            else
                              Icon(
                                Icons.refresh,
                                color: onPrimary,
                                size: AppIconSize.md,
                              ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              _isSearchingArea
                                  ? AppLocalizations.of(context)!.mapSearching
                                  : AppLocalizations.of(context)!
                                      .mapSearchThisArea,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  void _toggleFavoritesFilter() {
    _backToList();
    setState(() => _facilities.favoritesOnly = !_facilities.favoritesOnly);
    _filterFacilities();
  }

  void _toggleOpenNowFilter() {
    _backToList();
    setState(() => _facilities.openNowOnly = !_facilities.openNowOnly);
    _filterFacilities();
  }

  Future<void> _showFilterModal({FilterSection? expandedSection}) async {
    if (_isSplit) {
      _searchFocusNode.unfocus();
      setState(() {
        _areFiltersOpen = true;
        _filterSection = expandedSection;
      });
      return;
    }
    final selection = await showModalBottomSheet<FilterSelection>(
      context: context,
      anchorPoint: FoldAnchor.controls.resolvePoint(context),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) =>
          _buildFilters(sheetContext, expandedSection: expandedSection),
    );
    if (selection != null && mounted) _applyFilters(selection);
  }

  /// The filters, as a sheet or, with [onDone], in the list's place.
  Widget _buildFilters(
    BuildContext promptContext, {
    Key? key,
    FilterSection? expandedSection,
    ValueChanged<FilterSelection?>? onDone,
  }) {
    final isGuest = context.read<GuestModeService>().isGuest;
    return FilterModal(
      key: key,
      selectedCategories: _facilities.categories,
      availableCategories: FacilityCategories.serviceTagKeys,
      selectedPreferenceRequirements: _facilities.preferences,
      showFavoritesOnly: _facilities.favoritesOnly,
      showOpenNowOnly: _facilities.openNowOnly,
      expandedSection: expandedSection,
      isGuest: isGuest,
      onLockedTap: () => showSignInPromptDialog(promptContext),
      resultCount: (selection) => _facilities
          .matching(
            categories: selection.categories,
            preferences: selection.preferenceRequirements,
            favoritesOnly: selection.showFavoritesOnly,
            openNowOnly: selection.showOpenNowOnly,
            isGuest: isGuest,
            l10n: AppLocalizations.of(context),
          )
          .length,
      onDone: onDone,
    );
  }

  Widget _buildFiltersInPlace() => _buildFilters(
        context,
        key: _filtersKey,
        expandedSection: _filterSection,
        onDone: (selection) {
          if (selection != null) {
            _applyFilters(selection);
          } else {
            setState(() => _areFiltersOpen = false);
          }
        },
      );

  void _applyFilters(FilterSelection selection) {
    final hadCard = _showSingleFacility;
    setState(() {
      _areFiltersOpen = false;
      if (_showSingleFacility) {
        _showSingleFacility = false;
        _selectedFacility = null;
        _isPanelOpen = true;
        _isFullyExpanded = false;
      }

      _facilities.categories
        ..clear()
        ..addAll(selection.categories);
      _facilities.preferences = selection.preferenceRequirements;
      _facilities.favoritesOnly = selection.showFavoritesOnly;
      _facilities.openNowOnly = selection.showOpenNowOnly;
    });
    if (hadCard) {
      _releaseFocus();
    } else if (_isSplit) {
      _backToList();
    }
    _filterFacilities();
  }

  /// Empty-state "request a facility" entry point. Requests are attributed to
  /// a user (RLS), so guests get the sign-in prompt.
  void _onRequestFacility() {
    if (context.read<GuestModeService>().isGuest) {
      showSignInPromptDialog(context);
      return;
    }
    showFacilityRequestDialog(context);
  }

  /// "View more details": a page of its own over the tabs, so back returns to
  /// the map just as it was.
  void _openDetails(Facility facility) => unawaited(
        context.push(AppRoutes.place(facility.id), extra: facility),
      );

  String? _expandedFacilityId;

  /// Closes the open row, and lowers the list if the row had raised it. Call
  /// inside [setState].
  void _clearExpandedRow() {
    _expandedFacilityId = null;
    if (!_raisedForRow) return;
    _raisedForRow = false;
    _isFullyExpanded = false;
    // Only a raised list scrolls, so a lowered one starts from its top.
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _toggleFacilityExpansion(String facilityId) {
    final isOpening = _expandedFacilityId != facilityId;
    // Picking a result ends the typing, and a focused search would hold the
    // list at its default height.
    if (isOpening) _searchFocusNode.unfocus();
    setState(() {
      if (!isOpening) {
        _clearExpandedRow();
        return;
      }
      _expandedFacilityId = facilityId;
      _isSearchActive = false;
      // At its default height the list has no room for "Before you go". Beside
      // the map it always does.
      if (!_isSplit) {
        _raisedForRow = !_isFullyExpanded;
        _isPanelOpen = true;
        _isFullyExpanded = true;
      }
    });

    if (!isOpening) {
      // Back to the view the user had before opening the row.
      _releaseFocus();
      return;
    }

    // A search result can be from beyond the loaded area.
    final facility =
        _facilities.pool.where((f) => f.id == facilityId).firstOrNull;
    if (facility != null) {
      context.read<RecentFacilitiesService>().addFacility(facility);
      unawaited(
        _focusOn(
          facility.location,
          minZoom: MapConstants.listExpandZoom,
          sheetHeight: _listPanelHeight(),
        ),
      );
    }
  }

  /// [_onFavoritesChanged] carries the change into this page's lists.
  void _toggleFavorite(String facilityId) =>
      FacilityActionsService.toggleFavorite(context, facilityId);

  Future<void> _launchUrl(String url) async {
    await UrlLauncherService.launchUrlString(url, context);
  }

  String _loadFailedMessage() {
    final l10n = AppLocalizations.of(context)!;
    return SearchLimitException.messageFor(
      _facilities.lastError,
      l10n,
      otherwise: l10n.mapLoadFailed,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    // Rebuild on sign-in and sign-out: the locked chips depend on it.
    context.watch<GuestModeService>();

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final fold = FoldGeometry.of(context).division;
          final placement = ListPlacement.forWindow(MediaQuery.sizeOf(context));
          _isListBelow = fold == null
              ? placement == ListPlacement.belowMap
              : fold.axis == Axis.horizontal;
          _isSplit = fold != null || placement != ListPlacement.overMap;
          final paneWidth = !_isSplit || _isListBelow
              ? 0.0
              : fold?.bounds.left ??
                  math.min(_sidePaneWidth, constraints.maxWidth / 2);
          final mapHeight = _isListBelow
              ? fold?.bounds.top ??
                  constraints.maxHeight * MapConstants.mapAboveListHeightRatio
              : constraints.maxHeight;
          _mapSize = Size(constraints.maxWidth - paneWidth, mapHeight);
          return Stack(
            children: [
              // First in both layouts, so the map itself survives a change of
              // width.
              Positioned(
                top: 0,
                left: paneWidth,
                right: 0,
                height: mapHeight,
                child: _buildMap(),
              ),
              if (_isSplit && !_isListBelow) ...[
                Positioned(
                  top: 0,
                  left: paneWidth,
                  right: 0,
                  child: SafeArea(child: _buildSearchAreaButton()),
                ),
                Positioned(
                  top: 0,
                  bottom: 0,
                  left: 0,
                  width: paneWidth,
                  child: _buildPane(
                    header: [
                      const SizedBox(height: AppSpacing.xs),
                      _buildSearchBar(),
                      const SizedBox(height: AppSpacing.xs),
                      _buildFilterBar(),
                    ],
                  ),
                ),
              ] else ...[
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Column(
                      key: _chromeKey,
                      children: [
                        OverMap(child: _buildSearchBar()),
                        const SizedBox(height: AppSpacing.xs),
                        OverMap(child: _buildFilterBar()),
                        _buildSearchAreaButton(),
                      ],
                    ),
                  ),
                ),
                if (_isListBelow)
                  Positioned(
                    top: mapHeight,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    // Nothing to read or tap on the fold itself.
                    child: Padding(
                      padding: EdgeInsets.only(top: fold?.bounds.height ?? 0),
                      child: _buildPane(header: const []),
                    ),
                  )
                else
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: OverMap(
                      // Opened beside the list, before the window narrowed.
                      child: _areFiltersOpen
                          ? SizedBox(
                              height: constraints.maxHeight *
                                  FilterConstants.modalHeightRatio,
                              child: ClipRRect(
                                borderRadius: AppRadii.sheetTop,
                                child: _buildFiltersInPlace(),
                              ),
                            )
                          : _isKeyboardVisible
                              ? const SizedBox.shrink()
                              : _showSingleFacility
                                  ? _buildSingleFacilityCard()
                                  : _buildList(),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildMap() {
    if (MapsAvailability.isMissing) {
      final l10n = AppLocalizations.of(context)!;
      return ColoredBox(
        color: Theme.of(context).cardTheme.color ??
            Theme.of(context).colorScheme.surface,
        // Clear of the search bar and the list where they overlap the map.
        child: Align(
          alignment: _isSplit ? Alignment.center : const Alignment(0, -0.2),
          child: SingleChildScrollView(
            child: EmptyState(
              icon: Icons.map_outlined,
              title: l10n.mapUnavailable,
              message: l10n.mapUnavailableDetail,
            ),
          ),
        ),
      );
    }
    // A dialog or sheet is open over the page, map included.
    final isCovered = !(ModalRoute.isCurrentOf(context) ?? true);
    return Stack(
      children: [
        RepaintBoundary(
          child: GoogleMap(
            onMapCreated: _onMapCreated,
            style: _mapStyle,
            initialCameraPosition: _startingCamera,
            markers: _markers,
            onCameraMove: (CameraPosition position) {
              _camera = position;
              _currentZoom = position.zoom;
              _mapCenter = position.target;
            },
            onCameraIdle: _onCameraIdle,
            onTap: _onMapTap,
            myLocationEnabled: _locationGranted && _gpsMode,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            // The page has nothing else to scroll, so the wheel zooms.
            webGestureHandling: WebGestureHandling.greedy,
          ),
        ),
        if (isCovered) const OverMap.shield(),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: SearchPill(
        child: FacilitySearch(
          controller: _searchController,
          focusNode: _searchFocusNode,
          onChanged: _onSearchChanged,
          onClear: _onSearchChanged,
          onUseMyLocation: _useMyLocation,
          isLocatingUser: _isLocatingUser,
        ),
      ),
    );
  }

  Widget _buildList() {
    return FacilityListPanel(
      isSidePane: _isSplit,
      facilities: _listFacilities,
      totalMatches: _facilities.filtered.length,
      isShowingSearchResults: _searchController.text.trim().isNotEmpty,
      scrollController: _scrollController,
      isLoading: _facilities.isLoading,
      loadFailedMessage: _facilities.loadFailed ? _loadFailedMessage() : null,
      onRetry: _loadFacilities,
      isPanelOpen: _isSplit || _isPanelOpen,
      isFullyExpanded: _isSplit || _isFullyExpanded,
      isSearchActive: _isSearchActive,
      expandedFacilityId: _isSplit ? null : _expandedFacilityId,
      onToggleFacilityExpansion: _toggleFacilityExpansion,
      onToggleFavorite: _toggleFavorite,
      onLaunchUrl: _launchUrl,
      buildCategoryIcon: FacilityCategoryIcons.buildCategoryIcon,
      onRequestFacility: _onRequestFacility,
      onViewDetails: _openDetails,
      origin: FacilityActionsService.distanceOrigin,
      preferences: _facilities.preferences,
      onPanelStateChange: _isSplit
          ? null
          : (isPanelOpen, isFullyExpanded) {
              setState(() {
                _isPanelOpen = isPanelOpen;
                _isFullyExpanded = isFullyExpanded;
                _raisedForRow = false;
              });
            },
    );
  }

  /// Width of the list beside the map.
  static const double _sidePaneWidth = 400;

  /// The place whose row was tapped, or null. One the filters or a search
  /// have since left out counts as closed.
  Facility? get _openRow {
    final id = _expandedFacilityId;
    if (id == null) return null;
    return _facilities.filtered.where((f) => f.id == id).firstOrNull;
  }

  /// The list in a place of its own, under [header]. The filters, or an open
  /// place, take the whole of it until they are closed; the list waits
  /// beneath, still scrolled to where it was.
  Widget _buildPane({required List<Widget> header}) {
    final facility = _showSingleFacility ? _selectedFacility : _openRow;
    final inFront = _areFiltersOpen
        ? _buildFiltersInPlace()
        : facility == null
            ? null
            : _buildPlaceInPane(facility);
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: !_isListBelow,
        right: false,
        bottom: false,
        child: Stack(
          children: [
            Offstage(
              offstage: inFront != null,
              child: ExcludeFocus(
                excluding: inFront != null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [...header, Expanded(child: _buildList())],
                ),
              ),
            ),
            if (inFront != null)
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: ContentWidth.reading),
                  child: inFront,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// A place with the pane to itself has room for everything about it, so it
  /// needs no page of its own.
  Widget _buildPlaceInPane(Facility facility) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _backToList,
              icon: const Icon(Icons.arrow_back),
              label: Text(AppLocalizations.of(context)!.mapBackToList),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: ClipRRect(
                borderRadius: AppRadii.sheetTop,
                child: _buildFacilityCard(
                  facility,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.sheetTop,
                  ),
                  details: Builder(
                    builder: (context) => FacilityDetails(
                      facility: facility,
                      onRate: () =>
                          FacilityActionsService.rate(context, facility),
                      onSubmitCorrection: () =>
                          FacilityActionsService.correct(context, facility),
                      manageLink:
                          FacilityActionsService.manageLink(context, facility),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );

  /// The sheet a tapped pin opens: the same surface and the same card as a
  /// row of the list, full width, sliding up from the bottom edge.
  Widget _buildSingleFacilityCard() {
    if (_selectedFacility == null) return const SizedBox.shrink();

    final screenHeight = MediaQuery.of(context).size.height;
    final topPadding = MediaQuery.of(context).padding.top;
    // Expanded, it stops below the search + filter bars so it never overlaps
    // that chrome.
    final expandedHeight = screenHeight -
        MapConstants.searchBarAreaHeight -
        topPadding -
        kToolbarHeight -
        MapConstants.panelBottomOffset;
    final cardHeight = _singleCardExpanded
        ? expandedHeight
        : screenHeight * MapConstants.singleCardDefaultHeightRatio;
    final duration = AppMotion.of(context, MapConstants.animationDuration);
    // The card's scroll view wins the gesture arena while scrolling, so the
    // handle bar is the always-available drag target.
    return AnimatedSlide(
      offset: _cardDismissing ? const Offset(0, 1.2) : Offset.zero,
      duration: duration,
      curve: MapConstants.animationCurve,
      child: GestureDetector(
        onVerticalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity > MapConstants.minFlickVelocity) {
            if (_singleCardExpanded) {
              setState(() => _singleCardExpanded = false);
            } else {
              _dismissSingleFacilityAnimated(showPanel: false);
            }
          } else if (velocity < -MapConstants.minFlickVelocity) {
            if (!_singleCardExpanded) {
              setState(() => _singleCardExpanded = true);
            }
          }
        },
        child: AnimatedContainer(
          duration: duration,
          curve: MapConstants.animationCurve,
          height: cardHeight,
          decoration: const BoxDecoration(
            borderRadius: AppRadii.sheetTop,
            boxShadow: AppShadows.sheet,
          ),
          child: ClipRRect(
            borderRadius: AppRadii.sheetTop,
            child: _buildFacilityCard(
              _selectedFacility!,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadii.sheetTop,
              ),
              showDragHandle: true,
            ),
          ),
        ),
      ),
    );
  }

  /// A tapped pin's facility, open, and filling the space it is given.
  Widget _buildFacilityCard(
    Facility facility, {
    required ShapeBorder shape,
    bool showDragHandle = false,
    Widget? details,
  }) =>
      FacilityCard(
        facility: facility,
        isExpanded: true,
        onToggleExpand: () {},
        onToggleFavorite: () => _toggleFavorite(facility.id),
        onLaunchUrl: _launchUrl,
        buildCategoryIcon: FacilityCategoryIcons.buildCategoryIcon,
        showExpandButton: false,
        onViewDetails: () => _openDetails(facility),
        details: details,
        origin: FacilityActionsService.distanceOrigin,
        unconfirmed: FacilityFilterService.unconfirmed(
          facility,
          _facilities.preferences,
        ),
        margin: EdgeInsets.zero,
        shape: shape,
        showDragHandle: showDragHandle,
      );
}

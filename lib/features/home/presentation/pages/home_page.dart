import 'dart:async';
import 'dart:math' as math;

import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/maps_availability.dart';
import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/utils/window_size.dart';
import 'package:beacon_app/core/widgets/beacon_logo.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/core/widgets/native_sign_in_buttons.dart';
import 'package:beacon_app/core/widgets/over_map.dart';
import 'package:beacon_app/features/map/constants/facility_categories.dart';
import 'package:beacon_app/features/map/constants/map_constants.dart';
import 'package:beacon_app/features/map/data/facility_repository.dart';
import 'package:beacon_app/features/map/data/search_limit_exception.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:beacon_app/features/map/presentation/services/location_service.dart';
import 'package:beacon_app/features/map/presentation/services/map_style_service.dart';
import 'package:beacon_app/features/map/presentation/widgets/markers/marker_icon_factory.dart';
import 'package:beacon_app/features/map/presentation/widgets/search/search_pill.dart';
import 'package:beacon_app/features/map/utils/facility_formatting.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  final void Function(int, Facility?, {String? categoryFilter})?
      onNavigateToMap;

  /// Opens the Map ready to type a search.
  final VoidCallback? onSearch;

  const HomePage({super.key, this.onNavigateToMap, this.onSearch});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with AutomaticKeepAliveClientMixin<HomePage> {
  late final FacilityRepositoryBase _facilityRepository;
  LatLng _currentLocation =
      const LatLng(MapConstants.defaultLatitude, MapConstants.defaultLongitude);
  GoogleMapController? _mapController;
  String? _mapStyle;
  Set<Marker> _markers = {};
  Brightness? _lastBrightness;
  bool _locationGranted = false;

  /// See MapPageState: the blue dot needs both OS permission and the user
  /// having chosen GPS over a ZIP.
  bool _gpsMode = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _facilityRepository = context.read<FacilityRepositoryBase>();
    final zipService = ZipCodeService();
    _gpsMode = zipService.locationSearchEnabled;
    // This page stays alive in the IndexedStack, so initState runs once;
    // without listening, the map cutout kept showing the old location after
    // the user changed it in Settings.
    zipService.addListener(_onZipServiceChanged);
    MapsAvailability.missing.addListener(_onMapsMissing);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
      _refreshLocationPermission();
    });
  }

  /// Google refused the key after the preview was drawn.
  void _onMapsMissing() {
    if (!mounted || !MapsAvailability.isMissing) return;
    // The map widget disposes of the controller itself as it goes.
    setState(() => _mapController = null);
  }

  void _onZipServiceChanged() {
    if (!mounted) return;
    final zipService = ZipCodeService();
    final moved = zipService.latitude != _currentLocation.latitude ||
        zipService.longitude != _currentLocation.longitude;
    final gpsMode = zipService.locationSearchEnabled;
    if (gpsMode != _gpsMode) setState(() => _gpsMode = gpsMode);
    if (moved) {
      unawaited(_loadData());
      unawaited(_refreshLocationPermission());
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
      _lastBrightness = brightness;
      _loadMapStyle();
    }
  }

  @override
  void dispose() {
    ZipCodeService().removeListener(_onZipServiceChanged);
    MapsAvailability.missing.removeListener(_onMapsMissing);
    _mapController?.dispose();
    _mapController = null;
    super.dispose();
  }

  /// Counts loads, so an answer for a location already left is dropped.
  int _loadRequest = 0;

  Future<void> _loadData() async {
    if (!mounted) return;
    final request = ++_loadRequest;

    final facilityProvider = context.read<FacilityProvider>();

    try {
      facilityProvider.setLoading(true);

      final zipService = ZipCodeService();
      final double latitude = zipService.latitude;
      final double longitude = zipService.longitude;

      final facilities = await _facilityRepository
          .loadFacilitiesWithDistance(
            latitude: latitude,
            longitude: longitude,
            radiusMiles: MapConstants.defaultRadiusMiles,
          )
          .timeout(MapConstants.facilityQueryTimeout);

      if (!mounted || request != _loadRequest) return;

      final newLocation = LatLng(latitude, longitude);

      facilityProvider.setFacilities(facilities);

      // The marker factory yields inside this loop, so `mounted` must be
      // re-checked before the trailing setState, and the screen's style is
      // read once, here, rather than from a context that may be gone.
      final style = MarkerStyle.of(context);
      final markers = <Marker>{};
      for (final facility in facilities) {
        if (facility.location.latitude == 0.0 &&
            facility.location.longitude == 0.0) {
          continue;
        }
        final icon = await MarkerUtils.createFacilityMarker(
          '',
          facility.isFavorite,
          facility.primaryCategory,
          style,
          showName: false,
        );
        markers.add(
          Marker(
            markerId: MarkerId(facility.id),
            position: facility.location,
            icon: icon,
          ),
        );
      }
      if (!mounted || request != _loadRequest) return;
      setState(() {
        _markers = markers;
        _currentLocation = newLocation;
      });

      await Future<void>.delayed(const Duration(milliseconds: 300));
      // Re-checked after the delay, not before: the user can leave the tab
      // while it's pending, disposing the controller mid-flight.
      if (!mounted || _mapController == null) return;

      try {
        await _recenterPreview(_mapController!);
      } catch (e, stackTrace) {
        // A dispose mid-flight throws here; that race is expected, so only
        // report if the widget is somehow still alive.
        if (!mounted) return;
        ErrorReporter.instance.report(
          e,
          stackTrace,
          context: 'HomePage.cameraAnimate',
        );
      }
    } catch (e, stackTrace) {
      ErrorReporter.instance
          .report(e, stackTrace, context: 'HomePage._loadData');
      if (mounted && request == _loadRequest) {
        final l10n = AppLocalizations.of(context)!;
        facilityProvider.setLoading(false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SearchLimitException.messageFor(
                e,
                l10n,
                otherwise: l10n.mapLoadFailed,
              ),
            ),
            action: SnackBarAction(label: l10n.mapRetry, onPressed: _loadData),
            // It shows over every tab, so it goes by itself; the Map keeps
            // its own Retry.
            persist: false,
          ),
        );
      }
    }
  }

  /// Points the preview at the saved location: a flight, or a cut for someone
  /// who has asked the OS to reduce motion.
  Future<void> _recenterPreview(GoogleMapController controller) {
    final update = CameraUpdate.newLatLngZoom(
      _currentLocation,
      MapConstants.homeCutoutZoom,
    );
    return AppMotion.reduced(context)
        ? controller.moveCamera(update)
        : controller.animateCamera(update);
  }

  Future<void> _loadMapStyle() async {
    final brightness = _lastBrightness ?? Brightness.light;
    final style = await MapStyleService.loadMapStyle(brightness: brightness);
    if (mounted) {
      setState(() => _mapStyle = style);
    }
  }

  Future<void> _onMapCreated(GoogleMapController controller) async {
    final facilityProvider = context.read<FacilityProvider>();

    _mapController = controller;
    if (!mounted) return;

    if (facilityProvider.facilities.isEmpty) {
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    if (_currentLocation.latitude != MapConstants.defaultLatitude) {
      try {
        await _recenterPreview(controller);
      } catch (e, stackTrace) {
        if (!mounted || _mapController != controller) return;
        ErrorReporter.instance.report(
          e,
          stackTrace,
          context: 'HomePage._onMapCreated.animateCamera',
        );
      }
    }
  }

  void _navigateToMapPage() {
    if (widget.onNavigateToMap != null) {
      widget.onNavigateToMap!(1, null);
    }
  }

  void _navigateToFacility(Facility facility) {
    if (widget.onNavigateToMap != null) {
      widget.onNavigateToMap!(1, facility);
    }
  }

  void _navigateToMapWithCategory(String category) {
    if (widget.onNavigateToMap != null) {
      widget.onNavigateToMap!(1, null, categoryFilter: category);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context)!;
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final isGuest = context.watch<GuestModeService>().isGuest;
    final layout = _HomeLayout.of(context);
    // The preview's controller goes with the preview.
    if (layout != _HomeLayout.oneColumn) _mapController = null;
    final search = SearchPillButton(onTap: () => widget.onSearch?.call());

    Widget section(String title, Widget body) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            body,
          ],
        );
    final recents =
        section(l10n.homeRecentlyViewed, _buildRecentlyViewedSection());
    final favorites = section(
      l10n.homeFavorites,
      _buildFavoritesSection(l10n, isGuest: isGuest),
    );

    // The map cutout is only for a phone: a larger window has the lists to
    // show in its place, and the Map a tap away.
    final sections = switch (layout) {
      _HomeLayout.oneColumn => [
          search,
          const SizedBox(height: AppSpacing.md),
          _buildMapPreview(l10n),
          const SizedBox(height: AppSpacing.sm),
          _buildCategoryGrid(l10n, columns: 3),
          const SizedBox(height: AppSpacing.xl),
          recents,
          const SizedBox(height: AppSpacing.xl),
          favorites,
        ],
      _HomeLayout.listsAbreast => [
          search,
          const SizedBox(height: AppSpacing.lg),
          _buildCategoryGrid(l10n, columns: 3, minHeight: _tallTileMinHeight),
          const SizedBox(height: AppSpacing.xl),
          _abreast(recents, favorites),
        ],
      _HomeLayout.twoColumns => [
          _abreast(
            section(
              l10n.homeGreeting,
              Column(
                children: [
                  search,
                  const SizedBox(height: AppSpacing.lg),
                  _buildCategoryGrid(
                    l10n,
                    columns: 2,
                    minHeight: _tallTileMinHeight,
                  ),
                ],
              ),
            ),
            Column(
              children: [
                recents,
                const SizedBox(height: AppSpacing.xl),
                favorites,
              ],
            ),
          ),
        ],
    };

    return Scaffold(
      // One page-level scroll view avoids nested-scroll conflicts between
      // Recently Viewed and Favorites.
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageGutter),
        child: ContentWidth(
          maxWidth: layout == _HomeLayout.oneColumn
              ? ContentWidth.reading
              : ContentWidth.twoColumns,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: statusBarHeight +
                    (layout == _HomeLayout.oneColumn
                        ? AppSpacing.sm
                        : AppSpacing.xxl),
              ),
              const Center(
                child: BeaconLogo(height: AppSizes.logoCompact),
              ),
              SizedBox(
                height: layout == _HomeLayout.oneColumn
                    ? AppSpacing.lg
                    : AppSpacing.xxl,
              ),
              ...sections,
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  /// Two halves of a larger window, each starting at the top.
  Widget _abreast(Widget start, Widget end) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: start),
          const SizedBox(width: AppSpacing.xxl),
          Expanded(child: end),
        ],
      );

  /// Height of the map preview, and the least a quick-action tile stands: on
  /// a phone, and where there is room for a taller one.
  static const double _mapPreviewHeight = 104;
  static const double _tileMinHeight = 76;
  static const double _tallTileMinHeight = 104;

  /// The map as a button: a live preview with an "Open map" label, so it
  /// reads as something to tap and has a name for screen readers.
  Widget _buildMapPreview(AppLocalizations l10n) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: l10n.homeOpenMap,
      onTap: _navigateToMapPage,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _navigateToMapPage,
        child: Container(
          height: _mapPreviewHeight,
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            borderRadius: AppRadii.mdAll,
            boxShadow: AppShadows.card,
            border: switch (theme.colorScheme.cardOutline) {
              final side? => Border.fromBorderSide(side),
              null => null,
            },
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: MapsAvailability.isMissing
                      ? ColoredBox(
                          color: theme.cardTheme.color ??
                              theme.colorScheme.surface,
                        )
                      : RepaintBoundary(
                          child: GoogleMap(
                            onMapCreated: _onMapCreated,
                            style: _mapStyle,
                            initialCameraPosition: CameraPosition(
                              target: _currentLocation,
                              zoom: MapConstants.homeCutoutZoom,
                            ),
                            markers: _markers,
                            myLocationEnabled: _locationGranted && _gpsMode,
                            myLocationButtonEnabled: false,
                            zoomControlsEnabled: false,
                            mapToolbarEnabled: false,
                            compassEnabled: false,
                            minMaxZoomPreference:
                                const MinMaxZoomPreference(12, 18),
                          ),
                        ),
                ),
              ),
              const Positioned.fill(child: OverMap.shield()),
              PositionedDirectional(
                end: AppSpacing.md,
                bottom: AppSpacing.md,
                child: Container(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.md,
                    end: AppSpacing.lg,
                    top: AppSpacing.sm,
                    bottom: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color,
                    borderRadius: AppRadii.pillAll,
                    boxShadow: AppShadows.raised,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.map,
                        size: AppIconSize.md,
                        color: theme.colorScheme.secondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        l10n.homeOpenMap,
                        style: theme.textTheme.labelLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The six quick actions. Driven off the shared taxonomy so labels, icons,
  /// and the resulting map filter stay in sync with the markers.
  ///
  /// At most [columns] across at ordinary text sizes; fewer as the text grows,
  /// so a label gets the width it needs instead of breaking mid-word.
  Widget _buildCategoryGrid(
    AppLocalizations l10n, {
    required int columns,
    double minHeight = _tileMinHeight,
  }) {
    final brightness = Theme.of(context).brightness;
    final textScale = MediaQuery.textScalerOf(context).scale(100) / 100;
    final fitting = textScale < 1.25 ? 3 : (textScale < 1.8 ? 2 : 1);
    final across = math.min(columns, fitting);
    final actions = [
      for (final group in FacilityCategories.quickActionGroups)
        _QuickAction(
          icon: MarkerUtils.getIconForCategory(group),
          label: FacilityCategoryIcons.groupLabel(l10n, group),
          color: MarkerUtils.getColorForCategory(group, brightness: brightness),
          category: group,
        ),
    ];

    return Column(
      children: [
        for (var start = 0; start < actions.length; start += across) ...[
          if (start > 0) const SizedBox(height: AppSpacing.sm),
          // Tiles in a row share the height of the tallest label.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = start; i < start + across; i++) ...[
                  if (i > start) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: i < actions.length
                        ? _buildCategoryButton(actions[i], minHeight)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCategoryButton(_QuickAction action, double minHeight) {
    final theme = Theme.of(context);
    return Material(
      color: action.color.tint,
      borderRadius: AppRadii.mdAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _navigateToMapWithCategory(action.category),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // The color belongs to the icon; the words stay in the text
                // color, which is the one that's readable.
                Icon(action.icon, color: action.color, size: AppIconSize.lg),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  action.label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Icon + title + hint card shown when a Home list has nothing in it.
  Widget _buildEmptyStateRow({
    required IconData icon,
    required String title,
    required String hint,
  }) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: AppRadii.mdAll,
        border: _cardBorder(theme),
      ),
      child: Row(
        children: [
          Icon(icon, size: AppIconSize.lg, color: muted),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(color: muted),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  hint,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The hairline dark mode draws around a card in place of its shadow.
  BoxBorder? _cardBorder(ThemeData theme) =>
      switch (theme.colorScheme.cardOutline) {
        final side? => Border.fromBorderSide(side),
        null => null,
      };

  /// Rounded, shadowed container for the populated Home lists. The
  /// transparent Material lets ListTile ink paint above the background.
  Widget _buildListCard({required Widget child, double? maxHeight}) {
    final theme = Theme.of(context);
    return Container(
      constraints:
          maxHeight == null ? null : BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: AppRadii.mdAll,
        boxShadow: AppShadows.card,
        border: _cardBorder(theme),
      ),
      child: ClipRRect(
        borderRadius: AppRadii.mdAll,
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }

  /// "Recently Viewed Facilities". Height is bounded so this never pushes the
  /// Favorites section off-screen.
  Widget _buildRecentlyViewedSection() {
    return Consumer<RecentFacilitiesService>(
      builder: (context, service, _) {
        final recent = service.recentFacilities;
        if (recent.isEmpty) {
          final l10n = AppLocalizations.of(context)!;
          return _buildEmptyStateRow(
            icon: Icons.history,
            title: l10n.homeNoRecentlyViewed,
            hint: l10n.homeNoRecentlyViewedHint,
          );
        }

        // Rows render inline so the whole page scrolls as one unit.
        return _buildListCard(
          child: Column(
            children: [
              for (var i = 0; i < recent.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _buildFacilityRow(
                  recent[i],
                  onTap: () => _openRecentFacility(recent[i]),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// One row of the Recently viewed and Favorites lists: the name and the
  /// address, a line each, as in the Map's list; the card shows it in full.
  Widget _buildFacilityRow(Facility facility, {required VoidCallback onTap}) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.only(
        start: AppSpacing.md,
        end: AppSpacing.sm,
      ),
      leading: FacilityCategoryIcons.buildCategoryIcon(
        facility.primaryCategory,
      ),
      title: Text(
        facility.name,
        style: theme.textTheme.titleSmall,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        facility.address,
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(Icons.chevron_right, size: AppIconSize.md, color: muted),
      onTap: onTap,
    );
  }

  /// Opens a recently viewed facility's card on the Map, as Favorites do;
  /// feedback is given from the card. The device keeps only a short record
  /// of each (name, address, location), so the full one is found first —
  /// among what the Map has loaded, else from the database. Offline, the
  /// short record still opens, with its name and directions.
  Future<void> _openRecentFacility(Facility recent) async {
    var full = context.read<FacilityProvider>().getFacilityById(recent.id);
    try {
      full ??= await _facilityRepository.getFacilityById(recent.id);
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'HomePage._openRecentFacility',
      );
    }
    if (!mounted) return;
    _navigateToFacility(full ?? recent);
  }

  Widget _buildFavoritesSection(AppLocalizations l10n,
      {required bool isGuest}) {
    if (isGuest) {
      final theme = Theme.of(context);
      final muted = theme.colorScheme.onSurfaceVariant;
      return Center(
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: theme.cardTheme.color,
              borderRadius: AppRadii.mdAll,
              border: _cardBorder(theme),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: AppIconSize.xxl, color: muted),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.homeFavoritesSignInTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.homeFavoritesSignInHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
                const SizedBox(height: AppSpacing.md),
                Builder(
                  builder: (innerContext) => NativeSignInButtons(
                    onFailure: (msg) {
                      if (!innerContext.mounted) return;
                      ScaffoldMessenger.of(innerContext).showSnackBar(
                        SnackBar(content: Text(msg)),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Consumer<FacilityProvider>(
      builder: (context, facilityProvider, child) {
        if (facilityProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final favoriteFacilities = facilityProvider.favoriteFacilities;

        if (favoriteFacilities.isEmpty && facilityProvider.favoritesFailed) {
          return _buildEmptyStateRow(
            icon: Icons.cloud_off_outlined,
            title: l10n.homeFavoritesLoadFailed,
            hint: SearchLimitException.messageFor(
              facilityProvider.favoritesError,
              l10n,
              otherwise: l10n.commonCheckConnection,
            ),
          );
        }

        if (favoriteFacilities.isEmpty) {
          // Kept short: available height shrinks a lot when Recently Viewed
          // is populated above.
          return _buildEmptyStateRow(
            icon: Icons.favorite_border,
            title: l10n.homeNoFavorites,
            hint: l10n.homeNoFavoritesHint,
          );
        }

        // Cap the height so favorites scroll internally past ~4 items
        // instead of pushing the rest of the page down indefinitely.
        return _buildListCard(
          maxHeight: 280,
          child: ListView.separated(
            shrinkWrap: true,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: favoriteFacilities.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) => _buildFacilityRow(
              favoriteFacilities[i],
              onTap: () => _navigateToFacility(favoriteFacilities[i]),
            ),
          ),
        );
      },
    );
  }
}

/// How Home uses the window.
enum _HomeLayout {
  /// A phone, or an open iPhone Duo held upright.
  oneColumn,

  /// A tablet held upright: the two lists share the width.
  listsAbreast,

  /// A computer, or anything on its side: finding on the left, returning on
  /// the right.
  twoColumns;

  static _HomeLayout of(BuildContext context) {
    // Large text needs the whole width.
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) return oneColumn;
    if (isWideWindow(context)) return twoColumns;
    return MediaQuery.sizeOf(context).width >= twoColumnWidth
        ? listsAbreast
        : oneColumn;
  }
}

class _QuickAction {
  final IconData icon;
  final String label;
  final Color color;
  final String category;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.category,
  });
}

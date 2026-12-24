import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/utils/window_size.dart';
import 'package:beacon_app/core/widgets/coverage_notice.dart';
import 'package:beacon_app/core/widgets/drag_handle.dart';
import 'package:beacon_app/features/map/constants/filter_constants.dart';
import 'package:beacon_app/features/map/constants/map_constants.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/services/facility_filter_service.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_card.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter/gestures.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

class FacilityListPanel extends StatelessWidget {
  /// The facilities to list: the ones on screen, nearest first.
  final List<Facility> facilities;

  /// How many facilities match the current filters across the whole loaded
  /// area. When this is above zero but [facilities] is empty, the matches are
  /// simply off screen, and the panel says so instead of "no facilities".
  final int totalMatches;
  final ScrollController scrollController;
  final bool isLoading;

  /// Why the area's facilities couldn't be loaded, or null. Shown in the list
  /// in place of "no facilities", which would be untrue, with a Retry that
  /// calls [onRetry]. Search and the filters stay in reach above it.
  final String? loadFailedMessage;
  final VoidCallback? onRetry;
  final bool isPanelOpen;
  final bool isFullyExpanded;
  final bool isSearchActive;

  /// The list holds matches for the search text, from anywhere in the
  /// covered states, rather than what's on screen.
  final bool isShowingSearchResults;
  final String? expandedFacilityId;
  final void Function(String) onToggleFacilityExpansion;
  final void Function(String) onToggleFavorite;
  final Future<void> Function(String) onLaunchUrl;
  final Widget Function(String?) buildCategoryIcon;
  final void Function(bool isPanelOpen, bool isFullyExpanded)?
      onPanelStateChange;

  /// Opens the "request a facility" flow from the empty state ("Can't find a
  /// facility? Submit a request to add one").
  final void Function()? onRequestFacility;

  /// Opens a facility's details page ("View more details" on an open row).
  final void Function(Facility) onViewDetails;

  /// Where the rows measure their distance from.
  final LatLng? origin;

  /// The preference filters in force, so a row can say which of them its
  /// listing has no answer for.
  final Map<PreferenceRequirement, bool?> preferences;

  /// Beside the map rather than over its bottom edge: it fills the height it
  /// is given and there is nothing to drag. Pass it fully expanded.
  final bool isSidePane;

  const FacilityListPanel({
    super.key,
    required this.facilities,
    required this.scrollController,
    required this.isLoading,
    required this.isPanelOpen,
    required this.isFullyExpanded,
    required this.isSearchActive,
    required this.expandedFacilityId,
    required this.onToggleFacilityExpansion,
    required this.onToggleFavorite,
    required this.onLaunchUrl,
    required this.buildCategoryIcon,
    required this.onViewDetails,
    this.preferences = const {},
    this.totalMatches = 0,
    this.isShowingSearchResults = false,
    this.loadFailedMessage,
    this.onRetry,
    this.onPanelStateChange,
    this.onRequestFacility,
    this.origin,
    this.isSidePane = false,
  });

  /// How much taller than usual the header's one line of title is at the
  /// person's text size. The header and the collapsed panel both grow by it,
  /// so large text has the room it needs.
  static double _extraTitleHeight(MediaQueryData mediaQuery) {
    final title = AppTypography.textTheme.titleLarge!;
    final line = title.fontSize! * title.height!;
    return mediaQuery.textScaler.scale(line) - line;
  }

  /// The panel's height in each of its states. Shared with the map, which
  /// needs to know how much of itself the panel covers.
  static double heightFor(
    MediaQueryData mediaQuery, {
    required bool isPanelOpen,
    required bool isFullyExpanded,
    required bool isSearchActive,
  }) {
    final screenHeight = mediaQuery.size.height;
    final defaultHeight = screenHeight * MapConstants.panelDefaultHeightRatio +
        _extraTitleHeight(mediaQuery);
    if (isSearchActive) return defaultHeight;
    if (!isPanelOpen) {
      return MapConstants.panelMinHeight + _extraTitleHeight(mediaQuery);
    }
    if (!isFullyExpanded) return defaultHeight;
    return screenHeight -
        (MapConstants.searchBarAreaHeight +
            mediaQuery.padding.top +
            kToolbarHeight +
            MapConstants.panelBottomOffset);
  }

  @override
  Widget build(BuildContext context) {
    if (isSidePane) {
      return Column(
        children: [_buildPanelHeader(context), _buildFacilityList(context)],
      );
    }

    final targetHeight = heightFor(
      MediaQuery.of(context),
      isPanelOpen: isPanelOpen,
      isFullyExpanded: isFullyExpanded,
      isSearchActive: isSearchActive,
    );

    return Listener(
      onPointerSignal: isSearchActive ? null : _raiseOnScroll,
      child: GestureDetector(
        onVerticalDragEnd: isSearchActive
            ? null
            : (details) {
                final double velocity = details.primaryVelocity ?? 0;
                const double minFlickVelocity = MapConstants.minFlickVelocity;

                if (velocity < -minFlickVelocity) {
                  // Swipe up
                  if (!isPanelOpen) {
                    // From collapsed to default
                    onPanelStateChange?.call(true, false);
                  } else if (!isFullyExpanded) {
                    // From default to expanded
                    onPanelStateChange?.call(true, true);
                  }
                } else if (velocity > minFlickVelocity) {
                  // Swipe down
                  if (isFullyExpanded) {
                    // From expanded to default
                    onPanelStateChange?.call(true, false);
                  } else if (isPanelOpen) {
                    // From default to collapsed
                    onPanelStateChange?.call(false, false);
                  }
                }
              },
        child: AnimatedContainer(
          duration: AppMotion.of(context, MapConstants.animationDuration),
          curve: MapConstants.animationCurve,
          height: targetHeight,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: AppRadii.sheetTop,
            boxShadow: AppShadows.sheet,
          ),
          child: Column(
            children: [
              _buildPanelHeader(context),
              if (isPanelOpen || isFullyExpanded) _buildFacilityList(context),
            ],
          ),
        ),
      ),
    );
  }

  /// A mouse wheel or trackpad has no flick to raise the panel with, so
  /// scrolling down over it does, and from there the list itself scrolls.
  void _raiseOnScroll(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy <= 0) return;
    if (!isFullyExpanded) onPanelStateChange?.call(true, true);
  }

  Widget _buildPanelHeader(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: MapConstants.panelHeaderHeight +
          _extraTitleHeight(MediaQuery.of(context)),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageGutter),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.sm),
          if (!isSidePane) ...const [
            DragHandle(),
            SizedBox(height: AppSpacing.sm),
          ],
          // The header is one line tall at the person's text size. A line
          // too long for the width shrinks to fit rather than wrapping or
          // spilling out — in a language that runs long, or at the very
          // largest sizes.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: (!isPanelOpen && !isFullyExpanded)
                  ? Text(
                      AppLocalizations.of(context)!.mapSwipeUpToView,
                      maxLines: 1,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  // Announced when it changes: for someone who can't see the
                  // pins move, the count is the map's answer.
                  : Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        // The count ties the list to the map: it is what's
                        // on screen.
                        isLoading || facilities.isEmpty
                            ? AppLocalizations.of(context)!.mapResourcesNearYou
                            : isShowingSearchResults
                                ? AppLocalizations.of(context)!
                                    .mapSearchResults(facilities.length)
                                : AppLocalizations.of(context)!
                                    .mapResourcesInView(facilities.length),
                        maxLines: 1,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFacilityList(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onPanUpdate: (details) {
          if (isFullyExpanded &&
              scrollController.hasClients &&
              scrollController.position.pixels <= 0 &&
              details.delta.dy > 0) {
            if (details.delta.dy > MapConstants.panelDragThreshold) {
              // Pull down from expanded to default
              onPanelStateChange?.call(true, false);
            }
          }
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (isFullyExpanded &&
                notification is OverscrollNotification &&
                notification.overscroll < 0 &&
                notification.dragDetails != null) {
              // Overscroll from expanded to default
              onPanelStateChange?.call(true, false);
              return true;
            }
            return false;
          },
          child: isLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.xxxl),
                    child: CircularProgressIndicator(),
                  ),
                )
              : facilities.isEmpty
                  ? (loadFailedMessage != null
                      ? _buildLoadFailed(context, loadFailedMessage!)
                      : totalMatches > 0
                          ? _buildNothingInView(context)
                          : _buildEmptyState(context))
                  : _buildRows(context),
        ),
      ),
    );
  }

  Widget _buildRows(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          // Every row is closed here: beside or under the map, a place opens
          // in the list's stead.
          final columns = isSidePane &&
                  constraints.maxWidth >= twoColumnWidth &&
                  MediaQuery.textScalerOf(context).scale(1) <= 1.3
              ? 2
              : 1;
          return ListView.builder(
            controller: scrollController,
            physics: isFullyExpanded
                ? const ClampingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  )
                : const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: MapConstants.listBottomInset,
            ),
            itemCount: (facilities.length / columns).ceil(),
            itemBuilder: (context, index) {
              if (columns == 1) return _buildRow(facilities[index]);
              final first = index * columns;
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = first; i < first + columns; i++)
                      Expanded(
                        child: i < facilities.length
                            ? _buildRow(facilities[i])
                            : const SizedBox(),
                      ),
                  ],
                ),
              );
            },
          );
        },
      );

  Widget _buildRow(Facility facility) => FacilityCard(
        facility: facility,
        isExpanded: facility.id == expandedFacilityId,
        opensInPlace: !isSidePane,
        onToggleExpand: () => onToggleFacilityExpansion(facility.id),
        onToggleFavorite: () => onToggleFavorite(facility.id),
        onLaunchUrl: onLaunchUrl,
        buildCategoryIcon: buildCategoryIcon,
        onViewDetails: () => onViewDetails(facility),
        origin: origin,
        unconfirmed: FacilityFilterService.unconfirmed(facility, preferences),
      );

  /// Short enough that Retry shows without scrolling in the list's default
  /// height on a phone.
  Widget _buildLoadFailed(BuildContext context, String message) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.cloud_off_outlined,
                size: AppIconSize.lg,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                // Read out when it appears: nothing else says the load ended.
                child: Semantics(
                  liveRegion: true,
                  child: Text(message, style: theme.textTheme.bodyMedium),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: onRetry,
            child: Text(AppLocalizations.of(context)!.mapRetry),
          ),
        ],
      ),
    );
  }

  /// There are matches nearby, just none where the map is looking. Distinct
  /// from [_buildEmptyState] so nobody is told to request a facility, or that
  /// Beacon doesn't cover them, when all they need to do is zoom out.
  Widget _buildNothingInView(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          AppSpacing.xl,
          AppSpacing.xxl,
          AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.zoom_out_map,
              size: AppIconSize.xxl,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.mapNothingInView, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.mapNothingInViewHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    // Scrollable + top-aligned so it never overflows when the panel is short
    // (collapsed, or mid drag/animation the Expanded height can be ~0).
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          AppSpacing.xl,
          AppSpacing.xxl,
          AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: AppIconSize.xxl,
              color: theme.colorScheme.onSurfaceMuted,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppLocalizations.of(context)!.mapNoFacilitiesInArea,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppLocalizations.of(context)!.mapCantFindFacility,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const CoverageNotice(),
            if (onRequestFacility != null) ...[
              const SizedBox(height: AppSpacing.md),
              TextButton.icon(
                onPressed: () => onRequestFacility!(),
                icon: const Icon(
                  Icons.add_business_outlined,
                  size: AppIconSize.md,
                ),
                label: Text(AppLocalizations.of(context)!.mapRequestFacility),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

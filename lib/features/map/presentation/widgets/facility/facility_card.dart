import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/drag_handle.dart';
import 'package:beacon_app/features/map/constants/filter_constants.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/closure_notice.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_actions.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/favorite_button.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/visit_overview.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// One facility: a row in the map's list, which expands in place, and the
/// whole of the sheet a tapped pin opens. Both are the same card on the same
/// surface, so a facility looks the same however it was reached.
class FacilityCard extends StatefulWidget {
  final Facility facility;
  final bool isExpanded;

  /// The heart was tapped. Callers decide what that means for a guest (the
  /// sign-in prompt); the button itself is always live.
  final VoidCallback onToggleFavorite;
  final VoidCallback onToggleExpand;
  final Widget Function(String?) buildCategoryIcon;
  final Future<void> Function(String) onLaunchUrl;
  final bool showExpandButton;

  /// Whether a row grows to show its details. Where they open in the list's
  /// stead, its arrow points sideways instead of down.
  final bool opensInPlace;

  /// Opens the page with everything else about the facility.
  final VoidCallback onViewDetails;

  /// Everything else about the facility, shown here in place of the button
  /// that calls [onViewDetails]. For a card with a pane to itself.
  final Widget? details;

  /// Where distances are measured from: the person's location or ZIP code.
  /// Null until they have given one; the city stands in for the distance.
  final LatLng? origin;

  /// The chosen filters this place's listing has no answer for, named under
  /// the title. See `FacilityFilterService.unconfirmed`.
  final List<PreferenceRequirement> unconfirmed;

  /// Overrides the default list margin. The facility sheet passes
  /// [EdgeInsets.zero] so the card fills it edge to edge.
  final EdgeInsetsGeometry? margin;

  /// Overrides the Card's default shape (the facility sheet rounds only its
  /// top corners).
  final ShapeBorder? shape;

  /// Renders a drag handle at the top of the card, on the card's own
  /// background (used by the swipe-to-dismiss facility sheet).
  final bool showDragHandle;

  const FacilityCard({
    super.key,
    required this.facility,
    required this.isExpanded,
    required this.onToggleFavorite,
    required this.onToggleExpand,
    required this.buildCategoryIcon,
    required this.onLaunchUrl,
    required this.onViewDetails,
    this.details,
    this.showExpandButton = true,
    this.opensInPlace = true,
    this.origin,
    this.unconfirmed = const [],
    this.margin,
    this.shape,
    this.showDragHandle = false,
  });

  @override
  State<FacilityCard> createState() => _FacilityCardState();
}

class _FacilityCardState extends State<FacilityCard> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void didUpdateWidget(FacilityCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.facility.id != widget.facility.id &&
        _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    if (oldWidget.facility.id == widget.facility.id &&
        widget.isExpanded &&
        !oldWidget.isExpanded) {
      _keepHeaderInView();
    }
  }

  /// Opening a row closes the one that was open. When that one was further up
  /// the list, everything under it moves up, which can carry the header the
  /// user just tapped off the top.
  void _keepHeaderInView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Name, then how far, what kind of place, and whether it is open. A
  /// collapsed row adds up to three facts to compare places by ("Free
  /// services", "Walk in"); opened, "Before you go" says them in full. Either
  /// way it names the chosen filters the listing has no answer for.
  /// Collapsed, the name is one line ("Public Health Institute Of…");
  /// expanded, and in the sheet, it shows in full.
  Widget _buildTitleBlock(ThemeData theme) {
    final caption = FacilityText.caption(
      AppLocalizations.of(context)!,
      widget.facility,
      origin: widget.origin,
      fullStatus: widget.isExpanded,
    );
    final facts = widget.isExpanded ? null : VisitFactsLine.of(widget.facility);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.facility.name,
          style: widget.showExpandButton
              ? theme.textTheme.titleMedium
              : theme.textTheme.titleLarge,
          maxLines: widget.isExpanded ? null : 1,
          overflow: widget.isExpanded ? null : TextOverflow.ellipsis,
        ),
        if (caption.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xxs),
          // Regular and muted, so it reads as the name's caption rather than
          // a second title.
          Text(
            caption,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            maxLines: widget.isExpanded ? null : 2,
            overflow: widget.isExpanded ? null : TextOverflow.ellipsis,
          ),
        ],
        if (facts != null) ...[
          const SizedBox(height: AppSpacing.sm),
          facts,
        ],
        if (widget.unconfirmed.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          UnconfirmedNote(preferences: widget.unconfirmed),
        ],
      ],
    );
  }

  Widget _buildFavoriteButton() => FavoriteButton(
        facilityName: widget.facility.name,
        isFavorite: widget.facility.isFavorite,
        onPressed: widget.onToggleFavorite,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final expandable = widget.showExpandButton;

    final header = Padding(
      padding: EdgeInsetsDirectional.only(
        start: AppSpacing.md,
        // Under the handle's band, which already leaves room above.
        // Under the handle's band, which already leaves room above; a list
        // row gets more air than the sheet's header.
        top: widget.showDragHandle
            ? 0
            : expandable
                ? AppSpacing.lg
                : AppSpacing.md,
        // In a list row, room for the heart and the arrow under it.
        end: expandable ? AppSizes.minTouchTarget : 0,
        bottom: expandable ? AppSpacing.lg : AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          widget.buildCategoryIcon(widget.facility.primaryCategory),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: _buildTitleBlock(theme)),
          if (!expandable) _buildFavoriteButton(),
        ],
      ),
    );

    return Card(
      margin: widget.margin ??
          const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
      shape: widget.shape,
      clipBehavior: Clip.none,
      color: theme.colorScheme.facilityCard,
      child:
          expandable ? _buildListRow(theme, l10n, header) : _buildSheet(header),
    );
  }

  /// A row of the list: the header, with the details growing beneath it when
  /// expanded. The whole row shows and hides them, so the arrow is only a cue
  /// and needs no target of its own. It sits at the header's bottom-right,
  /// tucked under the heart in a one-line row and below a longer name.
  Widget _buildListRow(ThemeData theme, AppLocalizations l10n, Widget header) {
    return Stack(
      children: [
        // One button to a screen reader: "Show details" or "Hide details".
        Semantics(
          container: true,
          button: true,
          expanded: widget.opensInPlace ? widget.isExpanded : null,
          onTapHint:
              widget.isExpanded ? l10n.cardHideDetails : l10n.cardShowDetails,
          // GestureDetector, not InkWell — an InkWell ripple would fire
          // across the whole card.
          child: GestureDetector(
            onTap: widget.onToggleExpand,
            behavior: HitTestBehavior.opaque,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  children: [
                    // Tall enough for the heart and the arrow under it.
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: _arrowTop + AppIconSize.lg + AppSpacing.xs,
                      ),
                      child: header,
                    ),
                    // Taps fall through to the row.
                    PositionedDirectional(
                      bottom: AppSpacing.xs,
                      end: (AppSizes.minTouchTarget - AppIconSize.lg) / 2,
                      child: ExcludeSemantics(
                        child: Icon(
                          !widget.opensInPlace
                              ? Icons.chevron_right
                              : widget.isExpanded
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                          size: AppIconSize.lg,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                if (widget.isExpanded) _buildOverview(),
              ],
            ),
          ),
        ),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: _buildFavoriteButton(),
        ),
      ],
    );
  }

  /// Where the arrow starts in a one-line row: just inside the bottom of the
  /// heart's target, below its icon.
  static const double _arrowTop = AppSizes.minTouchTarget - AppSpacing.sm;

  /// The whole of the facility sheet: a fixed handle, and everything else —
  /// name included — scrolling beneath it, so a long name at a large text
  /// size can't push the details out of reach.
  Widget _buildSheet(Widget header) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Everything below scrolls, so the scroll view takes drags there:
        // this band, a full touch target tall and the sheet's width, is
        // where a swipe moves the sheet.
        if (widget.showDragHandle)
          const SizedBox(
            height: AppSizes.minTouchTarget,
            child: Center(child: DragHandle()),
          ),
        Flexible(
          child: SingleChildScrollView(
            controller: _scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                if (widget.isExpanded) _buildOverview(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// What an opened facility shows in place: what people came for, "Before
  /// you go", and the way to the rest.
  Widget _buildOverview() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ClosureNotice.of(widget.facility) case final Widget notice) ...[
            notice,
            const SizedBox(height: AppSpacing.lg),
          ],
          FacilityActions(
            facility: widget.facility,
            onLaunchUrl: widget.onLaunchUrl,
          ),
          const SizedBox(height: AppSpacing.lg),
          VisitOverview(
            facility: widget.facility,
            onLaunchUrl: widget.onLaunchUrl,
          ),
          const SizedBox(height: AppSpacing.md),
          widget.details ??
              OutlinedButton(
                onPressed: widget.onViewDetails,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        AppLocalizations.of(context)!.cardViewMoreDetails,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(Icons.chevron_right, size: AppIconSize.md),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

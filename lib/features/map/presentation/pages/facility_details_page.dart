import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/closure_notice.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_actions.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_details.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/favorite_button.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Everything about one facility, opened by "View more details". The map's
/// card answers "can I go, and what do I bring?"; this page holds the rest.
class FacilityDetailsPage extends StatelessWidget {
  const FacilityDetailsPage({
    super.key,
    required this.facility,
    required this.onToggleFavorite,
    required this.onLaunchUrl,
    this.leading,
    this.origin,
    this.onRate,
    this.onSubmitCorrection,
    this.manageLink,
  });

  /// Widest the text runs, so lines stay readable on a tablet or in a
  /// browser window.
  static const double _maxContentWidth = 640;

  final Facility facility;

  /// The heart was tapped. Callers decide what that means for a guest.
  final VoidCallback onToggleFavorite;
  final Future<void> Function(String) onLaunchUrl;

  /// Replaces the app bar's back button, for a page with nothing beneath it.
  final Widget? leading;

  /// Where the distance is measured from; see `FacilityCard.origin`.
  final LatLng? origin;
  final VoidCallback? onRate;
  final VoidCallback? onSubmitCorrection;

  /// See [FacilityDetails.manageLink].
  final ({String lead, String action, VoidCallback onTap})? manageLink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final caption = FacilityText.caption(
      AppLocalizations.of(context)!,
      facility,
      origin: origin,
      fullStatus: true,
    );
    // The page holds the facility as it was when it opened; the provider
    // knows whether it is a favorite now.
    final isFavorite = context.select<FacilityProvider, bool>(
      (provider) => provider.favoriteIds.contains(facility.id),
    );

    return Scaffold(
      appBar: AppBar(
        leading: leading,
        actions: [
          FavoriteButton(
            facilityName: facility.name,
            isFavorite: isFavorite,
            onPressed: onToggleFavorite,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageGutter,
            0,
            AppSpacing.pageGutter,
            AppSpacing.xxl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      facility.name,
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  if (caption.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      caption,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (ClosureNotice.of(facility) case final Widget notice) ...[
                    const SizedBox(height: AppSpacing.md),
                    notice,
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  FacilityActions(facility: facility, onLaunchUrl: onLaunchUrl),
                  const SizedBox(height: AppSpacing.xs),
                  FacilityDetails(
                    facility: facility,
                    onRate: onRate,
                    onSubmitCorrection: onSubmitCorrection,
                    manageLink: manageLink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

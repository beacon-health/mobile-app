import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/map/domain/models/facility_closure.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/domain/models/open_status.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// "Temporarily closed", above everything else about a facility, so nobody
/// reads its hours and sets out for a locked door. Null when it is open as
/// usual.
class ClosureNotice extends StatelessWidget {
  const ClosureNotice._(this.facility, this.closure);

  static ClosureNotice? of(Facility facility) =>
      switch (facility.closureAt(DateTime.now())) {
        final FacilityClosure closure => ClosureNotice._(facility, closure),
        null => null,
      };

  final Facility facility;
  final FacilityClosure closure;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final color = theme.colorScheme.tertiaryText;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: color.tint,
          borderRadius: AppRadii.mdAll,
          border: Border.all(color: color.tintBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.do_not_disturb_on_outlined,
              size: AppIconSize.lg,
              color: color,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    FacilityText.openStatus(
                          l10n,
                          OpenStatus.of(facility, DateTime.now()),
                          full: true,
                        ) ??
                        '',
                    style: theme.textTheme.titleMedium?.copyWith(color: color),
                  ),
                  Text(
                    closure.isPermanent
                        ? l10n.closurePermanentHint
                        : l10n.closureTemporaryHint,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

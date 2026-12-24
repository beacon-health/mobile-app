import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/domain/listing_part.dart';
import 'package:beacon_app/features/manage/presentation/listing_text.dart';
import 'package:beacon_app/features/manage/presentation/pages/managed_facility_page.dart';
import 'package:beacon_app/features/manage/presentation/providers/listing_access_provider.dart';
import 'package:beacon_app/features/manage/presentation/widgets/listing_part_dialog.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_card.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_loader.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Everything visitors see about a facility, part by part, with an "Edit" on
/// each. A change that waits for review shows under what is live.
class EditListingPage extends StatelessWidget {
  const EditListingPage({super.key, required this.facilityId});

  final String facilityId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final repository = context.read<ListingRepository>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.manageEditListing)),
      body: ManageLoader<ManagedListing?>(
        load: () => repository.listing(facilityId),
        failedTitle: l10n.manageLoadFailed,
        errorContext: 'EditListingPage.load',
        builder: (context, listing, reload) {
          if (listing == null) return const [NotYourFacility()];
          final theme = Theme.of(context);
          return [
            ContentWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageGutter,
                  AppSpacing.lg,
                  AppSpacing.pageGutter,
                  AppSpacing.xs,
                ),
                child: Text(
                  l10n.manageEditIntro,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            for (final part in ListingPart.values)
              _PartCard(
                listing: listing,
                part: part,
                onSent: () async {
                  final access = context.read<ListingAccessProvider>();
                  await reload();
                  await access.refresh();
                },
              ),
            const SizedBox(height: AppSpacing.xxxl),
          ];
        },
      ),
    );
  }
}

class _PartCard extends StatelessWidget {
  const _PartCard({
    required this.listing,
    required this.part,
    required this.onSent,
  });

  final ManagedListing listing;
  final ListingPart part;
  final Future<void> Function() onSent;

  Future<void> _edit(BuildContext context) async {
    final sent =
        await showListingPartDialog(context, listing: listing, part: part);
    if (sent && context.mounted) await onSent();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = listingPartLabel(l10n, part);
    return ManageCard(
      title: title,
      action: Tooltip(
        message: l10n.manageEditPart(title),
        child: OutlinedButton.icon(
          icon: const Icon(Icons.edit_outlined, size: AppIconSize.md),
          label: Text(l10n.manageEdit),
          onPressed: () => _edit(context),
        ),
      ),
      children: [
        for (final field in part.fields) _FieldValue(listing, field),
      ],
    );
  }
}

/// One field: its name where the part has several, what is live, and what is
/// waiting.
class _FieldValue extends StatelessWidget {
  const _FieldValue(this.listing, this.field);

  final ManagedListing listing;
  final ListingField field;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final waiting = listing.pendingFor(field);
    final isAlone = ListingPart.of(field).fields.length == 1;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isAlone)
              Text(
                ListingText.label(l10n, field),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            Text(
              ListingText.value(l10n, field, listing.values[field]),
              style: theme.textTheme.bodyLarge,
            ),
            if (waiting != null)
              for (final change in ListingText.changes(
                l10n,
                field,
                waiting.oldValue,
                waiting.newValue,
              ))
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.schedule,
                        size: AppIconSize.md,
                        color: theme.colorScheme.secondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.manageWaitingValue(
                            field == ListingField.hours
                                ? '${change.label}${l10n.labelSeparator}'
                                    '${change.to}'
                                : change.to,
                          ),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.secondary,
                          ),
                        ),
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

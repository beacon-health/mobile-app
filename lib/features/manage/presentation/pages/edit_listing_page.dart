import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/domain/listing_part.dart';
import 'package:beacon_app/features/manage/presentation/listing_text.dart';
import 'package:beacon_app/features/manage/presentation/widgets/listing_loader.dart';
import 'package:beacon_app/features/manage/presentation/widgets/listing_part_dialog.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_card.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Everything visitors see about a facility, part by part, with an "Edit" on
/// each. Under what is live shows the change that waits for review, and the one
/// not submitted yet.
class EditListingPage extends StatelessWidget {
  const EditListingPage({super.key, required this.facilityId});

  final String facilityId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.manageEditListing)),
      body: ListingLoader(
        facilityId: facilityId,
        errorContext: 'EditListingPage.load',
        builder: (context, listing, _) {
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
              _PartCard(listing: listing, part: part),
            const SizedBox(height: AppSpacing.xxxl),
          ];
        },
      ),
    );
  }
}

class _PartCard extends StatelessWidget {
  const _PartCard({required this.listing, required this.part});

  final ManagedListing listing;
  final ListingPart part;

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
          onPressed: () =>
              editListingPart(context, listing: listing, part: part),
        ),
      ),
      children: [
        for (final field in part.fields) _FieldValue(listing, field),
      ],
    );
  }
}

/// One field: its name where the part has several, what is live, what is
/// waiting, and what is still to submit.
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
              _Change(
                field: field,
                from: waiting.oldValue,
                to: waiting.newValue,
                icon: Icons.schedule,
                color: theme.colorScheme.secondary,
                text: l10n.manageWaitingValue,
              ),
            if (listing.unsent.containsKey(field))
              _Change(
                field: field,
                from: listing.submitted(field),
                to: listing.unsent[field],
                icon: Icons.edit_outlined,
                color: theme.colorScheme.primaryText,
                text: l10n.manageUnsentValue,
              ),
          ],
        ),
      ),
    );
  }
}

/// A change to a field, under what is live.
class _Change extends StatelessWidget {
  const _Change({
    required this.field,
    required this.from,
    required this.to,
    required this.icon,
    required this.color,
    required this.text,
  });

  final ListingField field;
  final Object? from;
  final Object? to;
  final IconData icon;
  final Color color;

  /// Says where the change stands, around its new value.
  final String Function(String value) text;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        for (final change in ListingText.changes(l10n, field, from, to))
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: AppIconSize.md, color: color),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    text(
                      field == ListingField.hours
                          ? '${change.label}${l10n.labelSeparator}${change.to}'
                          : change.to,
                    ),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

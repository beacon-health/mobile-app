import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/presentation/listing_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// What a change does to one field: its name, the value now and the new one.
/// Hours take one of these per day that changes.
class ChangeText extends StatelessWidget {
  const ChangeText({
    super.key,
    required this.field,
    required this.from,
    required this.to,
  });

  final ListingField field;
  final Object? from;
  final Object? to;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final change in ListingText.changes(l10n, field, from, to)) ...[
          const SizedBox(height: AppSpacing.md),
          Text(change.label, style: theme.textTheme.titleSmall),
          Text(
            l10n.reviewValueNow(change.from),
            style: theme.textTheme.bodyMedium,
          ),
          Text(
            l10n.reviewValueNew(change.to),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

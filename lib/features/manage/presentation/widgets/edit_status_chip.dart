import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/tag_chip.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Where an edit stands, in words and color.
class EditStatusChip extends StatelessWidget {
  const EditStatusChip({super.key, required this.status});

  final EditStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      EditStatus.pending => TagChip(
          label: l10n.editStatusPending,
          icon: Icons.schedule,
          color: scheme.secondary,
        ),
      EditStatus.approved => TagChip(
          label: l10n.editStatusApproved,
          icon: Icons.check,
          color: scheme.primaryText,
        ),
      EditStatus.declined => TagChip(
          label: l10n.editStatusDeclined,
          icon: Icons.close,
          color: scheme.tertiaryText,
        ),
    };
  }
}

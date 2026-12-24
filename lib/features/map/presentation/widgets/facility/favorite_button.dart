import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The heart on a facility.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.facilityName,
    required this.isFavorite,
    required this.onPressed,
  });

  final String facilityName;
  final bool isFavorite;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return IconButton(
      // Named for the facility, so a screen reader or Voice Control user can
      // tell one heart from the next.
      tooltip: isFavorite
          ? l10n.cardUnsave(facilityName)
          : l10n.cardSave(facilityName),
      icon: Icon(
        isFavorite ? Icons.favorite : Icons.favorite_border,
        color: isFavorite
            ? AppColors.favorite
            : Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      onPressed: onPressed,
    );
  }
}

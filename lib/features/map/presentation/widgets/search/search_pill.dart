import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The rounded, raised shape every search bar has.
class SearchPill extends StatelessWidget {
  const SearchPill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: AppRadii.pillAll,
          boxShadow: AppShadows.raised,
        ),
        child: child,
      );
}

/// Looks like the Map's search bar and opens it, ready to type. There is one
/// search in the app; this is a second way in.
class SearchPillButton extends StatelessWidget {
  const SearchPillButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadii.pillAll,
          onTap: onTap,
          child: SearchPill(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(minHeight: AppSizes.minTouchTarget),
              child: Row(
                children: [
                  Icon(Icons.search, color: muted),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context)!.mapSearchResourcesHint,
                      style: theme.textTheme.bodyLarge?.copyWith(color: muted),
                    ),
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

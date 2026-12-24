import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class FacilitySearch extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onChanged;
  final VoidCallback onClear;

  /// Jumps the map/query to the user's GPS position. Rendered as the blue
  /// my-location button on the right side of this bar (moved here from the
  /// location search bar).
  final VoidCallback? onUseMyLocation;

  /// Shows a spinner in place of the my-location button while GPS resolves.
  final bool isLocatingUser;

  const FacilitySearch({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
    this.onUseMyLocation,
    this.isLocatingUser = false,
  });

  @override
  State<FacilitySearch> createState() => _FacilitySearchState();
}

class _FacilitySearchState extends State<FacilitySearch> {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.search,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context)?.mapSearchResourcesHint ??
                  'Search for resources...',
              // The pill around the row is the field's outline; the theme's
              // own would draw a second box inside it.
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                vertical: AppSpacing.md,
              ),
              filled: false,
            ),
            textAlignVertical: TextAlignVertical.center,
            onChanged: (_) => widget.onChanged(),
          ),
        ),
        if (widget.controller.text.isNotEmpty)
          IconButton(
            icon: Icon(
              Icons.clear,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
            onPressed: () {
              widget.controller.clear();
              widget.onClear();
            },
          ),
        if (widget.onUseMyLocation != null) ...[
          if (widget.isLocatingUser)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: SizedBox.square(
                dimension: AppIconSize.md,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              icon: const Icon(
                Icons.my_location,
                color: AppColors.userLocation,
              ),
              onPressed: widget.onUseMyLocation,
              tooltip:
                  AppLocalizations.of(context)?.locationUseMyLocationTooltip ??
                      'Use my location',
            ),
        ],
      ],
    );
  }
}

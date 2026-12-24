import 'dart:ui' show PointerDeviceKind;

import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/map/constants/filter_constants.dart'
    show PreferenceRequirement;
import 'package:beacon_app/features/map/presentation/widgets/filters/components/filter_chip.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/types/category_filter.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/types/filter_widgets.dart';
import 'package:beacon_app/features/map/presentation/widgets/filters/types/preferences_filter.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class FilterBar extends StatelessWidget {
  final Set<String> selectedCategories;
  final Map<PreferenceRequirement, bool?> selectedPreferenceRequirements;
  final bool showFavoritesOnly;
  final bool showOpenNowOnly;
  final bool isGuestMode;
  final VoidCallback onFavoritesTap;
  final VoidCallback onOpenNowTap;
  final VoidCallback onFiltersTap;
  final VoidCallback onCategoryTap;
  final VoidCallback onPreferencesTap;

  /// Chips that don't fit go onto another line instead of off the edge — for
  /// the pane beside the map, which has the height, and a mouse, which has no
  /// natural way to swipe.
  final bool wraps;

  const FilterBar({
    super.key,
    required this.selectedCategories,
    required this.selectedPreferenceRequirements,
    required this.showFavoritesOnly,
    required this.showOpenNowOnly,
    required this.onFavoritesTap,
    required this.onOpenNowTap,
    required this.onFiltersTap,
    required this.onCategoryTap,
    required this.onPreferencesTap,
    this.isGuestMode = false,
    this.wraps = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const padding = EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      // Room for the chips' shadows, which a scroll view would clip.
      vertical: AppSpacing.xs,
    );
    final chips = [
      CustomFilterChip(
        label: l10n.filterFilters,
        icon: Icons.tune,
        isProminent: true,
        isSelected: false,
        hasDropdown: false,
        onTap: onFiltersTap,
      ),
      ToggleFilter(
        label: l10n.filterOpenNow,
        isActive: showOpenNowOnly,
        onTap: onOpenNowTap,
      ),
      ToggleFilter(
        label: l10n.filterFavorites,
        isActive: showFavoritesOnly,
        isLocked: isGuestMode,
        onTap: onFavoritesTap,
      ),
      CategoryFilter(
        selectedCategories: selectedCategories,
        onTap: onCategoryTap,
      ),
      PreferencesFilter(
        selectedRequirements: selectedPreferenceRequirements,
        isLocked: isGuestMode,
        onTap: onPreferencesTap,
      ),
    ];

    if (wraps) {
      return Padding(
        padding: padding,
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: chips,
        ),
      );
    }

    // A scrolling row sized by its chips, not a fixed-height list: the chips
    // grow with the text size and the bar grows with them.
    return ScrollConfiguration(
      // Flutter leaves the mouse out by default, so in a browser the chips
      // past the edge couldn't be reached.
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
        scrollbars: false,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(spacing: AppSpacing.sm, children: chips),
      ),
    );
  }
}

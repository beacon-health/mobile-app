import 'package:beacon_app/features/map/presentation/widgets/filters/components/filter_chip.dart';
import 'package:beacon_app/features/map/utils/facility_formatting.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class CategoryFilter extends StatelessWidget {
  final Set<String> selectedCategories;
  final VoidCallback onTap;

  const CategoryFilter({
    super.key,
    required this.selectedCategories,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    String label;
    if (selectedCategories.isEmpty) {
      label = AppLocalizations.of(context)!.filterCategory;
    } else if (selectedCategories.length == 1) {
      label = FacilityCategoryIcons.tagLabel(
        AppLocalizations.of(context)!,
        selectedCategories.first,
      );
    } else {
      label = AppLocalizations.of(context)!
          .filterCategoriesSelected(selectedCategories.length);
    }

    return CustomFilterChip(
      label: label,
      isSelected: selectedCategories.isNotEmpty,
      hasDropdown: true,
      onTap: onTap,
    );
  }
}

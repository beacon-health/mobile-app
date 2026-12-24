import 'package:material_ui/material_ui.dart';

/// One of a few choices, filled when chosen like the map's filter chips.
class OptionChip extends StatelessWidget {
  const OptionChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: scheme.secondary,
      checkmarkColor: scheme.onSecondary,
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: isSelected ? scheme.onSecondary : scheme.onSurface,
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onSelected: (_) => onSelected(),
    );
  }
}

import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/manage/presentation/widgets/option_chip.dart';
import 'package:material_ui/material_ui.dart';

/// A question with a few short answers, one of them chosen.
class AnswerChoice<T> extends StatelessWidget {
  const AnswerChoice({
    super.key,
    required this.question,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String question;
  final T value;

  /// Each answer and what it is called.
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: question,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Text(
                question,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final MapEntry(key: option, value: label)
                    in options.entries)
                  OptionChip(
                    label: label,
                    isSelected: option == value,
                    onSelected: () => onChanged(option),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

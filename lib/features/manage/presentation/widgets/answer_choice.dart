import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/manage/presentation/widgets/option_chip.dart';
import 'package:material_ui/material_ui.dart';

/// A question with a few short answers. None is chosen while [value] isn't
/// one of [options]: nobody has answered it yet.
class AnswerChoice<T> extends StatelessWidget {
  const AnswerChoice({
    super.key,
    required this.question,
    required this.value,
    required this.options,
    required this.onChanged,
    this.onCleared,
  });

  final String question;
  final T value;

  /// Each answer and what it is called.
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  /// Takes the answer back, on a second tap. Null where there has to be one.
  final VoidCallback? onCleared;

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
                    onSelected: () =>
                        option == value ? onCleared?.call() : onChanged(option),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

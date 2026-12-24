import 'package:beacon_app/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Compact outlined text field used by the facility request and correction
/// dialogs, so both forms stay visually identical.
class DialogTextField extends StatelessWidget {
  const DialogTextField({
    super.key,
    required this.controller,
    required this.label,
    this.enabled = true,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
    this.maxLength,
    this.helper,
    this.error,
  });

  /// Enough for a sentence under the field at the largest text sizes.
  static const int _noteLines = 8;

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  /// The most characters it takes, counted under the field.
  final int? maxLength;

  /// A line under the field, about what belongs in it.
  final String? helper;

  /// What was wrong with it, when only the server could tell.
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: keyboardType,
        enabled: enabled,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          helperText: helper,
          errorText: error,
          helperMaxLines: _noteLines,
          errorMaxLines: _noteLines,
        ),
        style: Theme.of(context).textTheme.bodyMedium,
        validator: validator,
      ),
    );
  }
}

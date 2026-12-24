import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/dialog_text_field.dart';
import 'package:beacon_app/features/manage/domain/listing_input.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Asks before declining, and for a word on why. Null when the Beacon Admin
/// changes their mind; the note is null when they gave no reason.
Future<({String? note})?> showDeclineDialog(
  BuildContext context, {
  required String title,
}) =>
    showDialog<({String? note})>(
      context: context,
      builder: (_) => _DeclineDialog(title: title),
    );

class _DeclineDialog extends StatefulWidget {
  const _DeclineDialog({required this.title});

  final String title;

  @override
  State<_DeclineDialog> createState() => _DeclineDialogState();
}

class _DeclineDialogState extends State<_DeclineDialog> {
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: DialogTextField(
          controller: _note,
          label: l10n.reviewDeclineNote,
          maxLines: 3,
          maxLength: 500,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop((note: ListingInput.text(_note.text))),
          child: Text(l10n.reviewDecline(1)),
        ),
      ],
    );
  }
}

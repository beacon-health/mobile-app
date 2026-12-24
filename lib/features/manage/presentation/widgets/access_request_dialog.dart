import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/core/widgets/dialog_text_field.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing_input.dart';
import 'package:beacon_app/features/manage/presentation/providers/listing_access_provider.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Asks to manage a facility. Callers gate guests with
/// `showSignInPromptDialog`.
Future<void> showAccessRequestDialog(
  BuildContext context, {
  required String facilityId,
  required String facilityName,
}) =>
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AccessRequestDialog(
        facilityId: facilityId,
        facilityName: facilityName,
      ),
    );

class _AccessRequestDialog extends StatefulWidget {
  const _AccessRequestDialog({
    required this.facilityId,
    required this.facilityName,
  });

  final String facilityId;
  final String facilityName;

  @override
  State<_AccessRequestDialog> createState() => _AccessRequestDialogState();
}

class _AccessRequestDialogState extends State<_AccessRequestDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _role = TextEditingController();
  final TextEditingController _contact = TextEditingController();
  final TextEditingController _note = TextEditingController();

  bool _isSending = false;
  bool _hasFailed = false;

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _contact.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final l10n = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final repository = context.read<ListingRepository>();
    final access = context.read<ListingAccessProvider>();
    setState(() {
      _isSending = true;
      _hasFailed = false;
    });
    try {
      final result = await repository.requestAccess(
        widget.facilityId,
        name: ListingInput.text(_name.text)!,
        role: ListingInput.text(_role.text)!,
        contact: ListingInput.text(_contact.text)!,
        note: ListingInput.text(_note.text),
      );
      if (!mounted) return;
      navigator.pop();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            switch (result) {
              AccessResult.sent => l10n.accessSent,
              AccessResult.alreadyManager => l10n.accessAlready,
              AccessResult.waiting => l10n.accessWaiting,
              AccessResult.tooMany => l10n.accessTooMany,
              AccessResult.busy => l10n.accessBusy,
            },
          ),
        ),
      );
      await access.refresh();
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'AccessRequestDialog._send',
      );
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _hasFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    String? Function(String?) atLeast(int length) =>
        (text) => (ListingInput.text(text ?? '') ?? '').length < length
            ? l10n.manageRequired
            : null;
    return AlertDialog(
      title: Text(l10n.accessTitle),
      scrollable: true,
      content: SizedBox(
        width: ContentWidth.form,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.accessIntro(widget.facilityName),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              DialogTextField(
                controller: _name,
                label: l10n.accessName,
                enabled: !_isSending,
                maxLength: 100,
                validator: atLeast(2),
              ),
              DialogTextField(
                controller: _role,
                label: l10n.accessRole,
                enabled: !_isSending,
                maxLength: 100,
                validator: atLeast(2),
              ),
              DialogTextField(
                controller: _contact,
                label: l10n.accessContact,
                enabled: !_isSending,
                maxLength: 200,
                keyboardType: TextInputType.emailAddress,
                validator: atLeast(5),
              ),
              DialogTextField(
                controller: _note,
                label: l10n.accessNote,
                enabled: !_isSending,
                maxLines: 3,
                maxLength: 500,
              ),
              if (_hasFailed)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.manageFailed,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSending ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _isSending ? null : _send,
          child: Text(l10n.accessSend),
        ),
      ],
    );
  }
}

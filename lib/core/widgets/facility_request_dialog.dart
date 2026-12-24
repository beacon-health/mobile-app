import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/facility_request_service.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/dialog_text_field.dart';
import 'package:beacon_app/core/widgets/withdraw_request_button.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Modal for requesting a new facility (name + website required). Lands in
/// `facility_requests` as `request_type = 'new'`. Callers gate guests with
/// `showSignInPromptDialog`.
///
/// Pass [editing] to change or withdraw a request that is still pending.
Future<void> showFacilityRequestDialog(
  BuildContext context, {
  FacilityRequestEntry? editing,
  FacilityRequestService? requestService,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _FacilityRequestDialog(
      editing: editing,
      requestService: requestService ?? FacilityRequestService(),
    ),
  );
}

class _FacilityRequestDialog extends StatefulWidget {
  const _FacilityRequestDialog({required this.requestService, this.editing});

  final FacilityRequestEntry? editing;
  final FacilityRequestService requestService;

  @override
  State<_FacilityRequestDialog> createState() => _FacilityRequestDialogState();
}

class _FacilityRequestDialogState extends State<_FacilityRequestDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final _nameController =
      TextEditingController(text: widget.editing?.facilityName);
  late final _websiteController =
      TextEditingController(text: widget.editing?.website);

  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (GuestModeService().isGuest) {
      _showSnack(
        AppLocalizations.of(context)!.requestSignInRequired,
        isError: true,
      );
      Navigator.of(context).pop();
      return;
    }

    final editing = widget.editing;
    setState(() => _isSubmitting = true);
    try {
      final RequestChange? change;
      if (editing == null) {
        await widget.requestService.submitNew(
          facilityName: _nameController.text,
          website: _websiteController.text,
        );
        change = null;
      } else {
        change = await widget.requestService.edit(
          editing.id,
          facilityName: _nameController.text,
          website: _websiteController.text,
        );
      }
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      Navigator.of(context).pop();
      _showSnack(
        change == null
            ? l10n.requestSubmitted
            : requestChangeMessage(l10n, change, done: l10n.requestEditSaved),
      );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'FacilityRequestDialog._submit',
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      final l10n = AppLocalizations.of(context)!;
      final msg = kDebugMode
          ? "Couldn't submit request: $e"
          : editing == null
              ? l10n.requestSubmitFailed
              : l10n.requestEditFailed;
      _showSnack(msg, isError: true);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final editing = widget.editing;
    return AlertDialog(
      title: Text(
        editing == null ? l10n.requestDialogTitle : l10n.requestEditTitle,
      ),
      // The title scrolls with the fields, so the largest text sizes still
      // leave room for the buttons.
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                editing == null
                    ? l10n.requestDialogIntro
                    : l10n.requestEditIntro,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
            DialogTextField(
              enabled: !_isSubmitting,
              controller: _nameController,
              label: l10n.requestFieldName,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? l10n.requestFieldNameError
                  : null,
            ),
            DialogTextField(
              enabled: !_isSubmitting,
              controller: _websiteController,
              label: l10n.requestFieldWebsite,
              keyboardType: TextInputType.url,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? l10n.requestFieldWebsiteError
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        if (editing != null)
          WithdrawRequestButton(
            request: editing,
            requestService: widget.requestService,
            enabled: !_isSubmitting,
            onBusy: (busy) => setState(() => _isSubmitting = busy),
          ),
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(editing == null ? l10n.ratingSubmit : l10n.commonSave),
        ),
      ],
    );
  }
}

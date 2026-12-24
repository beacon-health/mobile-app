import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/facility_request_service.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/utils/phone_format.dart';
import 'package:beacon_app/core/widgets/dialog_text_field.dart';
import 'package:beacon_app/core/widgets/withdraw_request_button.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Modal for submitting corrections to [facility], pre-filled with current
/// values. Lands in `facility_requests` as `request_type = 'correction'`.
/// Callers gate guests with `showSignInPromptDialog`.
Future<void> showFacilityCorrectionDialog(
  BuildContext context, {
  required Facility facility,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _FacilityCorrectionDialog(
      facility: facility,
      requestService: FacilityRequestService(),
    ),
  );
}

/// The same form for a correction that is still pending, pre-filled with what
/// was sent, to change or withdraw it.
Future<void> showEditCorrectionDialog(
  BuildContext context, {
  required FacilityRequestEntry editing,
  FacilityRequestService? requestService,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _FacilityCorrectionDialog(
      editing: editing,
      requestService: requestService ?? FacilityRequestService(),
    ),
  );
}

class _FacilityCorrectionDialog extends StatefulWidget {
  const _FacilityCorrectionDialog({
    required this.requestService,
    this.facility,
    this.editing,
  }) : assert(
          (facility == null) != (editing == null),
          'Corrects a facility or edits a sent correction, never both',
        );

  /// The facility a new correction is about.
  final Facility? facility;

  /// The sent correction being changed.
  final FacilityRequestEntry? editing;
  final FacilityRequestService requestService;

  @override
  State<_FacilityCorrectionDialog> createState() =>
      _FacilityCorrectionDialogState();
}

class _FacilityCorrectionDialogState extends State<_FacilityCorrectionDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _websiteController;
  late final TextEditingController _phoneController;
  late final TextEditingController _hoursController;
  late final TextEditingController _addressController;

  bool _isSubmitting = false;

  /// The user is reporting the facility as permanently closed. The detail
  /// fields stop mattering then, so they lock.
  late bool _reportedClosed = widget.editing?.reportedClosed ?? false;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _nameController = TextEditingController(text: editing.facilityName);
      _websiteController = TextEditingController(text: editing.website);
      _phoneController = TextEditingController(text: editing.phone);
      _hoursController = TextEditingController(text: editing.hours);
      _addressController = TextEditingController(text: editing.streetAddress);
      return;
    }
    final f = widget.facility!;
    final phone = f.primaryPhone;
    _nameController = TextEditingController(text: f.name);
    _websiteController = TextEditingController(text: f.website ?? '');
    _phoneController = TextEditingController(
      text: phone == 'Phone not available' ? '' : formatPhoneForDisplay(phone),
    );
    _hoursController = TextEditingController(
      text: f.hours.isEmpty ? '' : f.hoursDisplay,
    );
    _addressController = TextEditingController(
      text: f.hasAddress ? f.address : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _websiteController.dispose();
    _phoneController.dispose();
    _hoursController.dispose();
    _addressController.dispose();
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
        await widget.requestService.submitCorrection(
          facilityId: widget.facility!.id,
          facilityName: _nameController.text,
          website: _websiteController.text,
          phone: _phoneController.text,
          hours: _hoursController.text,
          address: _addressController.text,
          reportedClosed: _reportedClosed,
        );
        change = null;
      } else {
        change = await widget.requestService.edit(
          editing.id,
          facilityName: _nameController.text,
          website: _websiteController.text,
          phone: _phoneController.text,
          hours: _hoursController.text,
          address: _addressController.text,
          reportedClosed: _reportedClosed,
        );
      }
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      Navigator.of(context).pop();
      _showSnack(
        change == null
            ? l10n.correctionSubmitted
            : requestChangeMessage(l10n, change, done: l10n.requestEditSaved),
      );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'FacilityCorrectionDialog._submit',
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      final l10n = AppLocalizations.of(context)!;
      final msg = kDebugMode
          ? "Couldn't submit correction: $e"
          : editing == null
              ? l10n.correctionSubmitFailed
              : l10n.requestEditFailed;
      _showSnack(msg, isError: true);
    }
  }

  bool get _fieldsEnabled => !_isSubmitting && !_reportedClosed;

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
        editing == null ? l10n.correctionDialogTitle : l10n.requestEditTitle,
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
                    ? l10n.correctionDialogIntro
                    : l10n.requestEditIntro,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.correctionFieldClosed),
              subtitle: Text(l10n.correctionFieldClosedHint),
              value: _reportedClosed,
              onChanged: _isSubmitting
                  ? null
                  : (value) => setState(() => _reportedClosed = value),
            ),
            const SizedBox(height: AppSpacing.sm),
            DialogTextField(
              enabled: _fieldsEnabled,
              controller: _nameController,
              label: l10n.correctionFieldName,
            ),
            DialogTextField(
              enabled: _fieldsEnabled,
              controller: _websiteController,
              label: l10n.correctionFieldWebsite,
              keyboardType: TextInputType.url,
            ),
            DialogTextField(
              enabled: _fieldsEnabled,
              controller: _phoneController,
              label: l10n.correctionFieldPhone,
              keyboardType: TextInputType.phone,
            ),
            DialogTextField(
              enabled: _fieldsEnabled,
              controller: _hoursController,
              label: l10n.correctionFieldHours,
              maxLines: 2,
            ),
            DialogTextField(
              enabled: _fieldsEnabled,
              controller: _addressController,
              label: l10n.correctionFieldAddress,
              maxLines: 2,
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

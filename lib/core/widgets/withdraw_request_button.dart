import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/facility_request_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// What to tell someone who tried to change a request: [done] when it worked,
/// otherwise why it couldn't.
String requestChangeMessage(
  AppLocalizations l10n,
  RequestChange change, {
  required String done,
}) =>
    switch (change) {
      RequestChange.done => done,
      RequestChange.beingChecked => l10n.requestBeingChecked,
      RequestChange.noLongerPending => l10n.requestNoLongerPending,
    };

/// The "Withdraw" action of a dialog that edits a pending [request]. Asks
/// first, then withdraws it, closes the dialog and says how it went.
class WithdrawRequestButton extends StatelessWidget {
  const WithdrawRequestButton({
    super.key,
    required this.request,
    required this.requestService,
    required this.enabled,
    required this.onBusy,
  });

  final FacilityRequestEntry request;
  final FacilityRequestService requestService;

  /// Off while the dialog is saving.
  final bool enabled;

  /// Called with true when the withdrawal starts, so the dialog can lock. The
  /// dialog closes when it ends.
  final ValueChanged<bool> onBusy;

  Future<void> _withdraw(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final errorColor = Theme.of(context).colorScheme.error;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.requestWithdrawTitle),
        content: Text(l10n.requestWithdrawBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: AppTheme.destructiveFilledButton(ctx),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.requestWithdraw),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    onBusy(true);
    SnackBar result;
    try {
      final change = await requestService.withdraw(request.id);
      result = SnackBar(
        content: Text(
          requestChangeMessage(l10n, change, done: l10n.requestWithdrawn),
        ),
      );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'WithdrawRequestButton._withdraw',
      );
      result = SnackBar(
        content: Text(l10n.requestWithdrawFailed),
        backgroundColor: errorColor,
      );
    }
    if (!context.mounted) return;
    navigator.pop();
    messenger?.showSnackBar(result);
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: enabled ? () => _withdraw(context) : null,
      style: AppTheme.destructiveTextButton(context),
      child: Text(AppLocalizations.of(context)!.requestWithdraw),
    );
  }
}

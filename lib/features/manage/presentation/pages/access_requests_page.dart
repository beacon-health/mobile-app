import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/utils/phone_format.dart';
import 'package:beacon_app/core/widgets/dialog_text_field.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/presentation/providers/listing_access_provider.dart';
import 'package:beacon_app/features/manage/presentation/widgets/decline_dialog.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_card.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_loader.dart';
import 'package:beacon_app/features/manage/presentation/widgets/review_card.dart';
import 'package:beacon_app/features/manage/presentation/widgets/team_only.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Where the Beacon team lets people manage a facility. A request proves
/// nothing by itself: the team calls the facility on its listed number, and
/// needs the number the person reads out from their own screen.
class AccessRequestsPage extends StatelessWidget {
  const AccessRequestsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.accessRequests),
        ),
        body: const TeamOnly(child: AccessRequestsView()),
      );
}

/// [AccessRequestsPage] without its bar, to stand beside a list.
class AccessRequestsView extends StatelessWidget {
  const AccessRequestsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final repository = context.read<ListingRepository>();
    return ManageLoader<List<AccessRequestItem>>(
      load: repository.accessRequests,
      failedTitle: l10n.accessRequestsFailed,
      errorContext: 'AccessRequestsView.load',
      builder: (context, requests, reload) => [
        if (requests.isEmpty)
          ManageMessage(
            icon: Icons.how_to_reg_outlined,
            title: l10n.accessRequestsNone,
            message: l10n.accessRequestsNoneHint,
          ),
        for (final request in requests)
          _RequestCard(
            key: ValueKey(request.id),
            request: request,
            onDecided: reload,
          ),
        const SizedBox(height: AppSpacing.xxxl),
      ],
    );
  }
}

class _RequestCard extends StatefulWidget {
  const _RequestCard({
    super.key,
    required this.request,
    required this.onDecided,
  });

  final AccessRequestItem request;
  final Future<void> Function() onDecided;

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  final TextEditingController _number = TextEditingController();

  /// The person sees a number now, so one can be typed in here.
  bool _isCalling = false;
  bool _isBusy = false;
  String? _numberError;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  /// Runs [action] and tells what came of it: [done], or why not.
  Future<void> _run(
    Future<ReviewResult?> Function(ListingRepository) action, {
    String? done,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final repository = context.read<ListingRepository>();
    final access = context.read<ListingAccessProvider>();
    setState(() {
      _isBusy = true;
      _numberError = null;
    });
    ReviewResult? result;
    var hasFailed = false;
    try {
      result = await action(repository);
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'AccessRequestsView._run',
      );
      hasFailed = true;
    }
    if (mounted) setState(() => _isBusy = false);
    if (hasFailed) {
      showManageMessage(messenger, l10n.manageFailed);
      return;
    }
    switch (result) {
      case null:
        // The call has started.
        if (mounted) setState(() => _isCalling = true);
      case ReviewResult.wrongNumber:
        if (mounted) setState(() => _numberError = l10n.accessWrongNumber);
      case ReviewResult.noNumber:
        if (mounted) setState(() => _isCalling = false);
        _number.clear();
        showManageMessage(messenger, l10n.accessNumberRanOut);
      case ReviewResult.approved:
      case ReviewResult.declined:
        showManageMessage(messenger, done!);
        await widget.onDecided();
        await access.refresh();
      case ReviewResult.own:
        showManageMessage(messenger, l10n.reviewOwn);
      case ReviewResult.notPending:
      case ReviewResult.changed:
      case ReviewResult.senderGone:
      case ReviewResult.needsPin:
        showManageMessage(messenger, l10n.accessRequestGone);
        await widget.onDecided();
        await access.refresh();
    }
  }

  Future<void> _decline() async {
    final l10n = AppLocalizations.of(context)!;
    final answer =
        await showDeclineDialog(context, title: l10n.accessDeclineTitle);
    if (answer == null || !mounted) return;
    await _run(
      (repository) =>
          repository.declineAccess(widget.request.id, note: answer.note),
      done: l10n.reviewDeclined,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final request = widget.request;
    final body = theme.textTheme.bodyLarge;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    String date(DateTime day) => FacilityText.date(l10n, day.toLocal());
    final phone = request.listingPhone;

    return ManageCard(
      title: request.facilityName,
      children: [
        const SizedBox(height: AppSpacing.sm),
        Text(l10n.accessWho(request.name, request.role), style: body),
        if (request.note case final String note) Text(note, style: body),
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.manageSentOn(date(request.createdAt)), style: muted),
        if (request.accountEmail case final String email)
          Text(
            l10n.accessTheirAccount(
              email,
              date(request.accountCreatedAt ?? request.createdAt),
            ),
            style: muted,
          ),
        if (request.contact case final String contact)
          Text(l10n.accessTheirContact(contact), style: muted),
        Text(l10n.accessManagersAlready(request.managers), style: muted),
        if (request.declinedBefore > 0)
          ManageWarning(l10n.accessDeclinedBefore(request.declinedBefore)),
        const Divider(height: AppSpacing.xl),
        if (request.isOwn)
          ManageWarning(l10n.reviewOwn)
        else ...[
          if (phone == null)
            ManageWarning(l10n.accessNoPhone)
          else ...[
            SelectableText(
              formatPhoneForDisplay(phone),
              style: theme.textTheme.headlineSmall,
            ),
            if (request.phoneEditedAt case final DateTime edited)
              ManageWarning(l10n.accessPhoneEdited(date(edited))),
            if (request.phoneSharedBy > 0)
              ManageWarning(l10n.accessPhoneShared(request.phoneSharedBy)),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.accessCallSteps(request.name), style: body),
          const SizedBox(height: AppSpacing.lg),
          if (_isCalling)
            DialogTextField(
              controller: _number,
              label: l10n.accessNumberField,
              enabled: !_isBusy,
              keyboardType: TextInputType.number,
              error: _numberError,
            ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton(
                onPressed: _isBusy ? null : _decline,
                child: Text(l10n.reviewDecline(1)),
              ),
              if (_isCalling)
                FilledButton(
                  onPressed: _isBusy
                      ? null
                      : () => _run(
                            (repository) => repository.giveAccess(
                              request.id,
                              number: _number.text,
                            ),
                            done: l10n.accessGiven(
                              request.name,
                              request.facilityName,
                            ),
                          ),
                  child: Text(l10n.accessGive),
                )
              else
                FilledButton(
                  onPressed: _isBusy
                      ? null
                      : () => _run(
                            (repository) =>
                                repository.startAccessCall(request.id),
                          ),
                  child: Text(l10n.accessStartCall),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

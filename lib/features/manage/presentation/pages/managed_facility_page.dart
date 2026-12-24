import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/domain/listing_input.dart';
import 'package:beacon_app/features/manage/domain/listing_part.dart';
import 'package:beacon_app/features/manage/presentation/listing_text.dart';
import 'package:beacon_app/features/manage/presentation/providers/listing_access_provider.dart';
import 'package:beacon_app/features/manage/presentation/widgets/edit_status_chip.dart';
import 'package:beacon_app/features/manage/presentation/widgets/listing_part_dialog.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_card.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_loader.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// A facility's page for its managers: what to check, what is waiting for
/// review, what Beacon decided, and the "Temporarily closed" switch.
class ManagedFacilityPage extends StatelessWidget {
  const ManagedFacilityPage({super.key, required this.facilityId});

  final String facilityId;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.manageFacilities),
        ),
        body: ManagedFacilityView(facilityId: facilityId),
      );
}

/// [ManagedFacilityPage] without its bar, to stand beside a list.
class ManagedFacilityView extends StatelessWidget {
  const ManagedFacilityView({super.key, required this.facilityId});

  /// After this long, the page asks whether everything is still right.
  static const Duration _confirmEvery = Duration(days: 90);

  /// The most decisions the page looks back on.
  static const int _maxDecided = 5;

  final String facilityId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final repository = context.read<ListingRepository>();
    return ManageLoader<ManagedListing?>(
      load: () => repository.listing(facilityId),
      failedTitle: l10n.manageLoadFailed,
      errorContext: 'ManagedFacilityView.load',
      builder: (context, listing, reload) {
        if (listing == null) return const [NotYourFacility()];

        /// After a change: this page, and the counts on Profile.
        Future<void> refresh() async {
          final access = context.read<ListingAccessProvider>();
          await reload();
          await access.refresh();
        }

        return [
          _Header(listing: listing, refresh: refresh),
          _ToCheck(listing: listing, refresh: refresh),
          if (listing.pending.isNotEmpty)
            _Waiting(listing: listing, refresh: refresh),
          _ClosureSwitch(listing: listing, refresh: refresh),
          if (_decided(listing) case final List<ListingEdit> decided
              when decided.isNotEmpty)
            _Decided(edits: decided),
          const SizedBox(height: AppSpacing.xxxl),
        ];
      },
    );
  }

  static List<ListingEdit> _decided(ManagedListing listing) => [
        for (final edit in listing.edits)
          if (edit.status != EditStatus.pending) edit,
      ].take(_maxDecided).toList();
}

/// Shown in place of a facility the person doesn't manage, or no longer does.
class NotYourFacility extends StatelessWidget {
  const NotYourFacility({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ManageMessage(
      icon: Icons.lock_outline,
      title: l10n.manageNotYours,
      message: l10n.manageNotYoursHint,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.listing, required this.refresh});

  final ManagedListing listing;
  final Future<void> Function() refresh;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return ContentWidth(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageGutter,
          AppSpacing.lg,
          AppSpacing.pageGutter,
          AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(listing.name, style: theme.textTheme.headlineMedium),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.managePeople(listing.managers),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                FilledButton(
                  onPressed: () async {
                    await context.push(AppRoutes.editFacility(listing.id));
                    // Whatever was sent there shows here as waiting.
                    if (context.mounted) await refresh();
                  },
                  child: Text(l10n.manageEditListing),
                ),
                OutlinedButton(
                  onPressed: () => context.push(AppRoutes.place(listing.id)),
                  child: Text(l10n.managePublicPage),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "To check": is it all still right, and what the listing doesn't say.
class _ToCheck extends StatelessWidget {
  const _ToCheck({required this.listing, required this.refresh});

  final ManagedListing listing;
  final Future<void> Function() refresh;

  Future<void> _confirm(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final repository = context.read<ListingRepository>();
    try {
      await repository.confirm(listing.id);
      showManageMessage(messenger, l10n.manageConfirmed);
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'ManagedFacilityView.confirm',
      );
      showManageMessage(messenger, l10n.manageFailed);
      return;
    }
    await refresh();
  }

  Future<void> _answer(BuildContext context, ListingField field) async {
    final sent = await showListingPartDialog(
      context,
      listing: listing,
      part: ListingPart.of(field),
    );
    if (sent && context.mounted) await refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final confirmed = listing.confirmedAt;
    final isDue = confirmed == null ||
        DateTime.now().difference(confirmed) >
            ManagedFacilityView._confirmEvery;
    final unanswered = listing.unanswered;
    final note = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final rows = [
      if (isDue)
        TextAndButton(
          text: Text(l10n.manageStillRight, style: theme.textTheme.bodyLarge),
          button: OutlinedButton(
            onPressed: () => _confirm(context),
            child: Text(l10n.manageStillRightYes),
          ),
        ),
      for (final field in unanswered)
        TextAndButton(
          text: Text(
            ListingText.label(l10n, field),
            style: theme.textTheme.bodyLarge,
          ),
          button: Tooltip(
            message: l10n.manageAddTo(ListingText.label(l10n, field)),
            child: OutlinedButton(
              onPressed: () => _answer(context, field),
              child: Text(field.isAnswer ? l10n.manageAnswer : l10n.manageAdd),
            ),
          ),
        ),
    ];
    return ManageCard(
      title: l10n.manageToCheck,
      children: [
        if (rows.isEmpty)
          Text(l10n.manageNothingToCheck, style: theme.textTheme.bodyLarge),
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) const Divider(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: row,
          ),
        ],
        if (confirmed != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              l10n.manageLastConfirmed(
                FacilityText.date(l10n, confirmed.toLocal()),
              ),
              style: note,
            ),
          ),
      ],
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.listing, required this.refresh});

  final ManagedListing listing;
  final Future<void> Function() refresh;

  Future<void> _takeBack(BuildContext context, ListingEdit edit) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final repository = context.read<ListingRepository>();
    try {
      final done = await repository.withdraw(edit.id);
      showManageMessage(
        messenger,
        done ? l10n.manageTakenBack : l10n.manageTakeBackLate,
      );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'ManagedFacilityView.withdraw',
      );
      showManageMessage(messenger, l10n.manageFailed);
      return;
    }
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ManageCard(
      title: l10n.manageWaiting,
      children: [
        for (final edit in listing.pending) ...[
          const SizedBox(height: AppSpacing.md),
          _EditRow(
            edit: edit,
            // A colleague's edit is theirs to take back.
            button: edit.isMine
                ? Tooltip(
                    message: l10n.manageTakeBackEdit(
                      ListingText.label(l10n, edit.field),
                    ),
                    child: TextButton(
                      onPressed: () => _takeBack(context, edit),
                      child: Text(l10n.manageTakeBack),
                    ),
                  )
                : null,
          ),
        ],
      ],
    );
  }
}

class _Decided extends StatelessWidget {
  const _Decided({required this.edits});

  final List<ListingEdit> edits;

  @override
  Widget build(BuildContext context) => ManageCard(
        title: AppLocalizations.of(context)!.manageDecided,
        children: [
          for (final edit in edits) ...[
            const SizedBox(height: AppSpacing.md),
            _EditRow(edit: edit),
          ],
        ],
      );
}

/// One edit: what it changes, to what, when it was sent, and where it stands.
class _EditRow extends StatelessWidget {
  const _EditRow({required this.edit, this.button});

  final ListingEdit edit;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return TextAndButton(
      text: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final change in ListingText.changes(
            l10n,
            edit.field,
            edit.oldValue,
            edit.newValue,
          )) ...[
            Text(change.label, style: theme.textTheme.titleMedium),
            Text(change.to, style: theme.textTheme.bodyLarge),
          ],
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              EditStatusChip(status: edit.status),
              Text(
                l10n.manageSentOn(
                  FacilityText.date(l10n, edit.createdAt.toLocal()),
                ),
                style: muted,
              ),
            ],
          ),
          if (edit.note case final String note)
            Text(l10n.manageBeaconNote(note), style: muted),
        ],
      ),
      button: button,
    );
  }
}

/// "Temporarily closed", as a switch. It shows what was asked for, so it
/// stays on while that waits for review.
class _ClosureSwitch extends StatelessWidget {
  const _ClosureSwitch({required this.listing, required this.refresh});

  final ManagedListing listing;
  final Future<void> Function() refresh;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final wanted =
        ListingText.parseClosure(listing.draft(ListingField.closure));
    final live = ListingText.parseClosure(listing.values[ListingField.closure]);
    final isWaiting = !ListingInput.isSame(
      ListingField.closure,
      listing.draft(ListingField.closure),
      listing.values[ListingField.closure],
    );
    final isPermanent = wanted?.isPermanent ?? false;

    /// Turning it on or off opens the form, where a date can be added and
    /// nothing is sent before "Send for review".
    Future<void> open({bool closed = false}) async {
      final sent = await showListingPartDialog(
        context,
        listing: listing,
        part: ListingPart.status,
        closed: closed,
      );
      if (sent && context.mounted) await refresh();
    }

    return ManageCard(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            isPermanent
                ? l10n.statusPermanentlyClosed
                : l10n.statusTemporarilyClosed,
          ),
          subtitle: Text(
            isWaiting
                ? l10n.manageWaitingValue(ListingText.closure(l10n, wanted))
                : live == null
                    ? l10n.manageClosureHint
                    : ListingText.closure(l10n, live),
          ),
          value: wanted != null,
          onChanged: (on) => open(closed: on),
        ),
      ],
    );
  }
}

import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/section_header.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/presentation/providers/listing_access_provider.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_card.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Profile's rows for managers and for the Beacon team. Nothing at all for
/// everybody else.
class ProfileManageSections extends StatelessWidget {
  const ProfileManageSections({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final provider = context.watch<ListingAccessProvider>();
    final access = provider.access;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (provider.hasFailed)
          _Section(
            title: l10n.manageFacilities,
            rows: [
              ListTile(
                leading: const Icon(Icons.cloud_off_outlined),
                title: Text(l10n.manageAccessFailed),
                subtitle: Text(l10n.mapRetry),
                onTap: provider.refresh,
              ),
            ],
          ),
        if (access.isBeaconAdmin)
          _Section(
            title: l10n.manageTeam,
            rows: [
              _LinkRow(
                icon: Icons.fact_check_outlined,
                label: l10n.reviewTitle,
                route: AppRoutes.editReviews,
                waiting: access.waitingForReview,
              ),
              _LinkRow(
                icon: Icons.how_to_reg_outlined,
                label: l10n.accessRequests,
                route: AppRoutes.accessRequests,
                waiting: access.waitingForAccess,
              ),
              _LinkRow(
                icon: Icons.groups_outlined,
                label: l10n.managersTitle,
                route: AppRoutes.facilityManagers,
              ),
            ],
          ),
        if (access.facilities.isNotEmpty || access.requests.isNotEmpty)
          _Section(
            title: l10n.manageFacilities,
            rows: [
              for (final facility in access.facilities)
                _LinkRow(
                  icon: Icons.local_hospital_outlined,
                  label: facility.name,
                  route: AppRoutes.managedFacility(facility.id),
                  waiting: facility.pending,
                ),
              for (final request in access.requests)
                if (request.isPending)
                  _WaitingRequest(request: request)
                else
                  ListTile(
                    leading: const Icon(Icons.block),
                    title: Text(request.facilityName),
                    subtitle: Text(
                      [
                        l10n.accessDeclined,
                        if (request.note case final String note)
                          l10n.manageBeaconNote(note),
                      ].join('\n'),
                    ),
                  ),
            ],
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title),
          Card(
            margin:
                const EdgeInsets.symmetric(horizontal: AppSpacing.pageGutter),
            child: Column(
              children: [
                for (final (index, row) in rows.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  row,
                ],
              ],
            ),
          ),
        ],
      );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.label,
    required this.route,
    this.waiting = 0,
  });

  final IconData icon;
  final String label;
  final String route;

  /// How many edits or requests wait behind this row.
  final int waiting;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (waiting > 0) ...[
            Badge(
              backgroundColor: scheme.tertiaryText,
              textColor: scheme.surface,
              label: Text(
                '$waiting',
                semanticsLabel:
                    AppLocalizations.of(context)!.manageWaitingCount(waiting),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          const Icon(Icons.chevron_right, size: AppIconSize.md),
        ],
      ),
      onTap: () => context.go(route),
    );
  }
}

/// A request to manage a facility that Beacon hasn't answered. During the
/// call it shows the number to read out.
class _WaitingRequest extends StatelessWidget {
  const _WaitingRequest({required this.request});

  final AccessRequest request;

  Future<void> _showNumber(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<ListingAccessProvider>();
    await provider.refresh();
    if (provider.hasFailed) {
      showManageMessage(messenger, l10n.manageFailed);
    } else if (provider.access.waitingFor(request.facilityId)
        case final AccessRequest now when now.number == null) {
      showManageMessage(messenger, l10n.accessNoNumberYet);
    }
  }

  Future<void> _withdraw(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final repository = context.read<ListingRepository>();
    final provider = context.read<ListingAccessProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.requestWithdrawTitle),
        content: Text(l10n.requestWithdrawBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: AppTheme.destructiveFilledButton(context),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.requestWithdraw),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    try {
      final done = await repository.withdrawRequest(request.id);
      showManageMessage(
        messenger,
        done ? l10n.requestWithdrawn : l10n.requestNoLongerPending,
      );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'ProfileManageSections._withdraw',
      );
      showManageMessage(messenger, l10n.requestWithdrawFailed);
    }
    await provider.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final hasNumber = request.number != null;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            hasNumber
                ? l10n.accessNumber(request.spokenNumber)
                : l10n.accessPending(request.facilityName),
            style: hasNumber
                ? theme.textTheme.headlineSmall
                : theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            hasNumber
                ? l10n.accessNumberHint(request.facilityName)
                : l10n.accessPendingHint,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (!hasNumber)
                OutlinedButton(
                  onPressed: () => _showNumber(context),
                  child: Text(l10n.accessShowNumber),
                ),
              Tooltip(
                message: l10n.accessWithdrawFrom(request.facilityName),
                child: TextButton(
                  onPressed: () => _withdraw(context),
                  child: Text(l10n.requestWithdraw),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

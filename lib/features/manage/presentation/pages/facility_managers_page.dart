import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_card.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_loader.dart';
import 'package:beacon_app/features/manage/presentation/widgets/team_only.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Everyone who can edit a facility, for the Beacon team to end that when
/// somebody leaves. Beacon Admins themselves are only added in the database.
class FacilityManagersPage extends StatelessWidget {
  const FacilityManagersPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.managersTitle),
        ),
        body: const TeamOnly(child: FacilityManagersView()),
      );
}

/// [FacilityManagersPage] without its bar, to stand beside a list.
class FacilityManagersView extends StatelessWidget {
  const FacilityManagersView({super.key});

  Future<void> _remove(
    BuildContext context,
    FacilityManager manager,
    Future<void> Function() reload,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final repository = context.read<ListingRepository>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.managersRemoveTitle(manager.label)),
        content: Text(l10n.managersRemoveBody(manager.facilityName)),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: AppTheme.destructiveFilledButton(context),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.managersRemoveYes),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    try {
      await repository.removeManager(manager);
      showManageMessage(messenger, l10n.managersRemoved);
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'FacilityManagersView._remove',
      );
      showManageMessage(messenger, l10n.manageFailed);
      return;
    }
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final repository = context.read<ListingRepository>();
    return ManageLoader<List<FacilityManager>>(
      load: repository.managers,
      failedTitle: l10n.managersFailed,
      errorContext: 'FacilityManagersView.load',
      builder: (context, managers, reload) => [
        if (managers.isEmpty)
          ManageMessage(
            icon: Icons.groups_outlined,
            title: l10n.managersNone,
            message: l10n.accessRequestsNoneHint,
          ),
        for (final manager in managers)
          ContentWidth(
            child: ListTile(
              title: Text(manager.facilityName),
              subtitle: Text(
                [
                  manager.label,
                  if (manager.name != null && manager.email != null)
                    manager.email!,
                  l10n.managersSince(
                    FacilityText.date(l10n, manager.addedAt.toLocal()),
                  ),
                ].join('\n'),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.person_remove_outlined),
                tooltip:
                    l10n.managersRemove(manager.label, manager.facilityName),
                onPressed: () => _remove(context, manager, reload),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xxxl),
      ],
    );
  }
}

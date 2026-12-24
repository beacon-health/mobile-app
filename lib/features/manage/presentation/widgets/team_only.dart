import 'package:beacon_app/features/manage/presentation/providers/listing_access_provider.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_loader.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Shows [child] to the Beacon team, and anyone else who opens the address
/// that it isn't for them. The database refuses them anyway; this is so they
/// don't meet that as an error.
class TeamOnly extends StatefulWidget {
  const TeamOnly({super.key, required this.child});

  final Widget child;

  @override
  State<TeamOnly> createState() => _TeamOnlyState();
}

class _TeamOnlyState extends State<TeamOnly> {
  /// Someone who reloads the page gets here before the app knows who they are.
  late final Future<void> _checked =
      context.read<ListingAccessProvider>().refresh();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final provider = context.watch<ListingAccessProvider>();
    if (provider.access.isBeaconAdmin) return widget.child;
    return FutureBuilder<void>(
      future: _checked,
      builder: (context, check) {
        if (check.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.hasFailed) {
          return ManageMessage(
            icon: Icons.cloud_off_outlined,
            title: l10n.reviewLoadFailed,
            message: l10n.commonCheckConnection,
            action: FilledButton(
              onPressed: provider.refresh,
              child: Text(l10n.mapRetry),
            ),
          );
        }
        return ManageMessage(
          icon: Icons.lock_outline,
          title: l10n.reviewNotTeam,
          message: l10n.reviewNotTeamHint,
        );
      },
    );
  }
}

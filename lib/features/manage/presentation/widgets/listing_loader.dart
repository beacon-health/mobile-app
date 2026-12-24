import 'package:beacon_app/features/manage/data/listing_drafts.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/presentation/providers/listing_access_provider.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_loader.dart';
import 'package:beacon_app/features/manage/presentation/widgets/submit_changes.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Loads one facility for its manager, with the changes they haven't
/// submitted, and keeps "Submit for review" at the bottom while there are any.
class ListingLoader extends StatelessWidget {
  const ListingLoader({
    super.key,
    required this.facilityId,
    required this.errorContext,
    required this.builder,
  });

  final String facilityId;

  /// Names the page in an error report.
  final String errorContext;

  /// Builds the page's sections. Call [refresh] after changing something at
  /// Beacon: it loads this page again, and the counts on Profile.
  final List<Widget> Function(
    BuildContext context,
    ManagedListing listing,
    Future<void> Function() refresh,
  ) builder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final repository = context.read<ListingRepository>();
    final access = context.read<ListingAccessProvider>();
    final drafts = ListingDrafts();
    return ListenableBuilder(
      listenable: drafts,
      builder: (context, _) => ManageLoader<ManagedListing?>(
        load: () async {
          await drafts.load(facilityId);
          return await repository.listing(facilityId);
        },
        failedTitle: l10n.manageLoadFailed,
        errorContext: errorContext,
        builder: (context, listing, reload) => listing == null
            ? const [NotYourFacility()]
            : builder(context, drafts.applyTo(listing), () async {
                await reload();
                await access.refresh();
              }),
        footer: (context, listing, reload) {
          if (listing == null) return null;
          final current = drafts.applyTo(listing);
          if (current.unsent.isEmpty) return null;
          return SubmitBar(
            listing: current,
            onSubmitted: () async {
              await reload();
              await access.refresh();
            },
          );
        },
      ),
    );
  }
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

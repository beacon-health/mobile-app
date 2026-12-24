import 'dart:async';

import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/core/widgets/empty_state.dart';
import 'package:beacon_app/features/manage/presentation/providers/listing_access_provider.dart';
import 'package:beacon_app/features/map/data/facility_repository.dart';
import 'package:beacon_app/features/map/data/search_limit_exception.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/pages/facility_details_page.dart';
import 'package:beacon_app/features/map/presentation/services/facility_actions_service.dart';
import 'package:beacon_app/features/map/presentation/services/url_launcher_service.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// A facility's own address. The map hands over the [facility] it already
/// has; someone arriving by link, or reloading the page, has only the id, and
/// the rest is looked up here.
class PlacePage extends StatefulWidget {
  const PlacePage({super.key, required this.facilityId, this.facility});

  final String facilityId;
  final Facility? facility;

  @override
  State<PlacePage> createState() => _PlacePageState();
}

class _PlacePageState extends State<PlacePage> {
  late Facility? _facility = widget.facility;
  bool _isLoading = false;

  /// Why the last load failed, or null.
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (_facility == null) unawaited(_load());
  }

  Future<void> _load() async {
    final repository = context.read<FacilityRepositoryBase>();
    final recents = context.read<RecentFacilitiesService>();
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final facility = await repository.getFacilityById(widget.facilityId);
      if (facility != null) recents.addFacility(facility);
      if (!mounted) return;
      setState(() {
        _facility = facility;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(e, stackTrace, context: 'PlacePage._load');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e;
      });
    }
  }

  /// The way out for someone who arrived by link, with no screen beneath.
  Widget? _buildLeading() {
    if (Navigator.of(context).canPop()) return null;
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: _leave,
    );
  }

  /// To the map, or to the first screen for someone new to Beacon.
  void _leave() => context.go(
        ZipCodeService().hasCompletedOnboarding
            ? AppRoutes.map
            : AppRoutes.start,
      );

  /// "Are you a facility admin?", or for one, the way to their dashboard.
  ({String lead, String action, VoidCallback onTap})? _buildManageLink(
    Facility facility,
  ) {
    final provider = context.watch<ListingAccessProvider>();
    if (!provider.isAvailable) return null;
    final l10n = AppLocalizations.of(context)!;
    if (provider.access.manages(facility.id)) {
      return (
        lead: l10n.accessManageLead,
        action: l10n.accessManageAction,
        onTap: () => context.go(AppRoutes.managedFacility(facility.id)),
      );
    }
    if (provider.access.waitingFor(facility.id) != null) {
      return (
        lead: l10n.accessWaitingLead,
        action: l10n.accessWaitingAction,
        onTap: () => context.go(AppRoutes.profile),
      );
    }
    return (
      lead: l10n.accessAskLead,
      action: l10n.accessAskAction,
      onTap: () => FacilityActionsService.askToManage(context, facility),
    );
  }

  @override
  Widget build(BuildContext context) {
    final facility = _facility;
    if (facility != null) {
      return FacilityDetailsPage(
        facility: facility,
        leading: _buildLeading(),
        origin: FacilityActionsService.distanceOrigin,
        onToggleFavorite: () =>
            FacilityActionsService.toggleFavorite(context, facility.id),
        onLaunchUrl: (url) => UrlLauncherService.launchUrlString(url, context),
        onRate: () => FacilityActionsService.rate(context, facility),
        onSubmitCorrection: () =>
            FacilityActionsService.correct(context, facility),
        manageLink: _buildManageLink(facility),
      );
    }

    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(leading: _buildLeading()),
      body: Center(
        child: _isLoading
            ? const CircularProgressIndicator()
            : SingleChildScrollView(
                child: _error != null
                    ? EmptyState(
                        icon: Icons.cloud_off_outlined,
                        title: l10n.placeLoadFailed,
                        message: SearchLimitException.messageFor(
                          _error,
                          l10n,
                          otherwise: l10n.commonCheckConnection,
                        ),
                        action: FilledButton(
                          onPressed: _load,
                          child: Text(l10n.mapRetry),
                        ),
                      )
                    : EmptyState(
                        icon: Icons.location_off_outlined,
                        title: l10n.placeNotFound,
                        message: l10n.placeNotFoundDetail,
                        action: FilledButton(
                          onPressed: _leave,
                          child: Text(l10n.placeNotFoundAction),
                        ),
                      ),
              ),
      ),
    );
  }
}

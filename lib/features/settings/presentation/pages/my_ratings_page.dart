import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/facility_feedback_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/core/widgets/empty_state.dart';
import 'package:beacon_app/core/widgets/facility_rating_dialog.dart';
import 'package:beacon_app/features/map/data/search_limit_exception.dart';
import 'package:beacon_app/features/map/data/supabase_facility_service.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// The user's submitted ratings, editable in place. Rows store only a
/// `facility_id`, so names are resolved by id from the view.
class MyRatingsPage extends StatefulWidget {
  const MyRatingsPage({super.key, this.feedbackService});

  /// Where the ratings come from. Defaults to the real service; tests pass
  /// one that answers without a database.
  final FacilityFeedbackService? feedbackService;

  @override
  State<MyRatingsPage> createState() => _MyRatingsPageState();
}

class _MyRatingsPageState extends State<MyRatingsPage> {
  late final FacilityFeedbackService _feedbackService =
      widget.feedbackService ?? FacilityFeedbackService();
  final SupabaseFacilityService _facilityService = SupabaseFacilityService();

  bool _loading = true;

  /// Why the last load failed, or null.
  Object? _error;
  List<FacilityFeedbackEntry> _entries = const [];

  /// facility_id → resolved facility (for display + the edit dialog).
  Map<String, Facility> _facilitiesById = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final entries = await _feedbackService.getMine();
      final ids = entries.map((e) => e.facilityId).toSet().toList();
      final facilities = await _facilityService.getFacilitiesByIds(ids);
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _facilitiesById = {for (final f in facilities) f.id: f};
        _error = null;
        _loading = false;
      });
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'MyRatingsPage._load',
      );
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  /// Returns the resolved facility for [entry], or a minimal placeholder so the
  /// row still renders (and stays editable/removable) if the facility dropped
  /// out of the dataset.
  Facility _facilityFor(FacilityFeedbackEntry entry) {
    return _facilitiesById[entry.facilityId] ??
        Facility(
          id: entry.facilityId,
          name: 'Facility',
          description: '',
          location: const LatLng(0, 0),
          address: '',
          city: '',
          state: '',
        );
  }

  Future<void> _edit(FacilityFeedbackEntry entry) async {
    await showFacilityRatingDialog(context, facility: _facilityFor(entry));
    // The dialog may have updated or removed the entry — refresh.
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.settingsYourRatings),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _error != null || _entries.isEmpty
                  ? _buildMessage(
                      _error != null ? _failedState() : _emptyState())
                  : ListView.separated(
                      itemCount: _entries.length,
                      separatorBuilder: (_, __) =>
                          const ContentWidth(child: Divider(height: 1)),
                      itemBuilder: (context, i) => ContentWidth(
                        child: _buildRow(_entries[i]),
                      ),
                    ),
            ),
    );
  }

  Widget _buildRow(FacilityFeedbackEntry entry) {
    final facility = _facilityFor(entry);
    final theme = Theme.of(context);
    final accent = entry.isThumbsUp
        ? theme.colorScheme.primary
        : theme.colorScheme.tertiary;
    final date = entry.visitedOn ?? entry.submittedAt;
    final subtitle = [
      if (entry.tags.isNotEmpty) entry.tags.join(', '),
      if (date != null)
        AppLocalizations.of(context)!.ratingsVisitedOn(
          MaterialLocalizations.of(context).formatMediumDate(date),
        ),
    ].join(' · ');

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: accent.tintStrong,
        child: Icon(
          entry.isThumbsUp ? Icons.thumb_up : Icons.thumb_down,
          color: accent,
          size: AppIconSize.md,
        ),
      ),
      title: Text(
        facility.name,
        style: theme.textTheme.titleMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
      trailing: const Icon(Icons.edit_outlined, size: AppIconSize.md),
      onTap: () => _edit(entry),
    );
  }

  Widget _emptyState() => EmptyState(
        icon: Icons.thumbs_up_down_outlined,
        title: AppLocalizations.of(context)!.ratingsEmptyTitle,
        message: AppLocalizations.of(context)!.ratingsEmptyHint,
      );

  Widget _failedState() => EmptyState(
        icon: Icons.cloud_off_outlined,
        title: AppLocalizations.of(context)!.ratingsLoadFailed,
        message: SearchLimitException.messageFor(
          _error,
          AppLocalizations.of(context)!,
          otherwise: AppLocalizations.of(context)!.commonCheckConnection,
        ),
        action: FilledButton(
          onPressed: _load,
          child: Text(AppLocalizations.of(context)!.mapRetry),
        ),
      );

  Widget _buildMessage(Widget message) {
    // Wrapped in a scroll view so RefreshIndicator still works when empty.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: message),
        ),
      ),
    );
  }
}

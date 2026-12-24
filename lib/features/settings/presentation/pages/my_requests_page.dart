import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/facility_request_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/core/widgets/empty_state.dart';
import 'package:beacon_app/core/widgets/facility_correction_dialog.dart';
import 'package:beacon_app/core/widgets/facility_request_dialog.dart';
import 'package:beacon_app/core/widgets/tag_chip.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Lists the requests and corrections the signed-in user has submitted, with
/// their review status. Tapping one that is still pending opens it to edit or
/// withdraw. Mirrors the Your Ratings page.
class MyRequestsPage extends StatefulWidget {
  const MyRequestsPage({super.key, this.requestService});

  /// Where the requests come from. Defaults to the real service; tests pass
  /// one that answers without a database.
  final FacilityRequestService? requestService;

  @override
  State<MyRequestsPage> createState() => _MyRequestsPageState();
}

class _MyRequestsPageState extends State<MyRequestsPage> {
  late final FacilityRequestService _requestService =
      widget.requestService ?? FacilityRequestService();

  bool _loading = true;
  bool _failed = false;
  List<FacilityRequestEntry> _entries = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final entries = await _requestService.getMine();
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _failed = false;
        _loading = false;
      });
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'MyRequestsPage._load',
      );
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _newRequest() async {
    await showFacilityRequestDialog(context);
    if (mounted) await _load();
  }

  Future<void> _edit(FacilityRequestEntry entry) async {
    if (entry.isCorrection) {
      await showEditCorrectionDialog(
        context,
        editing: entry,
        requestService: _requestService,
      );
    } else {
      await showFacilityRequestDialog(
        context,
        editing: entry,
        requestService: _requestService,
      );
    }
    // Saved, withdrawn, or reviewed in the meantime: show what it is now.
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.settingsYourRequests),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: AppLocalizations.of(context)!.mapRequestFacility,
            onPressed: _newRequest,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _failed || _entries.isEmpty
                  ? _buildMessage(_failed ? _failedState() : _emptyState())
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

  /// Status color, in the shade that reads as text: pending and withdrawn →
  /// secondary (gray), approved → green, rejected → bittersweet.
  Color _statusColor(String status) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      'approved' => scheme.primaryText,
      'rejected' => scheme.tertiaryText,
      _ => scheme.secondary,
    };
  }

  Widget _buildRow(FacilityRequestEntry entry) {
    final color = _statusColor(entry.status);
    final l10n = AppLocalizations.of(context)!;
    final created = entry.createdAt;
    final parts = [
      if (entry.reportedClosed)
        l10n.requestTypeClosure
      else if (entry.isCorrection)
        l10n.requestTypeCorrection
      else
        l10n.requestTypeNew,
      if (created != null)
        MaterialLocalizations.of(context).formatMediumDate(created),
    ].where((s) => s.isNotEmpty).join(' · ');

    final theme = Theme.of(context);
    final status = TagChip(
      label: switch (entry.status) {
        'approved' => l10n.requestStatusApproved,
        'rejected' => l10n.requestStatusRejected,
        'withdrawn' => l10n.requestStatusWithdrawn,
        _ => l10n.requestStatusPending,
      },
      color: color,
    );
    // Beside the name, a large status would leave the name no room.
    final stacked = MediaQuery.textScalerOf(context).scale(100) / 100 >= 1.5;
    final details = parts.isEmpty
        ? null
        : Text(
            parts,
            maxLines: stacked ? null : 1,
            overflow: stacked ? null : TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          );
    return ListTile(
      onTap: entry.isPending ? () => _edit(entry) : null,
      leading: CircleAvatar(
        backgroundColor: color.tintStrong,
        child: Icon(
          entry.isCorrection
              ? Icons.edit_note_outlined
              : Icons.add_business_outlined,
          color: color,
          size: AppIconSize.md,
        ),
      ),
      title: Text(
        entry.facilityName,
        style: theme.textTheme.titleMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (details != null) details,
                const SizedBox(height: AppSpacing.xs),
                status,
              ],
            )
          : details,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!stacked) status,
          if (entry.isPending) ...[
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.edit_outlined,
              size: AppIconSize.md,
              semanticLabel: l10n.requestEditTitle,
            ),
          ],
        ],
      ),
    );
  }

  Widget _emptyState() => EmptyState(
        icon: Icons.add_business_outlined,
        title: AppLocalizations.of(context)!.requestsEmptyTitle,
        message: AppLocalizations.of(context)!.requestsEmptyHint,
        action: FilledButton.icon(
          onPressed: _newRequest,
          icon: const Icon(Icons.add, size: AppIconSize.md),
          label: Text(AppLocalizations.of(context)!.mapRequestFacility),
        ),
      );

  Widget _failedState() => EmptyState(
        icon: Icons.cloud_off_outlined,
        title: AppLocalizations.of(context)!.requestsLoadFailed,
        message: AppLocalizations.of(context)!.commonCheckConnection,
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

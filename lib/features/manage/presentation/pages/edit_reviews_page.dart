import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/presentation/listing_text.dart';
import 'package:beacon_app/features/manage/presentation/providers/listing_access_provider.dart';
import 'package:beacon_app/features/manage/presentation/widgets/decline_dialog.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_card.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_loader.dart';
import 'package:beacon_app/features/manage/presentation/widgets/option_chip.dart';
import 'package:beacon_app/features/manage/presentation/widgets/pin_dialog.dart';
import 'package:beacon_app/features/manage/presentation/widgets/review_card.dart';
import 'package:beacon_app/features/manage/presentation/widgets/team_only.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Where the Beacon team approves or declines what managers changed. Nothing
/// a manager sends reaches visitors any other way.
class EditReviewsPage extends StatelessWidget {
  const EditReviewsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context)!.reviewTitle)),
        body: const TeamOnly(child: EditReviewsView()),
      );
}

/// [EditReviewsPage] without its bar, to stand beside a list.
class EditReviewsView extends StatefulWidget {
  const EditReviewsView({super.key});

  @override
  State<EditReviewsView> createState() => _EditReviewsViewState();
}

class _EditReviewsViewState extends State<EditReviewsView> {
  bool _showReviewed = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final repository = context.read<ListingRepository>();
    return ManageLoader<List<ReviewItem>>(
      // A new list for each side, rather than one side's shown as the other's.
      key: ValueKey(_showReviewed),
      load: () => repository.reviewItems(reviewed: _showReviewed),
      failedTitle: l10n.reviewLoadFailed,
      errorContext: 'EditReviewsView.load',
      builder: (context, items, reload) => [
        _buildTabs(l10n),
        if (items.isEmpty)
          ManageMessage(
            icon: Icons.fact_check_outlined,
            title: _showReviewed ? l10n.reviewNoneDone : l10n.reviewNone,
            message: l10n.reviewNoneHint,
          )
        else if (_showReviewed)
          for (final item in items) ReviewedCard(item: item)
        else ...[
          _buildCount(l10n, items.length),
          for (final edits in _byFacility(items))
            ReviewCard(
              // Ticks belong to these edits, and go with them.
              key: ValueKey(edits.map((item) => item.edit.id).join()),
              items: edits,
              onApprove: (chosen) => _approve(chosen, reload),
              onDecline: (chosen) => _decline(chosen, reload),
            ),
        ],
        const SizedBox(height: AppSpacing.xxxl),
      ],
    );
  }

  /// Each facility's edits together, in the order the oldest arrived.
  static Iterable<List<ReviewItem>> _byFacility(List<ReviewItem> items) {
    final groups = <String, List<ReviewItem>>{};
    for (final item in items) {
      groups.putIfAbsent(item.facilityId, () => []).add(item);
    }
    return groups.values;
  }

  Widget _buildTabs(AppLocalizations l10n) => ContentWidth(
        maxWidth: ContentWidth.comparison,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageGutter,
            AppSpacing.md,
            AppSpacing.pageGutter,
            0,
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final (label, reviewed) in [
                (l10n.reviewWaiting, false),
                (l10n.reviewDone, true),
              ])
                OptionChip(
                  label: label,
                  isSelected: _showReviewed == reviewed,
                  onSelected: () => setState(() => _showReviewed = reviewed),
                ),
            ],
          ),
        ),
      );

  Widget _buildCount(AppLocalizations l10n, int count) => ContentWidth(
        maxWidth: ContentWidth.comparison,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageGutter,
            AppSpacing.sm,
            AppSpacing.pageGutter,
            0,
          ),
          child: Text(
            l10n.reviewOldestFirst(count),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      );

  /// Approving is final, so it always goes through the old and new values
  /// once more.
  Future<void> _approve(
    List<ReviewItem> items,
    Future<void> Function() reload,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final pins = <String, LatLng>{};
    for (final item in items) {
      if (item.edit.field != ListingField.address) continue;
      final pin = await showPinDialog(
        context,
        address: ListingText.value(
          l10n,
          ListingField.address,
          item.edit.newValue,
        ),
        start: switch ((item.latitude, item.longitude)) {
          (final double latitude, final double longitude) =>
            LatLng(latitude, longitude),
          _ => LatLng(ZipCodeService().latitude, ZipCodeService().longitude),
        },
      );
      if (pin == null || !mounted) return;
      pins[item.edit.id] = pin;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmUpdateDialog(items: items),
    );
    if (!(confirmed ?? false) || !mounted) return;
    await _decide(items, reload, done: l10n.reviewApproved, (repository, item) {
      final pin = pins[item.edit.id];
      return repository.approve(
        item,
        latitude: pin?.latitude,
        longitude: pin?.longitude,
      );
    });
  }

  Future<void> _decline(
    List<ReviewItem> items,
    Future<void> Function() reload,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final answer = await showDeclineDialog(
      context,
      title: l10n.reviewDeclineTitle(items.length),
    );
    if (answer == null || !mounted) return;
    await _decide(
      items,
      reload,
      done: l10n.reviewDeclined,
      (repository, item) => repository.decline(item, note: answer.note),
    );
  }

  /// Decides [items] one after another, then loads again. If one couldn't be
  /// decided, that is what the reviewer hears about.
  Future<void> _decide(
    List<ReviewItem> items,
    Future<void> Function() reload,
    Future<ReviewResult> Function(ListingRepository, ReviewItem) decide, {
    required String done,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final repository = context.read<ListingRepository>();
    final access = context.read<ListingAccessProvider>();
    String? problem;
    try {
      for (final item in items) {
        problem ??= _problem(l10n, await decide(repository, item));
      }
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'EditReviewsView._decide',
      );
      problem = l10n.manageFailed;
    }
    showManageMessage(messenger, problem ?? done);
    if (mounted) await reload();
    await access.refresh();
  }

  static String? _problem(AppLocalizations l10n, ReviewResult result) =>
      switch (result) {
        ReviewResult.approved || ReviewResult.declined => null,
        ReviewResult.changed => l10n.reviewChanged,
        ReviewResult.notPending => l10n.reviewGone,
        ReviewResult.senderGone => l10n.reviewSenderGone,
        ReviewResult.own => l10n.reviewOwn,
        ReviewResult.needsPin ||
        ReviewResult.wrongNumber ||
        ReviewResult.noNumber =>
          l10n.manageFailed,
      };
}

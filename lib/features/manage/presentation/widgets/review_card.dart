import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/presentation/listing_text.dart';
import 'package:beacon_app/features/manage/presentation/widgets/edit_status_chip.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_card.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// One facility's waiting edits, each beside what is live now. All are ticked
/// to begin with; unticking one leaves it for later.
class ReviewCard extends StatefulWidget {
  const ReviewCard({
    super.key,
    required this.items,
    required this.onApprove,
    required this.onDecline,
  });

  final List<ReviewItem> items;
  final Future<void> Function(List<ReviewItem>) onApprove;
  final Future<void> Function(List<ReviewItem>) onDecline;

  @override
  State<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<ReviewCard> {
  late final Set<String> _ticked = {
    for (final item in widget.items)
      if (!item.isOwn) item.edit.id,
  };
  bool _isBusy = false;

  List<ReviewItem> get _chosen => [
        for (final item in widget.items)
          if (_ticked.contains(item.edit.id)) item,
      ];

  Future<void> _run(Future<void> Function(List<ReviewItem>) decide) async {
    setState(() => _isBusy = true);
    await decide(_chosen);
    if (mounted) setState(() => _isBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final chosen = _chosen.length;
    final canReview = widget.items.any((item) => !item.isOwn);
    final canDecide = !_isBusy && chosen > 0;
    return ManageCard(
      title: widget.items.first.facilityName,
      maxWidth: ContentWidth.comparison,
      children: [
        for (final item in widget.items) ...[
          const Divider(height: AppSpacing.xl),
          _buildItem(l10n, item),
        ],
        if (canReview) ...[
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton(
                onPressed: canDecide ? () => _run(widget.onDecline) : null,
                child: Text(l10n.reviewDecline(chosen)),
              ),
              FilledButton(
                onPressed: canDecide ? () => _run(widget.onApprove) : null,
                child: Text(l10n.reviewApprove(chosen)),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildItem(AppLocalizations l10n, ReviewItem item) {
    final edit = item.edit;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueComparison(
          field: edit.field,
          from: item.liveValue,
          to: edit.newValue,
          fromLabel: l10n.reviewNow,
        ),
        const SizedBox(height: AppSpacing.xs),
        _MutedText(
          l10n.reviewSentBy(
            FacilityText.date(l10n, edit.createdAt.toLocal()),
            switch ((item.senderName, item.senderEmail)) {
              (final String name, final String email) => '$name ($email)',
              (final name, final email) =>
                name ?? email ?? l10n.reviewSenderUnknown,
            },
          ),
        ),
        if (item.hasUnusualCharacters) ManageWarning(l10n.reviewUnusual),
        if (item.hasContactInText) ManageWarning(l10n.reviewContact),
        if (item.isOwn) ManageWarning(l10n.reviewOwn),
      ],
    );
    if (widget.items.length == 1) return details;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _ticked.contains(edit.id),
          semanticLabel: ListingText.label(l10n, edit.field),
          onChanged: item.isOwn || _isBusy
              ? null
              : (ticked) => setState(
                    () => ticked!
                        ? _ticked.add(edit.id)
                        : _ticked.remove(edit.id),
                  ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: details),
      ],
    );
  }
}

/// An edit that was approved or declined, and by whom: the record to look at
/// when a listing turns out wrong.
class ReviewedCard extends StatelessWidget {
  const ReviewedCard({super.key, required this.item});

  final ReviewItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final edit = item.edit;
    return ManageCard(
      title: item.facilityName,
      action: EditStatusChip(status: edit.status),
      maxWidth: ContentWidth.comparison,
      children: [
        const SizedBox(height: AppSpacing.sm),
        ValueComparison(
          field: edit.field,
          from: edit.oldValue,
          to: edit.newValue,
          fromLabel: l10n.reviewBefore,
        ),
        if (item.reviewedAt case final DateTime reviewed)
          _MutedText(
            l10n.reviewReviewedBy(
              FacilityText.date(l10n, reviewed.toLocal()),
              item.reviewerEmail ?? l10n.manageTeam,
            ),
          ),
        if (edit.note case final String note)
          _MutedText(l10n.manageBeaconNote(note)),
      ],
    );
  }
}

/// The value before and after, side by side where there is room.
class ValueComparison extends StatelessWidget {
  const ValueComparison({
    super.key,
    required this.field,
    required this.from,
    required this.to,
    required this.fromLabel,
  });

  final ListingField field;
  final Object? from;
  final Object? to;

  /// What the older value is: live now, or gone.
  final String fromLabel;

  /// Narrower than this, one goes above the other.
  static const double _sideBySide = 420;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final changes = ListingText.changes(l10n, field, from, to);
    final stacked = hasLargeText(context);
    Widget value(String label, String text, {bool isNew = false}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MutedText(label),
            Text(
              text,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: isNew ? FontWeight.w600 : null,
              ),
            ),
          ],
        );
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, change) in changes.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.md),
            Text(change.label, style: theme.textTheme.titleMedium),
            if (stacked || constraints.maxWidth < _sideBySide) ...[
              value(fromLabel, change.from),
              value(l10n.reviewTheirs, change.to, isNew: true),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: value(fromLabel, change.from)),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: value(l10n.reviewTheirs, change.to, isNew: true),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

/// The last look before visitors see it: every old and new value once more.
class ConfirmUpdateDialog extends StatelessWidget {
  const ConfirmUpdateDialog({super.key, required this.items});

  final List<ReviewItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.reviewConfirmTitle),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(items.first.facilityName, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.reviewConfirmBody, style: theme.textTheme.bodyMedium),
          for (final item in items)
            for (final change in ListingText.changes(
              l10n,
              item.edit.field,
              item.liveValue,
              item.edit.newValue,
            )) ...[
              const SizedBox(height: AppSpacing.md),
              Text(change.label, style: theme.textTheme.titleSmall),
              Text(
                l10n.reviewValueNow(change.from),
                style: theme.textTheme.bodyMedium,
              ),
              Text(
                l10n.reviewValueNew(change.to),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.reviewConfirmYes),
        ),
      ],
    );
  }
}

/// Something the reviewer should look at twice.
class ManageWarning extends StatelessWidget {
  const ManageWarning(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.tertiaryText;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber, size: AppIconSize.md, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _MutedText extends StatelessWidget {
  const _MutedText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

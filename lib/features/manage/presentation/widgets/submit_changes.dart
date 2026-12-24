import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/features/manage/data/listing_drafts.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/presentation/listing_text.dart';
import 'package:beacon_app/features/manage/presentation/widgets/change_text.dart';
import 'package:beacon_app/features/manage/presentation/widgets/manage_card.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// At the bottom of a manager's page while [listing] has saved changes: how
/// many, and the button that submits them all.
class SubmitBar extends StatelessWidget {
  const SubmitBar({
    super.key,
    required this.listing,
    required this.onSubmitted,
  });

  final ManagedListing listing;

  /// Loads the listing again.
  final Future<void> Function() onSubmitted;

  Future<void> _submit(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final answer = await showDialog<String>(
      context: context,
      builder: (_) => _SubmitDialog(listing: listing, onSubmitted: onSubmitted),
    );
    if (answer != null) showManageMessage(messenger, answer);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Divider(height: 1),
            ContentWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageGutter,
                  vertical: AppSpacing.md,
                ),
                child: TextAndButton(
                  text: Semantics(
                    // Says that a change was kept, and how many wait.
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.manageUnsentCount(listing.unsent.length),
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          l10n.manageUnsentHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  button: FilledButton(
                    onPressed: () => _submit(context),
                    child: Text(l10n.manageSend),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Everything about to be submitted, old and new, with a way to leave a change
/// out. Closes with what to tell the person, or null when nothing was sent.
class _SubmitDialog extends StatefulWidget {
  const _SubmitDialog({required this.listing, required this.onSubmitted});

  final ManagedListing listing;
  final Future<void> Function() onSubmitted;

  @override
  State<_SubmitDialog> createState() => _SubmitDialogState();
}

class _SubmitDialogState extends State<_SubmitDialog> {
  late final Map<ListingField, Object?> _changes = {...widget.listing.unsent};
  bool _isSending = false;
  bool _hasFailed = false;

  Future<void> _remove(ListingField field) async {
    setState(() => _changes.remove(field));
    if (_changes.isEmpty) Navigator.of(context).pop();
    await ListingDrafts().save(widget.listing.id, {..._changes});
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final repository = context.read<ListingRepository>();
    final id = widget.listing.id;
    setState(() {
      _isSending = true;
      _hasFailed = false;
    });
    try {
      final result = await repository.submit(id, _changes);
      // "Unchanged" can still have dropped an edit that was waiting, so the
      // page loads again whatever the answer. It does so behind this list,
      // and only then are the changes let go: the page never shows neither.
      await widget.onSubmitted();
      await ListingDrafts().save(id, const {});
      if (!mounted) return;
      Navigator.of(context).pop(
        switch (result) {
          SubmitResult.sent => l10n.manageSent,
          SubmitResult.unchanged => l10n.manageUnchanged,
          SubmitResult.notManager => l10n.manageNotYours,
        },
      );
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'SubmitDialog._submit',
      );
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _hasFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_isSending,
      child: AlertDialog(
        title: Text(l10n.manageSubmitTitle),
        scrollable: true,
        content: SizedBox(
          width: ContentWidth.form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.manageSubmitBody, style: theme.textTheme.bodyMedium),
              for (final MapEntry(key: field, :value) in _changes.entries)
                Row(
                  children: [
                    Expanded(
                      child: ChangeText(
                        field: field,
                        from: widget.listing.values[field],
                        to: value,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: l10n.manageRemoveChange(
                        ListingText.label(l10n, field),
                      ),
                      onPressed: _isSending ? null : () => _remove(field),
                    ),
                  ],
                ),
              if (_hasFailed)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.manageFailed,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSending ? null : () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: _isSending ? null : _submit,
            child: Text(l10n.manageSubmit),
          ),
        ],
      ),
    );
  }
}

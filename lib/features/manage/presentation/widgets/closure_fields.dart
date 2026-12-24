import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/map/domain/models/facility_closure.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// "Temporarily closed" and "Permanently closed": two switches, of which one
/// at most is on, and the day a temporary closure ends.
class ClosureFields extends StatelessWidget {
  const ClosureFields(
      {super.key, required this.value, required this.onChanged});

  /// The longest closure the database takes.
  static const Duration _longest = Duration(days: 365);

  /// Null for a facility that is open as usual.
  final FacilityClosure? value;
  final ValueChanged<FacilityClosure?> onChanged;

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final last = tomorrow.add(_longest);
    final current = value?.reopensOn;
    final picked = await showDatePicker(
      context: context,
      firstDate: tomorrow,
      lastDate: last,
      initialDate:
          current == null || current.isBefore(tomorrow) || current.isAfter(last)
              ? tomorrow
              : current,
    );
    if (picked != null) {
      onChanged(FacilityClosure.temporary(reopensOn: picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final closure = value;
    final isPermanent = closure?.isPermanent ?? false;
    final isTemporary = closure != null && !isPermanent;
    final reopens = closure?.reopensOn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.statusTemporarilyClosed),
          subtitle: Text(l10n.manageClosureHint),
          value: isTemporary,
          onChanged: (on) =>
              onChanged(on ? const FacilityClosure.temporary() : null),
        ),
        if (isTemporary) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(l10n.manageReopens),
            subtitle: Text(
              reopens == null
                  ? l10n.commonNotSet
                  : FacilityText.date(l10n, reopens),
            ),
            trailing: reopens == null
                ? const Icon(Icons.chevron_right, size: AppIconSize.md)
                : IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: l10n.manageReopensClear,
                    onPressed: () =>
                        onChanged(const FacilityClosure.temporary()),
                  ),
            onTap: () => _pickDate(context),
          ),
          Text(
            l10n.manageReopensHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const Divider(height: AppSpacing.md),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.statusPermanentlyClosed),
          subtitle: Text(l10n.managePermanentHint),
          value: isPermanent,
          onChanged: (on) =>
              onChanged(on ? const FacilityClosure.permanent() : null),
        ),
      ],
    );
  }
}

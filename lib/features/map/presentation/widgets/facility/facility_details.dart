import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/dashed_vertical_divider.dart';
import 'package:beacon_app/core/widgets/tag_chip.dart';
import 'package:beacon_app/features/map/domain/models/eligibility_model.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/domain/models/visit_facts.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/visit_overview.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Everything a listing says, in sections: the address, a description, "At a
/// glance", services, and hours, then when it was checked and the ways to
/// give feedback. The body of the details page.
class FacilityDetails extends StatelessWidget {
  const FacilityDetails({
    super.key,
    required this.facility,
    this.onRate,
    this.onSubmitCorrection,
    this.manageLink,
  });

  final Facility facility;

  /// Opens the rating flow ("Already visited? Rate your experience"), shown
  /// beneath the details when non-null. Callers gate guests to the sign-in
  /// prompt inside this callback.
  final VoidCallback? onRate;

  /// Opens the "submit corrections" flow ("Incorrect info?"), shown as a row
  /// beneath the rate row when non-null. Callers gate guests.
  final VoidCallback? onSubmitCorrection;

  /// For whoever runs the facility: how to edit this page, or to ask to.
  final ({String lead, String action, VoidCallback onTap})? manageLink;

  /// Whether the app says "Address copied" itself. Android (13 and later)
  /// already shows what was copied, and a second message would repeat it;
  /// iOS shows nothing.
  static bool confirmsCopy(TargetPlatform platform) =>
      platform != TargetPlatform.android;

  bool get _isOpen24_7 {
    return facility.hoursDisplay.toLowerCase().contains('24 hours') ||
        facility.hoursDisplay.toLowerCase().contains('24/7');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (facility.hasAddress) _buildAddressRow(context, facility.address),
        if (facility.description.isNotEmpty) ...[
          const Divider(height: AppSpacing.md),
          Text(facility.description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
        ],
        ..._buildAtAGlanceSection(context, facility),
        ..._buildServicesSection(context, facility),
        const Divider(height: AppSpacing.md),
        _buildHours(context, facility),
        // How fresh all of the above is, where the team has checked it.
        if (facility.lastCheckedAt case final DateTime checked)
          Text(
            l10n.cardLastUpdated(checked.toLocal()),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (onRate != null || onSubmitCorrection != null || manageLink != null)
          const Divider(height: AppSpacing.md),
        // Full width so these don't wrap awkwardly in a narrow column.
        if (onRate != null) ...[
          _buildActionLink(
            context,
            Icons.thumbs_up_down_outlined,
            l10n.cardRatePromptLead,
            l10n.cardRatePromptAction,
            onRate,
          ),
        ],
        if (onSubmitCorrection != null)
          _buildActionLink(
            context,
            Icons.edit_note_outlined,
            l10n.cardCorrectionPromptLead,
            l10n.cardCorrectionPromptAction,
            onSubmitCorrection,
          ),
        if (manageLink case (:final lead, :final action, :final onTap))
          _buildActionLink(
            context,
            Icons.badge_outlined,
            lead,
            action,
            onTap,
          ),
      ],
    );
  }

  /// Full-width tappable "form" action (rate / submit corrections). The [lead]
  /// is bold in the default text color; only the [action] reads as a link
  /// (underlined, in the link color) to flag the submittal route.
  Widget _buildActionLink(
    BuildContext context,
    IconData icon,
    String lead,
    String action,
    VoidCallback? onTap,
  ) {
    final theme = Theme.of(context);
    final link = theme.colorScheme.tertiaryText;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
        child: Row(
          children: [
            Icon(icon, size: AppIconSize.md, color: link),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: lead,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextSpan(
                      text: action,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: link,
                        decoration: TextDecoration.underline,
                        decorationColor: link,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Fewer days than this stay in one column: two beside one reads as a
  /// mistake.
  static const int _minHoursToSplit = 4;

  /// A day's hours, or that it is closed, or that nobody knows: the three
  /// must not look alike.
  String _hoursRange(BuildContext context, OperatingHours h) {
    final l10n = AppLocalizations.of(context)!;
    final range = h.opensAt != null && h.closesAt != null
        ? '${_formatTime(h.opensAt!)} - ${_formatTime(h.closesAt!)}'
        : h.isClosed
            ? l10n.cardHoursClosed
            : l10n.cardHoursUnknown;
    // The source's own words, like a facility's name: not translated.
    return h.note == null ? range : '$range (${h.note})';
  }

  /// The width the longest day and the longest time need side by side, at
  /// the current text size.
  double _widestHoursRow(
      BuildContext context, List<OperatingHours> hours, TextStyle? style) {
    double widest(Iterable<String> texts, TextStyle? style) {
      var width = 0.0;
      for (final text in texts) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        if (painter.width > width) width = painter.width;
        painter.dispose();
      }
      return width;
    }

    return widest(hours.map((h) => _formatDay(h.day)), style) +
        AppSpacing.md +
        widest(
          hours.map((h) => _hoursRange(context, h)),
          style?.copyWith(fontWeight: FontWeight.w400),
        );
  }

  /// A table, so the day column is as wide as its longest name at any text
  /// size and the times stay aligned beside it.
  Widget _buildHoursTable(
      BuildContext context, List<OperatingHours> hours, TextStyle? style) {
    return Table(
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: FlexColumnWidth(),
      },
      children: [
        for (final (index, h) in hours.indexed)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: AppSpacing.md,
                  bottom: AppSpacing.xs,
                ),
                // Named once: a day that closes for lunch has two rows.
                child: Text(
                  index > 0 && hours[index - 1].day == h.day
                      ? ''
                      : _formatDay(h.day),
                  style: style,
                ),
              ),
              Text(
                _hoursRange(context, h),
                style: style?.copyWith(fontWeight: FontWeight.w400),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildHours(BuildContext context, Facility facility) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final style = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );

    final Widget body;
    if (_isOpen24_7) {
      body = Text(
        l10n.cardOpen247,
        style: style?.copyWith(fontWeight: FontWeight.w700),
      );
    } else if (facility.hours.isEmpty) {
      body = Text(
        l10n.cardContactForHours,
        style: style?.copyWith(
          fontWeight: FontWeight.w400,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    } else {
      body = LayoutBuilder(
        builder: (context, constraints) {
          final hours = facility.hours;
          // Side by side when both halves of the week fit, so a short list
          // doesn't leave half the card empty; one column otherwise, as at
          // large text sizes.
          final half = (constraints.maxWidth - AppSpacing.xxl) / 2;
          if (hours.length < _minHoursToSplit ||
              _widestHoursRow(context, hours, style) > half) {
            return _buildHoursTable(context, hours, style);
          }
          final firstColumn = (hours.length + 1) ~/ 2;
          // IntrinsicHeight, so the rule between the columns is as tall as
          // the longer of them.
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildHoursTable(
                      context, hours.sublist(0, firstColumn), style),
                ),
                const DashedVerticalDivider(width: AppSpacing.xxl),
                Expanded(
                  child: _buildHoursTable(
                      context, hours.sublist(firstColumn), style),
                ),
              ],
            ),
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.cardHours, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        body,
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  /// Services block (plain-language summary preferred, chips as fallback).
  /// Returns an empty list when the facility has no service data.
  List<Widget> _buildServicesSection(BuildContext context, Facility facility) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final title = Text(l10n.cardServices, style: theme.textTheme.titleMedium);

    if (facility.servicesSummary != null &&
        facility.servicesSummary!.isNotEmpty) {
      final muted = theme.colorScheme.onSurfaceVariant;
      return [
        const Divider(height: AppSpacing.md),
        title,
        const SizedBox(height: AppSpacing.sm),
        Text(facility.servicesSummary!, style: theme.textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        // Upright, with a mark: italics at this size are the hardest text on
        // the card to read, and this line is a warning.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.auto_awesome_outlined,
              size: AppIconSize.sm,
              color: muted,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                l10n.cardServicesAiDisclaimer,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
      ];
    }
    if (facility.services.isNotEmpty) {
      return [
        const Divider(height: AppSpacing.md),
        title,
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final service in facility.services)
              TagChip(label: service, color: theme.colorScheme.tertiaryText),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
      ];
    }
    return const [];
  }

  /// "At a glance" eligibility chips + summary. Returns an empty list (no
  /// leading divider) when the facility has neither, so it can sit at the top
  /// of the details block without an orphan separator.
  List<Widget> _buildAtAGlanceSection(BuildContext context, Facility facility) {
    final eligibilityChips = _buildEligibilityChips(context, facility);
    final hasSummary = facility.otherEligibilitySummary != null &&
        facility.otherEligibilitySummary!.isNotEmpty;
    final l10n = AppLocalizations.of(context)!;
    final facts = [
      if (VisitFacts.of(facility).whoFor case final String who)
        _buildFactRow(context, VisitIcons.whoFor, l10n.visitWhoFor, who),
      if (facility.eligibility?.incomeLimit case final String limit)
        _buildFactRow(
            context, Icons.payments_outlined, l10n.cardIncomeLimit, limit),
      if (facility.eligibility?.serviceArea case final String area)
        _buildFactRow(context, Icons.map_outlined, l10n.cardServiceArea, area),
    ];
    if (eligibilityChips.isEmpty && !hasSummary && facts.isEmpty) {
      return const [];
    }

    final theme = Theme.of(context);
    return [
      const Divider(height: AppSpacing.md),
      if (eligibilityChips.isNotEmpty || facts.isNotEmpty)
        Text(l10n.cardAtAGlance, style: theme.textTheme.titleMedium),
      if (eligibilityChips.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: eligibilityChips,
        ),
      ],
      for (final fact in facts) ...[
        const SizedBox(height: AppSpacing.sm),
        fact,
      ],
      if (hasSummary) ...[
        const SizedBox(height: AppSpacing.md),
        Text(
          facility.otherEligibilitySummary!,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
      const SizedBox(height: AppSpacing.xs),
    ];
  }

  /// The street address, which a tap copies; the copy icon says so. Pasting
  /// it beats retyping it into a maps app, a message, or a form.
  Widget _buildAddressRow(BuildContext context, String address) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final muted = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      onTapHint: l10n.cardCopyAddress,
      child: InkWell(
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: address));
          if (!context.mounted || !confirmsCopy(Theme.of(context).platform)) {
            return;
          }
          ScaffoldMessenger.maybeOf(context)
            ?..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.cardAddressCopied)));
        },
        borderRadius: AppRadii.smAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizes.minTouchTarget,
          ),
          child: Row(
            children: [
              Icon(Icons.place_outlined, size: AppIconSize.sm, color: muted),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(address, style: theme.textTheme.bodyMedium),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.content_copy_outlined,
                size: AppIconSize.sm,
                color: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A labelled line of free text under the chips ("Income limit: …").
  Widget _buildFactRow(
      BuildContext context, IconData icon, String label, String value) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: AppIconSize.sm, color: theme.colorScheme.secondary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: label + AppLocalizations.of(context)!.labelSeparator,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(text: value),
              ],
            ),
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildEligibilityChips(BuildContext context, Facility facility) {
    final elig = facility.eligibility;
    if (elig == null) return [];

    final chips = <Widget>[];
    final color = Theme.of(context).colorScheme.primaryText;
    void addChip(String label, EligibilityValue value, IconData icon) {
      if (value == EligibilityValue.yes) {
        chips.add(TagChip(label: label, icon: icon, color: color));
      }
    }

    final l10n = AppLocalizations.of(context)!;
    addChip(l10n.chipMedicaid, elig.acceptsMedicaid, Icons.badge_outlined);
    // Never beside "An appointment" under "You'll need".
    if (VisitFacts.of(facility).canWalkIn) {
      addChip(l10n.chipWalkIns, elig.acceptsWalkins, Icons.directions_walk);
    }
    addChip(l10n.chipFree, elig.freeServicesAvailable, Icons.money_off);
    addChip(l10n.chipTelehealth, elig.telehealthAvailable, Icons.videocam);
    addChip(l10n.chipAccessible, elig.wheelchairAccessible, Icons.accessible);
    addChip(l10n.chipSlidingScale, elig.slidingScaleAvailable, Icons.tune);
    addChip(
      l10n.chipOtherLanguages,
      elig.otherLanguages,
      Icons.translate,
    );
    return chips;
  }

  static String _formatTime(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return time;
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts[1];
    final period = hour >= 12 ? 'pm' : 'am';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute$period';
  }

  static String _formatDay(String day) {
    const dayMap = {
      'mon': 'Mon',
      'tue': 'Tue',
      'wed': 'Wed',
      'thu': 'Thu',
      'fri': 'Fri',
      'sat': 'Sat',
      'sun': 'Sun',
    };
    return dayMap[day.toLowerCase()] ?? day;
  }
}

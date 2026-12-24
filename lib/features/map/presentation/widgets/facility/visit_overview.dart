import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/utils/phone_format.dart';
import 'package:beacon_app/features/map/constants/filter_constants.dart';
import 'package:beacon_app/features/map/constants/filter_l10n.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/domain/models/visit_facts.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// "Before you go": what a visitor doesn't need, what they'll need, and what
/// it costs, as short lists, then a way to ask. A heading shows only when
/// there is something under it, and a facility with nothing on file says so.
class VisitOverview extends StatelessWidget {
  const VisitOverview({
    super.key,
    required this.facility,
    required this.onLaunchUrl,
  });

  final Facility facility;
  final Future<void> Function(String) onLaunchUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final facts = VisitFacts.of(facility);
    final outline = theme.colorScheme.cardOutline;

    final groups = [
      if (facts.notNeeded.isNotEmpty)
        _Group(
          title: l10n.visitNotNeeded,
          lines: [
            for (final item in facts.notNeeded)
              _Line(
                icon: VisitIcons.item(item),
                color: theme.colorScheme.primaryText,
                title: item == VisitItem.appointment
                    ? l10n.visitWalkIn
                    : _itemName(l10n, item),
              ),
          ],
        ),
      if (facts.needed.isNotEmpty)
        _Group(
          title: l10n.visitNeeded,
          lines: [
            for (final item in facts.needed)
              _Line(
                icon: VisitIcons.item(item),
                color: theme.colorScheme.secondary,
                title: _itemName(l10n, item),
                detail: switch (item) {
                  VisitItem.appointment => l10n.visitAppointmentHint,
                  VisitItem.proofOfAddress => l10n.eligProofOfResidencyHint,
                  VisitItem.proofOfIncome => l10n.eligProofOfIncomeHint,
                  VisitItem.referral || VisitItem.insurance => null,
                },
                strong: true,
              ),
          ],
        ),
      if (facts.costs.isNotEmpty)
        _Group(
          title: l10n.visitCost,
          lines: [
            for (final cost in facts.costs)
              _Line(
                icon: VisitIcons.cost(cost),
                color: theme.colorScheme.primaryText,
                title: switch (cost) {
                  VisitCost.freeServices => l10n.chipFree,
                  VisitCost.slidingScale => l10n.chipSlidingScale,
                  VisitCost.medicaid => l10n.visitMedicaid,
                },
                detail: cost == VisitCost.slidingScale
                    ? l10n.visitSlidingScaleHint
                    : null,
              ),
          ],
        ),
      if (facts.hasGoodToKnow)
        _Group(
          title: l10n.visitGoodToKnow,
          lines: [
            if (facts.whoFor case final String who)
              _Line(
                icon: VisitIcons.whoFor,
                color: theme.colorScheme.secondary,
                title: l10n.visitWhoFor,
                detail: who,
                strong: true,
              ),
            if (facts.incomeLimit case final String limit)
              _Line(
                icon: Icons.payments_outlined,
                color: theme.colorScheme.secondary,
                title: l10n.cardIncomeLimit,
                detail: limit,
                strong: true,
              ),
            if (facts.serviceArea case final String area)
              _Line(
                icon: Icons.map_outlined,
                color: theme.colorScheme.secondary,
                title: l10n.cardServiceArea,
                detail: area,
                strong: true,
              ),
            if (facts.note case final String note)
              _Line(
                icon: Icons.info_outline,
                color: theme.colorScheme.secondary,
                title: note,
              ),
          ],
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            borderRadius: AppRadii.mdAll,
            border: outline == null ? null : Border.fromBorderSide(outline),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(l10n.visitTitle, style: theme.textTheme.titleLarge),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (groups.isEmpty)
                Text(l10n.visitNothingKnown, style: theme.textTheme.bodyLarge)
              else
                for (final (index, group) in groups.indexed) ...[
                  if (index > 0) const Divider(height: AppSpacing.xl),
                  group,
                ],
            ],
          ),
        ),
        if (_buildAsk(context) case final Widget ask) ask,
      ],
    );
  }

  static String _itemName(AppLocalizations l10n, VisitItem item) =>
      switch (item) {
        VisitItem.appointment => l10n.visitAppointment,
        VisitItem.referral => l10n.eligReferralRequired,
        VisitItem.proofOfAddress => l10n.eligProofOfResidency,
        VisitItem.proofOfIncome => l10n.eligProofOfIncome,
        VisitItem.insurance => l10n.eligInsuranceRequired,
      };

  /// "Not sure if this is for you? Call and ask", or their website for a
  /// facility with no phone. The whole box is the button.
  Widget? _buildAsk(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final website = facility.website ?? '';
    final String action;
    final String url;
    if (facility.phones.isNotEmpty) {
      action = l10n.visitCallAndAsk;
      url = 'tel:${dialablePhone(facility.primaryPhone)}';
    } else if (website.isNotEmpty) {
      action = l10n.visitCheckWebsite;
      url = website;
    } else {
      return null;
    }

    final link = theme.colorScheme.primaryText;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Material(
        color: theme.colorScheme.secondary.tint,
        borderRadius: AppRadii.mdAll,
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: () => onLaunchUrl(url),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.help_outline,
                      size: AppIconSize.lg,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '${l10n.visitNotSure} '),
                            TextSpan(
                              text: action,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: link,
                                decoration: TextDecoration.underline,
                                decorationColor: link,
                              ),
                            ),
                          ],
                        ),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One heading and the lines under it.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.lines});

  final String title;
  final List<_Line> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
        ),
        ...lines,
      ],
    );
  }
}

/// An icon and what it stands for, with an optional line saying more.
class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.color,
    required this.title,
    this.detail,
    this.strong = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? detail;

  /// Sets the title in bold: a thing to act on, with its detail beneath.
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: AppIconSize.lg, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: strong ? FontWeight.w600 : null,
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The same facts in a result row: at most three, each an icon and a word or
/// two, so places can be compared without opening them. Null when there are
/// none.
class VisitFactsLine extends StatelessWidget {
  const VisitFactsLine._(this.facts);

  static VisitFactsLine? of(Facility facility) {
    final facts = VisitFacts.of(facility);
    final hasAny = facts.costs.isNotEmpty ||
        facts.paperCount > 0 ||
        _appointmentKnown(facts);
    return hasAny ? VisitFactsLine._(facts) : null;
  }

  static bool _appointmentKnown(VisitFacts facts) =>
      facts.needed.contains(VisitItem.appointment) || facts.canWalkIn;

  final VisitFacts facts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final cost = facts.costs.firstOrNull;

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        if (cost != null)
          _Fact(
            icon: VisitIcons.cost(cost),
            label: switch (cost) {
              VisitCost.freeServices => l10n.factFreeServices,
              VisitCost.slidingScale => l10n.chipSlidingScale,
              VisitCost.medicaid => l10n.visitMedicaid,
            },
            color: scheme.primaryText,
          ),
        if (facts.canWalkIn)
          _Fact(
            icon: Icons.directions_walk,
            label: l10n.factWalkIn,
            color: scheme.primaryText,
          )
        else if (facts.needed.contains(VisitItem.appointment))
          _Fact(
            icon: VisitIcons.item(VisitItem.appointment),
            label: l10n.factByAppointment,
            color: scheme.secondary,
          ),
        if (facts.paperCount > 0)
          _Fact(
            icon: Icons.description_outlined,
            label: l10n.factBringPapers(facts.paperCount),
            color: scheme.secondary,
          ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: AppIconSize.sm, color: color),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: color,
                ),
          ),
        ),
      ],
    );
  }
}

/// "Not confirmed: Telehealth • Walk-ins": which of the chosen filters this
/// place's listing has no answer for. It is in the results because unknown
/// passes every filter; without this it would look like a match.
class UnconfirmedNote extends StatelessWidget {
  const UnconfirmedNote({super.key, required this.preferences});

  final List<PreferenceRequirement> preferences;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _Fact(
      icon: Icons.help_outline,
      label: l10n.factNotConfirmed(
        preferences.map((p) => p.localizedFact(l10n)).join(' • '),
      ),
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }
}

/// One icon per fact, wherever it shows.
abstract final class VisitIcons {
  static const IconData whoFor = Icons.groups_outlined;

  static IconData item(VisitItem item) => switch (item) {
        VisitItem.appointment => Icons.event_outlined,
        VisitItem.referral => Icons.assignment_ind_outlined,
        VisitItem.proofOfAddress => Icons.home_outlined,
        VisitItem.proofOfIncome => Icons.receipt_long_outlined,
        VisitItem.insurance => Icons.health_and_safety_outlined,
      };

  static IconData cost(VisitCost cost) => switch (cost) {
        VisitCost.freeServices => Icons.attach_money,
        VisitCost.slidingScale => Icons.tune,
        VisitCost.medicaid => Icons.badge_outlined,
      };
}

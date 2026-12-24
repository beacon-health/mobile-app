import 'dart:math' as math;

import 'package:beacon_app/core/services/facility_share_service.dart';
import 'package:beacon_app/core/services/map_launcher_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/utils/phone_format.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Directions, Call, Website, Share — what people came for, directly under
/// the name rather than below the fold. Call and Website appear only when the
/// facility has them. Side by side where every label fits on its line, in rows
/// of two where it doesn't, and stacked at large text sizes.
class FacilityActions extends StatelessWidget {
  const FacilityActions({
    super.key,
    required this.facility,
    required this.onLaunchUrl,
  });

  final Facility facility;
  final Future<void> Function(String) onLaunchUrl;

  /// Least height of the three actions.
  static const double _actionMinHeight = 64;

  void _openDirections(BuildContext context) {
    if (facility.hasAddress) {
      // `address` already carries the city, state, and ZIP. Chooser +
      // remembered preference — neither platform exposes its default map app.
      MapLauncherService.openDirections(context, address: facility.address);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.cardAddressNotAvailable,
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final phone = facility.primaryPhone;
    final hasPhone = phone.isNotEmpty && phone != 'Phone not available';
    final website = facility.website;
    final hasWebsite = website != null && website.isNotEmpty;
    final stacked = MediaQuery.textScalerOf(context).scale(100) / 100 >= 1.5;

    const padding = EdgeInsets.symmetric(
      horizontal: AppSpacing.xs,
      vertical: AppSpacing.sm,
    );
    const minimumSize = Size(0, _actionMinHeight);
    // Set on the button, not the label, so the label keeps the button's own
    // foreground color.
    final textStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
        );
    Widget label(IconData icon, String text, {String? spoken}) => Flex(
          direction: stacked ? Axis.horizontal : Axis.vertical,
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: AppIconSize.lg),
            const SizedBox.square(dimension: AppSpacing.xs),
            Flexible(
              child: Text(
                text,
                semanticsLabel: spoken,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        );

    final actions = [
      FilledButton(
        onPressed: () => _openDirections(context),
        style: FilledButton.styleFrom(
          padding: padding,
          minimumSize: minimumSize,
          textStyle: textStyle,
        ),
        child: label(Icons.directions, l10n.cardDirections),
      ),
      if (hasPhone)
        OutlinedButton(
          onPressed: () => onLaunchUrl('tel:${dialablePhone(phone)}'),
          style: OutlinedButton.styleFrom(
            padding: padding,
            minimumSize: minimumSize,
            textStyle: textStyle,
          ),
          // Read out with the number, and still starting with the word on
          // the button.
          child: label(
            Icons.call,
            l10n.cardCall,
            spoken: l10n.cardCallNumber(formatPhoneForDisplay(phone)),
          ),
        ),
      if (hasWebsite)
        OutlinedButton(
          onPressed: () => onLaunchUrl(website),
          style: OutlinedButton.styleFrom(
            padding: padding,
            minimumSize: minimumSize,
            textStyle: textStyle,
          ),
          child: label(Icons.language, l10n.cardWebsite),
        ),
      // Its own context, so the share sheet can point at the button.
      Builder(
        builder: (context) => OutlinedButton(
          onPressed: () => FacilityShareService.share(context, facility),
          style: OutlinedButton.styleFrom(
            padding: padding,
            minimumSize: minimumSize,
            textStyle: textStyle,
          ),
          child: label(Icons.ios_share, l10n.cardShare),
        ),
      ),
    ];

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, action) in actions.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.sm),
            action,
          ],
        ],
      );
    }

    final widestLabel = _widestWord(
      context,
      textStyle,
      [
        l10n.cardDirections,
        if (hasPhone) l10n.cardCall,
        if (hasWebsite) l10n.cardWebsite,
        l10n.cardShare,
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        bool fits(double gap) {
          final gaps = gap * (actions.length - 1);
          final each = (constraints.maxWidth - gaps) / actions.length;
          return each - padding.horizontal >= widestLabel;
        }

        if (fits(AppSpacing.sm)) return _row(actions, AppSpacing.sm);
        if (fits(AppSpacing.xs)) return _row(actions, AppSpacing.xs);
        final half = (actions.length / 2).ceil();
        return Column(
          children: [
            _row(actions.sublist(0, half), AppSpacing.sm),
            const SizedBox(height: AppSpacing.sm),
            _row(actions.sublist(half), AppSpacing.sm),
          ],
        );
      },
    );
  }

  static Widget _row(List<Widget> actions, double gap) => Row(
        children: [
          for (final (index, action) in actions.indexed) ...[
            if (index > 0) SizedBox(width: gap),
            Expanded(child: action),
          ],
        ],
      );

  /// How wide the longest single word among [labels] is at the person's text
  /// size. A label may wrap between words but never inside one.
  static double _widestWord(
    BuildContext context,
    TextStyle? style,
    List<String> labels,
  ) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widest = 0.0;
    for (final word in labels.expand((label) => label.split(' '))) {
      painter
        ..text = TextSpan(text: word, style: style)
        ..layout();
      widest = math.max(widest, painter.width);
    }
    painter.dispose();
    return widest;
  }
}

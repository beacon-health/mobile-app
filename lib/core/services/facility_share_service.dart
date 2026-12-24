import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/constants/web_address.dart';
import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/utils/phone_format.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Passes a facility on to someone else: a caseworker to a client, a parent to
/// a sitter. Phones, and browsers on phones, show the share sheet; a browser
/// on a computer copies instead, since few have a sheet worth showing.
///
/// What goes out is the name, address, and phone, with a link to the
/// facility's page once [publicWebAddress] is set.
abstract final class FacilityShareService {
  /// Whether sharing copies to the clipboard instead of opening a share sheet.
  static bool copies(TargetPlatform platform, {bool isWeb = kIsWeb}) =>
      isWeb &&
      platform != TargetPlatform.iOS &&
      platform != TargetPlatform.android;

  /// The facility's own page on the site at [site].
  static Uri linkTo(Facility facility, {required Uri site}) =>
      site.resolve(AppRoutes.place(facility.id).substring(1));

  /// What someone needs to get there or call, one per line, then the link when
  /// there is a [site] to link to.
  static String textFor(Facility facility, {Uri? site = publicWebAddress}) {
    final phone = facility.primaryPhone;
    return [
      facility.name,
      if (facility.hasAddress) facility.address,
      if (phone.isNotEmpty && phone != 'Phone not available')
        formatPhoneForDisplay(phone),
      if (site != null) linkTo(facility, site: site).toString(),
    ].join('\n');
  }

  /// Shares [facility]. [context] is the button's own: an iPad points the
  /// sheet at it.
  static Future<void> share(
    BuildContext context,
    Facility facility, {
    bool isWeb = kIsWeb,
    Uri? site = publicWebAddress,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final button = context.findRenderObject();
    final origin = button is RenderBox && button.hasSize
        ? button.localToGlobal(Offset.zero) & button.size
        : null;
    final text = textFor(facility, site: site);

    Future<void> copy() async {
      await Clipboard.setData(ClipboardData(text: text));
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.shareCopied)));
    }

    try {
      if (copies(defaultTargetPlatform, isWeb: isWeb)) {
        await copy();
        return;
      }
      try {
        await SharePlus.instance.share(
          ShareParams(
            text: text,
            subject: facility.name,
            sharePositionOrigin: origin,
            mailToFallbackEnabled: false,
          ),
        );
      } catch (_) {
        // A phone browser without a share sheet can still copy.
        if (!isWeb) rethrow;
        await copy();
      }
    } catch (e, stackTrace) {
      ErrorReporter.instance.report(
        e,
        stackTrace,
        context: 'FacilityShareService.share',
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
    }
  }
}

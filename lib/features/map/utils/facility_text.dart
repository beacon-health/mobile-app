import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/domain/models/open_status.dart';
import 'package:beacon_app/features/map/utils/map_geometry.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';

/// Short lines about a facility, in the reader's language.
abstract final class FacilityText {
  static const double _metersPerMile = 1609.344;
  static const String _separator = ' • ';

  /// The line under a facility's name: "0.4 mi • Health center • Open".
  /// Whatever isn't known is left out. Without an [origin] to measure from,
  /// the city and state stand in for the distance.
  ///
  /// [fullStatus] says until when it is open, where there is room for it.
  static String caption(
    AppLocalizations l10n,
    Facility facility, {
    LatLng? origin,
    DateTime? now,
    bool fullStatus = false,
  }) {
    final place = [facility.city, facility.state]
        .where((part) => part.trim().isNotEmpty)
        .join(', ');
    return [
      if (origin == null)
        place
      else
        distance(l10n, MapGeometry.distanceMeters(origin, facility.location)),
      facility.categoryDetail?.trim() ?? '',
      openStatus(
            l10n,
            OpenStatus.of(facility, now ?? DateTime.now()),
            full: fullStatus,
          ) ??
          '',
    ].where((part) => part.isNotEmpty).join(_separator);
  }

  /// "0.4 mi", "12 mi". Never "0.0 mi", which reads as a mistake.
  static String distance(AppLocalizations l10n, double meters) {
    final miles = meters / _metersPerMile;
    final format = NumberFormat(miles < 9.95 ? '0.0' : '0', l10n.localeName);
    return l10n.distanceMiles(format.format(miles < 0.1 ? 0.1 : miles));
  }

  /// "Open", or with [full] "Open until 6 PM"; "Opens 2 PM"; "Closed". Null
  /// when today's hours aren't known.
  static String? openStatus(
    AppLocalizations l10n,
    OpenStatus status, {
    bool full = false,
  }) =>
      switch (status.state) {
        OpenState.open => full
            ? l10n.statusOpenUntil(time(l10n, status.time!))
            : l10n.statusOpen,
        OpenState.openAllDay => l10n.statusOpenAllDay,
        OpenState.opensToday => l10n.statusOpens(time(l10n, status.time!)),
        OpenState.opensLater => l10n.statusOpensDay(
            _weekday(l10n, status.weekday!),
            time(l10n, status.time!),
          ),
        OpenState.closed => l10n.statusClosed,
        OpenState.temporarilyClosed => switch (status.reopensOn) {
            final DateTime day when full =>
              l10n.statusTemporarilyClosedUntil(date(l10n, day)),
            _ => l10n.statusTemporarilyClosed,
          },
        OpenState.permanentlyClosed => l10n.statusPermanentlyClosed,
        OpenState.unknown => null,
      };

  /// "January 5", with the year when it isn't this one.
  static String date(AppLocalizations l10n, DateTime day) =>
      (day.year == DateTime.now().year
              ? DateFormat.MMMMd(l10n.localeName)
              : DateFormat.yMMMMd(l10n.localeName))
          .format(day);

  /// A 24-hour "HH:mm" as people say it: "6 PM", "5:30 PM", "18:00".
  static String time(AppLocalizations l10n, String hhmm) {
    final parts = hhmm.split(':');
    final at = DateTime(2000, 1, 1, int.parse(parts[0]), int.parse(parts[1]));
    return switch (l10n.localeName) {
      'zh' => DateFormat.Hm('zh').format(at),
      // Spanish as written in the United States: 12-hour, like the signs on
      // the door.
      'es' => _twelveHour('es_US', at),
      _ => _twelveHour(l10n.localeName, at),
    };
  }

  static String _twelveHour(String locale, DateTime at) =>
      (at.minute == 0 ? DateFormat.j(locale) : DateFormat.jm(locale))
          .format(at);

  /// 2024-01-01 was a Monday.
  static String _weekday(AppLocalizations l10n, int weekday) =>
      DateFormat.E(l10n.localeName).format(DateTime(2024, 1, weekday));
}

import 'package:beacon_app/features/map/domain/models/facility_closure.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:flutter/foundation.dart';

/// Where a facility stands against its listed hours at one moment.
enum OpenState {
  /// Open now, until [OpenStatus.time].
  open,

  /// Open around the clock today.
  openAllDay,

  /// Closed now, and opens later today at [OpenStatus.time].
  opensToday,

  /// Closed now, and next opens at [OpenStatus.time] on [OpenStatus.weekday].
  opensLater,

  /// Closed now, with no telling when it next opens.
  closed,

  /// Closed for a while, until [OpenStatus.reopensOn] if anyone has said.
  temporarilyClosed,

  /// Closed for good.
  permanentlyClosed,

  /// Today's hours aren't known, so nothing can be said.
  unknown,
}

/// "Open until 6 PM", "Opens 2 PM", "Closed": the one line about hours that a
/// row and the overview show. Never a guess: a day the source doesn't know, or
/// qualifies ("1st Saturday only"), is [OpenState.unknown] rather than closed,
/// and a later opening is named only when every day before it is known.
@immutable
class OpenStatus {
  const OpenStatus(this.state, {this.time, this.weekday, this.reopensOn});

  final OpenState state;

  /// 24-hour "HH:mm", as [OperatingHours] holds it.
  final String? time;

  /// [DateTime.monday] to [DateTime.sunday], for [OpenState.opensLater].
  final int? weekday;

  /// The day a closure ends, for [OpenState.temporarilyClosed].
  final DateTime? reopensOn;

  static const _days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

  /// [facility]'s status at [moment], which is read in the device's time zone
  /// like the Open now filter.
  factory OpenStatus.of(Facility facility, DateTime moment) {
    // A closure beats the hours, which describe an ordinary week.
    if (facility.closureAt(moment) case final FacilityClosure closure) {
      return closure.isPermanent
          ? const OpenStatus(OpenState.permanentlyClosed)
          : OpenStatus(
              OpenState.temporarilyClosed,
              reopensOn: closure.reopensOn,
            );
    }

    final minutes = moment.hour * 60 + moment.minute;
    final today = _Day.of(facility, moment.weekday);
    final yesterday = _Day.of(facility, _weekdayAfter(moment.weekday, -1));

    // Last night's hours may still be running, whatever today's say.
    for (final range in yesterday.ranges) {
      if (range.runsPastMidnight && minutes <= range.close) {
        return OpenStatus(OpenState.open, time: range.closesAt);
      }
    }
    for (final range in today.ranges) {
      if (range.isAllDay) return const OpenStatus(OpenState.openAllDay);
      if (minutes >= range.open &&
          (range.runsPastMidnight || minutes <= range.close)) {
        return OpenStatus(OpenState.open, time: range.closesAt);
      }
    }
    if (!today.isKnown) return const OpenStatus(OpenState.unknown);

    final next = today.firstOpeningAfter(minutes);
    if (next != null) {
      return OpenStatus(OpenState.opensToday, time: next.opensAt);
    }
    for (var ahead = 1; ahead < DateTime.daysPerWeek; ahead++) {
      final weekday = _weekdayAfter(moment.weekday, ahead);
      final day = _Day.of(facility, weekday);
      if (!day.isKnown) break;
      final opening = day.firstOpeningAfter(-1);
      if (opening != null) {
        return OpenStatus(
          OpenState.opensLater,
          time: opening.opensAt,
          weekday: weekday,
        );
      }
    }
    return const OpenStatus(OpenState.closed);
  }

  static int _weekdayAfter(int weekday, int days) =>
      (weekday - 1 + days) % DateTime.daysPerWeek + 1;

  @override
  bool operator ==(Object other) =>
      other is OpenStatus &&
      other.state == state &&
      other.time == time &&
      other.weekday == weekday &&
      other.reopensOn == reopensOn;

  @override
  int get hashCode => Object.hash(state, time, weekday, reopensOn);

  @override
  String toString() => 'OpenStatus($state, time: $time, weekday: $weekday, '
      'reopensOn: $reopensOn)';
}

/// What is known about one day of the week.
class _Day {
  const _Day(this.ranges, {required this.isKnown});

  factory _Day.of(Facility facility, int weekday) {
    final listed = facility.hours
        .where((h) => h.day.toLowerCase() == OpenStatus._days[weekday - 1]);
    final ranges = [
      for (final h in listed)
        if (h.note == null)
          if (_Range.of(h) case final _Range range) range,
    ];
    return _Day(
      ranges,
      // Every entry has to say something definite: times, or closed.
      isKnown: listed.isNotEmpty &&
          listed.every(
            (h) => h.note == null && (h.isClosed || _Range.of(h) != null),
          ),
    );
  }

  final List<_Range> ranges;
  final bool isKnown;

  _Range? firstOpeningAfter(int minutes) {
    _Range? first;
    for (final range in ranges) {
      if (range.open > minutes && (first == null || range.open < first.open)) {
        first = range;
      }
    }
    return first;
  }
}

class _Range {
  const _Range(this.opensAt, this.closesAt, this.open, this.close);

  static _Range? of(OperatingHours hours) {
    final opensAt = hours.opensAt;
    final closesAt = hours.closesAt;
    if (opensAt == null || closesAt == null) return null;
    final open = _minutes(opensAt);
    final close = _minutes(closesAt);
    if (open == null || close == null) return null;
    return _Range(opensAt, closesAt, open, close);
  }

  final String opensAt;
  final String closesAt;
  final int open;
  final int close;

  static const int _lastMinute = 24 * 60 - 1;

  /// "12:00AM-11:59PM", which is how the source writes 24 hours, or
  /// "12:00AM-12:00AM".
  bool get isAllDay => open == 0 && (close == _lastMinute || close == 0);

  bool get runsPastMidnight => !isAllDay && close <= open;

  static int? _minutes(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return hour * 60 + minute;
  }
}

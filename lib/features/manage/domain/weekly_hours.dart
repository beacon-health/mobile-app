import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:flutter/foundation.dart';

/// What a listing says about one day of the week.
enum DayState { open, closed, unknown }

/// One day in the hours editor. Times are 24-hour "HH:mm", as
/// [OperatingHours] holds them.
@immutable
class DayHours {
  const DayHours({
    this.state = DayState.unknown,
    this.ranges = const [],
    this.note,
  });

  final DayState state;

  /// Opening and closing times, for [DayState.open]. Two for a day that closes
  /// for lunch.
  final List<(String opens, String closes)> ranges;

  /// "1st Saturday only": when the hours hold only some of the time.
  final String? note;

  DayHours copyWith({
    DayState? state,
    List<(String, String)>? ranges,
    String? Function()? note,
  }) =>
      DayHours(
        state: state ?? this.state,
        ranges: ranges ?? this.ranges,
        note: note == null ? this.note : note(),
      );

  @override
  bool operator ==(Object other) =>
      other is DayHours &&
      other.state == state &&
      listEquals(other.ranges, ranges) &&
      other.note == note;

  @override
  int get hashCode => Object.hash(state, Object.hashAll(ranges), note);
}

/// A week of hours, read from and written to the one line the database keeps:
/// "M: 9:00AM-5:00PM, T: Closed, W: U, …". The database refuses any other
/// shape, and [Facility.parseOperatingHours] is what every reader uses, so
/// the two have to agree.
@immutable
class WeeklyHours {
  const WeeklyHours(this.days);

  static const _keys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  static const _sourceKeys = ['M', 'T', 'W', 'Th', 'F', 'Sa', 'Su'];

  /// The most ranges one day can hold.
  static const int maxRanges = 4;

  /// The longest note the database takes.
  static const int maxNote = 80;

  factory WeeklyHours.parse(String? source) {
    final listed = Facility.parseOperatingHours(source ?? '');
    return WeeklyHours([
      for (final key in _keys)
        _day([
          for (final hours in listed)
            if (hours.day == key) hours,
        ]),
    ]);
  }

  static DayHours _day(List<OperatingHours> entries) {
    if (entries.isEmpty) return const DayHours();
    final note = entries.first.note;
    if (entries.first.isClosed) {
      return DayHours(state: DayState.closed, note: note);
    }
    final ranges = [
      for (final entry in entries)
        if ((entry.opensAt, entry.closesAt)
            case (final String opens, final String closes))
          (opens, closes),
    ];
    return DayHours(
      state: ranges.isEmpty ? DayState.unknown : DayState.open,
      ranges: ranges,
      note: note,
    );
  }

  /// Monday first.
  final List<DayHours> days;

  WeeklyHours withDay(int index, DayHours day) =>
      WeeklyHours([...days]..[index] = day);

  /// The database's line, or null when nothing is known about any day.
  String? toSource() {
    if (days.every((day) => day.state == DayState.unknown)) return null;
    return [
      for (final (index, day) in days.indexed)
        '${_sourceKeys[index]}: ${_daySource(day)}',
    ].join(', ');
  }

  static String _daySource(DayHours day) {
    final times = switch (day.state) {
      DayState.open when day.ranges.isNotEmpty => [
          for (final (opens, closes) in day.ranges)
            '${_twelveHour(opens)}-${_twelveHour(closes)}',
        ].join(' & '),
      DayState.closed => 'Closed',
      _ => 'U',
    };
    final note = cleanNote(day.note);
    return note == null ? times : '$times ($note)';
  }

  /// A comma that would read as the start of another day.
  static final RegExp _dayLike = RegExp(r',(?=\s*(?:M|T|W|Th|F|Sa|Su)\s*:)');

  /// [note] without what the line uses to mark its own parts.
  static String? cleanNote(String? note) {
    final cleaned = (note ?? '')
        .replaceAll(RegExp('[()*]'), ' ')
        .replaceAll(_dayLike, ' ')
        .trim();
    if (cleaned.isEmpty) return null;
    return cleaned.length <= maxNote
        ? cleaned
        : cleaned.substring(0, maxNote).trimRight();
  }

  static String _twelveHour(String hhmm) {
    final [hour, minute] = hhmm.split(':');
    final h = int.parse(hour);
    return '${h % 12 == 0 ? 12 : h % 12}:$minute${h < 12 ? 'AM' : 'PM'}';
  }

  @override
  bool operator ==(Object other) =>
      other is WeeklyHours && listEquals(other.days, days);

  @override
  int get hashCode => Object.hashAll(days);
}

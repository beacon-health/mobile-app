import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/domain/models/open_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 2026-10-12 is a Monday.
  OpenStatus at(String operatingHours, int day, int hour, [int minute = 0]) =>
      OpenStatus.of(
        Facility.fromSupabase({
          'id': 'x',
          'facility_name': 'Test',
          'operational': 'Y',
          'operating_hours': operatingHours,
        }),
        DateTime(2026, 10, 11 + day, hour, minute),
      );
  const mon = DateTime.monday;
  const tue = DateTime.tuesday;
  const thu = DateTime.thursday;
  const sun = DateTime.sunday;

  const unknown = OpenStatus(OpenState.unknown);
  const closed = OpenStatus(OpenState.closed);

  test('open, until it closes', () {
    expect(
      at('M: 9:00AM-6:00PM', mon, 10),
      const OpenStatus(OpenState.open, time: '18:00'),
    );
  });

  test('before opening, and over lunch, it opens later today', () {
    const hours = 'M: 9:00AM-12:00PM & 1:00PM-5:00PM';
    expect(
      at(hours, mon, 7),
      const OpenStatus(OpenState.opensToday, time: '09:00'),
    );
    expect(
      at(hours, mon, 10),
      const OpenStatus(OpenState.open, time: '12:00'),
    );
    expect(
      at(hours, mon, 12, 30),
      const OpenStatus(OpenState.opensToday, time: '13:00'),
    );
  });

  test('after closing, it names the next day it opens', () {
    const hours = 'M: 9:00AM-5:00PM, T: Closed, W: Closed, Th: 10:00AM-2:00PM';
    expect(
      at(hours, mon, 18),
      const OpenStatus(OpenState.opensLater, time: '10:00', weekday: thu),
    );
  });

  test('an unknown day in between means no promise about the next one', () {
    expect(at('M: 9:00AM-5:00PM, T: U, W: 9:00AM-5:00PM', mon, 18), closed);
  });

  test('Sunday looks ahead to Monday', () {
    expect(
      at('M: 9:00AM-5:00PM, Su: Closed', sun, 12),
      const OpenStatus(OpenState.opensLater, time: '09:00', weekday: mon),
    );
  });

  test('24 hours a day has no closing time', () {
    const allDay = OpenStatus(OpenState.openAllDay);
    expect(at('M: 12:00AM-11:59PM', mon, 3), allDay);
    expect(at('M: 12:00AM-12:00AM', mon, 23, 59), allDay);
  });

  test('hours past midnight run into the next morning', () {
    const hours = 'M: 8:00PM-6:00AM, T: Closed';
    const open = OpenStatus(OpenState.open, time: '06:00');
    expect(at(hours, mon, 23), open);
    expect(at(hours, tue, 5), open);
    expect(at(hours, tue, 7), closed);
  });

  test('nothing on file, or nothing definite for today, is unknown', () {
    expect(at('N', mon, 10), unknown);
    expect(at('M: U, T: 9:00AM-5:00PM', mon, 10), unknown);
    expect(at('T: 9:00AM-5:00PM', mon, 10), unknown);
    expect(at('M: 9:00AM-5:00PM (1st Monday only)', mon, 10), unknown);
  });

  test('agrees with the Open now filter', () {
    const hours = 'M: 9:00AM-12:00PM & 1:00PM-5:00PM, T: 8:00PM-2:00AM, '
        'W: 12:00AM-11:59PM, Th: 9:00AM-1:00PM (By appointment)';
    final facility = Facility.fromSupabase({
      'id': 'x',
      'facility_name': 'Test',
      'operational': 'Y',
      'operating_hours': hours,
    });
    for (var quarter = 0; quarter < 7 * 24 * 4; quarter++) {
      final moment = DateTime(2026, 10, 12, 0, quarter * 15);
      final state = OpenStatus.of(facility, moment).state;
      expect(
        state == OpenState.open || state == OpenState.openAllDay,
        facility.isOpenAt(moment),
        reason: '$moment',
      );
    }
  });
}

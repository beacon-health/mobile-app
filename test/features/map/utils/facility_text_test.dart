import 'package:beacon_app/features/map/domain/models/facility_closure.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/domain/models/open_status.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/test_facility.dart';

void main() {
  // The app gets these from the Material localizations.
  setUpAll(initializeDateFormatting);

  final en = lookupAppLocalizations(const Locale('en'));
  final es = lookupAppLocalizations(const Locale('es'));
  final zh = lookupAppLocalizations(const Locale('zh'));

  /// Intl puts a no-break space before AM and PM.
  String plain(String? text) =>
      (text ?? '').replaceAll(RegExp('[\u00A0\u202F]'), ' ');

  test('a distance has one decimal up close and none far off', () {
    expect(FacilityText.distance(en, 644), '0.4 mi');
    expect(FacilityText.distance(en, 20), '0.1 mi');
    expect(FacilityText.distance(en, 16050), '10 mi');
    expect(FacilityText.distance(en, 230000), '143 mi');
    expect(FacilityText.distance(zh, 644), '0.4 英里');
  });

  test('open status says when, as briefly as the place allows', () {
    const open = OpenStatus(OpenState.open, time: '18:00');
    expect(FacilityText.openStatus(en, open), 'Open');
    expect(
      plain(FacilityText.openStatus(en, open, full: true)),
      'Open until 6 PM',
    );
    expect(
      plain(
        FacilityText.openStatus(
          en,
          const OpenStatus(OpenState.opensToday, time: '14:30'),
        ),
      ),
      'Opens 2:30 PM',
    );
    expect(
      plain(
        FacilityText.openStatus(
          en,
          const OpenStatus(
            OpenState.opensLater,
            time: '09:00',
            weekday: DateTime.tuesday,
          ),
        ),
      ),
      'Opens Tue 9 AM',
    );
    expect(
      FacilityText.openStatus(en, const OpenStatus(OpenState.closed)),
      'Closed',
    );
    expect(
      FacilityText.openStatus(en, const OpenStatus(OpenState.unknown)),
      isNull,
    );
  });

  test("times follow the reader's language", () {
    expect(plain(FacilityText.time(es, '18:00')), '6 p.m.');
    expect(plain(FacilityText.time(zh, '18:00')), '18:00');
  });

  group('caption', () {
    // 2026-10-12 is a Monday.
    final monday = DateTime(2026, 10, 12, 10);
    final facility = createTestFacility(
      categoryDetail: 'Health center',
      hours: const [
        OperatingHours(day: 'mon', opensAt: '09:00', closesAt: '18:00'),
      ],
    );

    test('is distance, kind of place, then open or not', () {
      expect(
        FacilityText.caption(
          en,
          facility,
          origin: const LatLng(41.8723, -87.6298),
          now: monday,
        ),
        '0.4 mi • Health center • Open',
      );
    });

    test('names the city when there is nowhere to measure from', () {
      expect(
        FacilityText.caption(en, facility, now: monday),
        'Chicago, IL • Health center • Open',
      );
    });

    test('leaves out what is not known', () {
      expect(
        FacilityText.caption(en, createTestFacility(city: '', state: '')),
        '',
      );
    });
  });

  test('a closure is told in place of the hours, with its end if known', () {
    final now = DateTime(2026, 12, 24, 12);
    String? status(FacilityClosure closure, {bool full = true}) =>
        FacilityText.openStatus(
          en,
          OpenStatus.of(createTestFacility(closure: closure), now),
          full: full,
        );
    final until = FacilityClosure.temporary(reopensOn: DateTime(2099, 1, 5));
    expect(status(const FacilityClosure.permanent()), 'Permanently closed');
    expect(status(const FacilityClosure.temporary()), 'Temporarily closed');
    expect(status(until), 'Temporarily closed, reopens January 5, 2099');
    // A row has no room for the date.
    expect(status(until, full: false), 'Temporarily closed');
  });
}

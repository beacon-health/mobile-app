import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/domain/listing_input.dart';
import 'package:beacon_app/features/manage/domain/listing_part.dart';
import 'package:beacon_app/features/manage/domain/weekly_hours.dart';
import 'package:beacon_app/features/manage/presentation/listing_text.dart';
import 'package:beacon_app/features/map/domain/models/facility_closure.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_listings.dart';

/// The shape the database takes for a week, one day at a time.
final RegExp _databaseHours = () {
  const range = '(1[0-2]|[1-9]):[0-5][0-9][AP]M-(1[0-2]|[1-9]):[0-5][0-9][AP]M';
  const day = '(U|Closed|$range( & $range){0,3})( [(][^()*]{1,80}[)])?';
  return RegExp(
    '^M: $day, T: $day, W: $day, Th: $day, F: $day, Sa: $day, Su: $day\$',
  );
}();

void main() {
  setUpAll(initializeDateFormatting);

  group('WeeklyHours', () {
    for (final source in [
      'M: 9:00AM-5:00PM, T: Closed, W: U, Th: Closed, F: Closed, Sa: Closed, Su: Closed',
      'M: 12:00AM-11:59PM, T: 12:00PM-12:00AM, W: U, Th: U, F: U, Sa: U, Su: U',
      'M: 9:00AM-12:00PM & 1:00PM-5:00PM, T: U, W: U, Th: U, F: U, Sa: 9:00AM-1:00PM (1st Saturday, by appointment), Su: U (Call first)',
    ]) {
      test('writes back what it read: $source', () {
        expect(WeeklyHours.parse(source).toSource(), source);
        expect(source, matches(_databaseHours));
      });
    }

    test('a week nobody knows is no hours', () {
      for (final source in [null, '', 'N', 'M: U, T: U, W: U, Th: U, F: U']) {
        expect(WeeklyHours.parse(source).toSource(), isNull);
      }
    });

    test('a note can neither end its day nor start another', () {
      final week = WeeklyHours.parse(null).withDay(
        0,
        const DayHours(
          state: DayState.closed,
          note: 'but (see *below), T: 9:00AM-5:00PM until 3:30',
        ),
      );
      final source = week.toSource()!;
      expect(source, matches(_databaseHours));
      final read = WeeklyHours.parse(source);
      expect(read.days[0].state, DayState.closed);
      expect(read.days[0].note, contains('until 3:30'));
      expect(read.days[1], const DayHours());
    });
  });

  group('ListingInput', () {
    test('phone', () {
      expect(ListingInput.phone('(312) 555-0100'), '312-555-0100');
      expect(ListingInput.phone('+1 312.555.0100 ext. 12'), '312-555-0100 x12');
      for (final bad in ['911', '112-555-0100', 'call me', '312-555-01000']) {
        expect(ListingInput.phone(bad), isNull, reason: bad);
      }
    });

    test('website', () {
      expect(ListingInput.website(' example.org '), 'https://example.org');
      expect(ListingInput.website('http://a.org/x?y=1'), 'http://a.org/x?y=1');
      for (final bad in [
        'example',
        'javascript:alert(1)',
        'ftp://example.org',
        'https://example.org:99/',
        'two words.org',
      ]) {
        expect(ListingInput.website(bad), isNull, reason: bad);
      }
    });

    test('text is one line, or nothing', () {
      expect(ListingInput.text(' a\n b '), 'a b');
      expect(ListingInput.text(' \n '), isNull);
    });

    test('values that say the same are the same', () {
      expect(ListingInput.isSame(ListingField.medicaid, null, 'U'), isTrue);
      expect(ListingInput.isSame(ListingField.phone, null, ''), isTrue);
      expect(
        ListingInput.isSame(
          ListingField.hours,
          'M: 9:00 AM - 5:00 PM',
          'M: 9:00AM-5:00PM, T: U, W: U, Th: U, F: U, Sa: U, Su: U',
        ),
        isTrue,
      );
      expect(
        ListingInput.isSame(
          ListingField.closure,
          const {'kind': 'temporary', 'reopens_on': null},
          const {'kind': 'temporary'},
        ),
        isTrue,
      );
      expect(
        ListingInput.isSame(
          ListingField.closure,
          const {'kind': 'temporary'},
          const {'kind': 'open'},
        ),
        isFalse,
      );
    });
  });

  test('every field belongs to exactly one part of the edit page', () {
    final fields = [for (final part in ListingPart.values) ...part.fields];
    expect(fields, unorderedEquals(ListingField.values));
  });

  test('walk-ins and appointments never contradict each other', () {
    expect(WalkInAnswer.of('Y', 'U'), WalkInAnswer.yes);
    expect(WalkInAnswer.of('Y', 'Y'), WalkInAnswer.byAppointment);
    expect(WalkInAnswer.of('N', 'U'), WalkInAnswer.byAppointment);
    expect(WalkInAnswer.of(null, 'N'), WalkInAnswer.unanswered);
  });

  group('ManagedListing', () {
    test('reads what the database sends, and skips fields it is too old for',
        () {
      final listing = ManagedListing.fromJson(<String, dynamic>{
        'facility_id': 'f1',
        'name': 'Clinic',
        'managers': 2,
        'confirmed_at': null,
        'values': const {
          'phone': null,
          'parking': 'Y',
          'accepts_medicaid': 'Y'
        },
        'edits': [
          for (final field in ['phone', 'parking'])
            {
              'id': field,
              'field': field,
              'old_value': null,
              'new_value': '312-555-0100',
              'status': 'pending',
              'created_at': '2026-12-24T12:00:00Z',
              'mine': true,
            },
        ],
      });
      expect(listing.values.keys, [ListingField.phone, ListingField.medicaid]);
      expect(listing.edits.single.field, ListingField.phone);
      expect(listing.draft(ListingField.phone), '312-555-0100');
    });

    test('asks only for what is missing and not already on its way', () {
      final listing = testListing(
        values: {
          ListingField.phone: null,
          ListingField.website: '',
          ListingField.walkIns: 'U',
          ListingField.appointmentOnly: 'U',
        },
        edits: [testEdit(ListingField.phone, '312-555-0100')],
      );
      expect(listing.unanswered, [
        ListingField.website,
        ListingField.proofOfIncome,
        ListingField.walkIns,
      ]);
    });
  });

  group('ListingText', () {
    final en = lookupAppLocalizations(const Locale('en'));

    test('tells hours day by day', () {
      final changes = ListingText.changes(
        en,
        ListingField.hours,
        'M: 9:00AM-5:00PM, F: 8:00AM-3:00PM',
        'M: 9:00AM-5:00PM, F: 8:00AM-5:00PM',
      );
      // Times are written with a narrow space that doesn't break.
      String plain(String text) => text.replaceAll('\u202f', ' ');
      expect(changes, hasLength(1));
      expect(changes.single.label, 'Friday hours');
      expect(plain(changes.single.from), '8 AM - 3 PM');
      expect(plain(changes.single.to), '8 AM - 5 PM');
    });

    test('a closure survives the trip to the database and back', () {
      for (final closure in [
        null,
        const FacilityClosure.permanent(),
        const FacilityClosure.temporary(),
        FacilityClosure.temporary(reopensOn: DateTime(2027, 1, 5)),
      ]) {
        expect(
          ListingText.parseClosure(ListingText.closureValue(closure)),
          closure,
        );
      }
      expect(
        ListingText.closureValue(
          FacilityClosure.temporary(reopensOn: DateTime(2027, 1, 5)),
        ),
        {'kind': 'temporary', 'reopens_on': '2027-01-05'},
      );
    });

    test('says something for every field, known or not', () {
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = lookupAppLocalizations(locale);
        for (final field in ListingField.values) {
          expect(ListingText.label(l10n, field), isNotEmpty);
          expect(ListingText.value(l10n, field, null), isNotEmpty);
        }
      }
    });
  });
}

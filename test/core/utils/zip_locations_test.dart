import 'dart:typed_data';

import 'package:beacon_app/core/utils/zip_locations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const places = {
    // Close together, far apart, and on both sides of the date line and the
    // prime meridian's sign: what the packing has to survive.
    '99950': (latitude: 55.5427, longitude: -131.4327),
    '00601': (latitude: 18.1806, longitude: -66.7499),
    '00602': (latitude: 18.3623, longitude: -67.1761),
    '60601': (latitude: 41.8853, longitude: -87.6216),
    '60729': (latitude: 41.9000, longitude: -87.6000),
    '96910': (latitude: 13.4443, longitude: 144.7863),
  };
  final list = ZipLocations.encode(places);

  test('finds every ZIP it was given, to the metre', () {
    for (final MapEntry(key: zip, value: place) in places.entries) {
      expect(ZipLocations.find(list, zip), place, reason: zip);
    }
  });

  test('a ZIP not in the list is null, wherever it would have been', () {
    for (final zip in ['00000', '00501', '60602', '60690', '99999', 'abcde']) {
      expect(ZipLocations.find(list, zip), isNull, reason: zip);
    }
  });

  test('an empty list has nothing in it', () {
    expect(ZipLocations.find(Uint8List(0), '60601'), isNull);
  });
}

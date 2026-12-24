import 'dart:typed_data';

/// Where each ZIP code is, as the middle of the area it covers. The list
/// ships with the app (`assets/zip_locations.bin`), so looking a ZIP up needs
/// no network and tells no one where the person lives.
///
/// Built from the US Census Bureau's yearly ZIP Code Tabulation Areas by
/// `tool/build_zip_locations.dart`. Census areas are drawn around homes, so
/// ZIPs that hold only PO boxes, or a single large building, aren't in it.
///
/// Each entry is how far its number is past the one before (one to three
/// bytes, seven bits in each, low bits first), then latitude and longitude in
/// ten-thousandths of a degree (about 11 m), three bytes each.
abstract final class ZipLocations {
  static const String asset = 'assets/zip_locations.bin';

  static const int _scale = 10000;

  /// The middle of [zip], or null when the list doesn't have it.
  static ({double latitude, double longitude})? find(
    Uint8List list,
    String zip,
  ) {
    final wanted = int.tryParse(zip);
    if (wanted == null) return null;

    var at = 0;
    var current = 0;
    int readCoordinate() {
      final value = list[at] | list[at + 1] << 8 | list[at + 2] << 16;
      at += 3;
      return value.toSigned(24);
    }

    while (at < list.length) {
      var shift = 0;
      int byte;
      do {
        byte = list[at++];
        current += (byte & 0x7f) << shift;
        shift += 7;
      } while (byte & 0x80 != 0);

      if (current > wanted) return null;
      if (current == wanted) {
        final latitude = readCoordinate();
        final longitude = readCoordinate();
        return (latitude: latitude / _scale, longitude: longitude / _scale);
      }
      at += 6;
    }
    return null;
  }

  /// Packs [locations] into the form [find] reads.
  static Uint8List encode(
    Map<String, ({double latitude, double longitude})> locations,
  ) {
    final bytes = BytesBuilder();
    void writeCoordinate(double degrees) {
      final value = (degrees * _scale).round();
      bytes.add([value & 0xff, value >> 8 & 0xff, value >> 16 & 0xff]);
    }

    var previous = 0;
    for (final zip in locations.keys.toList()..sort()) {
      final number = int.parse(zip);
      var gap = number - previous;
      previous = number;
      while (gap > 0x7f) {
        bytes.addByte(gap & 0x7f | 0x80);
        gap >>= 7;
      }
      bytes.addByte(gap);
      writeCoordinate(locations[zip]!.latitude);
      writeCoordinate(locations[zip]!.longitude);
    }
    return bytes.toBytes();
  }
}

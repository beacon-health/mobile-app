// Rebuilds assets/zip_locations.bin, the list behind ZIP code entry.
//
//   dart run tool/build_zip_locations.dart <gazetteer.txt>
//
// Give it the text file inside the Census Bureau's yearly "ZIP Code
// Tabulation Areas" gazetteer (census.gov, Geography > Gazetteer Files). It is
// in the public domain. Once a year is plenty: a few dozen ZIPs change.
import 'dart:io';

import 'package:beacon_app/core/utils/zip_locations.dart';

void main(List<String> arguments) {
  if (arguments.length != 1) {
    stderr.writeln('usage: dart run tool/build_zip_locations.dart <file.txt>');
    exit(64);
  }
  final lines = File(arguments.single).readAsLinesSync();
  // Census has used both tabs and bars between columns.
  final separator = lines.first.contains('|') ? '|' : '\t';
  List<String> cells(String line) =>
      [for (final cell in line.split(separator)) cell.trim()];

  final header = cells(lines.first);
  final zipColumn = header.indexOf('GEOID');
  final latitudeColumn = header.indexOf('INTPTLAT');
  final longitudeColumn = header.indexOf('INTPTLONG');
  if ([zipColumn, latitudeColumn, longitudeColumn].contains(-1)) {
    stderr.writeln('Not a gazetteer file. Its columns are: $header');
    exit(65);
  }

  final locations = <String, ({double latitude, double longitude})>{};
  for (final line in lines.skip(1)) {
    if (line.trim().isEmpty) continue;
    final row = cells(line);
    locations[row[zipColumn]] = (
      latitude: double.parse(row[latitudeColumn]),
      longitude: double.parse(row[longitudeColumn]),
    );
  }

  final list = ZipLocations.encode(locations);
  for (final MapEntry(key: zip, value: place) in locations.entries) {
    final found = ZipLocations.find(list, zip);
    if (found == null ||
        (found.latitude - place.latitude).abs() > 0.0001 ||
        (found.longitude - place.longitude).abs() > 0.0001) {
      stderr.writeln('$zip did not survive packing');
      exit(70);
    }
  }
  File(ZipLocations.asset).writeAsBytesSync(list);
  stdout.writeln('${locations.length} ZIP codes, ${list.length} bytes');
}

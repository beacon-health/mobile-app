/// Phones carry Google Maps in the build.
Future<void> loadMapsScript({
  required String languageCode,
  required void Function() onRefused,
}) async {}

/// Where the site lives, ending in a slash. Phones have no such place.
Uri get siteAddress => Uri();

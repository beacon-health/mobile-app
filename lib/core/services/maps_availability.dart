import 'package:flutter/foundation.dart';

/// Whether Google Maps can be drawn at all. Always, on a phone. In a browser
/// it arrives as a separate script, which a blocker or a bad connection can
/// keep out, and building a `GoogleMap` without it throws. Google can also
/// refuse the key once a map is up, which leaves its own error box and a map
/// that no longer knows its zoom.
abstract final class MapsAvailability {
  /// Tells the pages with a map to take it down when Google refuses the key.
  static final ValueNotifier<bool> missing = ValueNotifier(false);

  static bool get isMissing => missing.value;
  static set isMissing(bool value) => missing.value = value;
}

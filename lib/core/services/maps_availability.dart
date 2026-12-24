/// Whether Google Maps can be drawn at all. Always, on a phone. In a browser
/// it arrives as a separate script, which a blocker or a bad connection can
/// keep out, and building a `GoogleMap` without it throws.
abstract final class MapsAvailability {
  /// Set once, at startup, before anything draws a map.
  static bool isMissing = false;
}

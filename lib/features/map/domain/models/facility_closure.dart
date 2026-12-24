import 'package:flutter/foundation.dart';

/// A facility that has closed, for a while or for good, whatever its hours
/// say.
@immutable
class FacilityClosure {
  const FacilityClosure.permanent()
      : isPermanent = true,
        reopensOn = null;

  const FacilityClosure.temporary({this.reopensOn}) : isPermanent = false;

  /// Reads the `closure` and `reopens_on` columns. Null for a place that is
  /// open, and for a kind this version doesn't know.
  static FacilityClosure? fromColumns(Object? kind, Object? reopensOn) =>
      switch (kind) {
        'permanent' => const FacilityClosure.permanent(),
        'temporary' => FacilityClosure.temporary(
            reopensOn:
                reopensOn is String ? DateTime.tryParse(reopensOn) : null,
          ),
        _ => null,
      };

  final bool isPermanent;

  /// The day a temporary closure ends, or null when nobody has said.
  final DateTime? reopensOn;

  /// Whether it still holds at [moment]. A temporary closure ends by itself
  /// on the morning of [reopensOn].
  bool isInEffect(DateTime moment) {
    final reopens = reopensOn;
    return reopens == null || moment.isBefore(reopens);
  }

  @override
  bool operator ==(Object other) =>
      other is FacilityClosure &&
      other.isPermanent == isPermanent &&
      other.reopensOn == reopensOn;

  @override
  int get hashCode => Object.hash(isPermanent, reopensOn);
}

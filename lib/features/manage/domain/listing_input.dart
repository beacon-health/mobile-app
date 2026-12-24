import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/domain/weekly_hours.dart';
import 'package:flutter/foundation.dart';

/// Turns what a manager types into what the database takes.
abstract final class ListingInput {
  static final RegExp _extension =
      RegExp(r'(?:ext\.?|extension|x|#)\s*(\d{1,6})\s*$', caseSensitive: false);

  /// "(312) 555-0100 ext. 12" as "312-555-0100 x12". Null when it isn't a
  /// phone number a visitor in the United States can dial.
  static String? phone(String text) {
    final extension = _extension.firstMatch(text);
    final main = extension == null ? text : text.substring(0, extension.start);
    var digits = main.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 11 && digits.startsWith('1')) {
      digits = digits.substring(1);
    }
    if (!RegExp(r'^[2-9]\d{2}[2-9]\d{6}$').hasMatch(digits)) return null;
    final number = '${digits.substring(0, 3)}-${digits.substring(3, 6)}-'
        '${digits.substring(6)}';
    return extension == null ? number : '$number x${extension.group(1)}';
  }

  static final RegExp _website = RegExp(
    r'^https?://([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,}(/[\x21-\x7E]*)?$',
    caseSensitive: false,
  );

  /// "example.org" as "https://example.org". Null when it isn't an address.
  static String? website(String text) {
    final trimmed = text.trim();
    final url = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    return url.length <= 500 && _website.hasMatch(url) ? url : null;
  }

  static bool isZip(String text) =>
      RegExp(r'^\d{5}(-\d{4})?$').hasMatch(text.trim());

  /// Free text on one line, or null for none.
  static String? text(String text) {
    final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return line.isEmpty ? null : line;
  }

  /// Whether two values say the same, however they are written.
  static bool isSame(ListingField field, Object? a, Object? b) {
    if (field.isAnswer) return (a ?? 'U') == (b ?? 'U');
    if (field == ListingField.hours) {
      return WeeklyHours.parse(a as String?) == WeeklyHours.parse(b as String?);
    }
    if (a is Map && b is Map) {
      return mapEquals(
        {
          for (final e in a.entries)
            if (e.value != null) e.key: e.value
        },
        {
          for (final e in b.entries)
            if (e.value != null) e.key: e.value
        },
      );
    }
    return (a ?? '') == (b ?? '');
  }
}

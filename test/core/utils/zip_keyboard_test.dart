import 'package:beacon_app/core/utils/zip_keyboard.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const full = TextInputType.numberWithOptions(signed: true);

  test('an iPad gets the full keyboard; its number pad covers the field', () {
    expect(zipKeyboardFor(TargetPlatform.iOS, screenShortSide: 744), full);
  });

  test('everything else gets the number pad', () {
    for (final (platform, width, isWeb) in [
      (TargetPlatform.iOS, 402.0, false),
      // An open iPhone Duo.
      (TargetPlatform.iOS, 669.0, false),
      (TargetPlatform.android, 800.0, false),
      (TargetPlatform.iOS, 834.0, true),
    ]) {
      expect(
        zipKeyboardFor(platform, screenShortSide: width, isWeb: isWeb),
        TextInputType.number,
        reason: '$platform at $width',
      );
    }
  });
}

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The keyboard for a ZIP code. An iPad floats its number pad over the field
/// and hides the digits, so it gets the full keyboard opened on its numbers.
TextInputType zipKeyboardFor(
  TargetPlatform platform, {
  required double screenShortSide,
  bool isWeb = kIsWeb,
}) {
  final isIPad = !isWeb &&
      platform == TargetPlatform.iOS &&
      screenShortSide >= _smallestIPadShortSide;
  // On iOS, "signed" is what asks for that keyboard. The field still takes
  // digits only.
  return isIPad
      ? const TextInputType.numberWithOptions(signed: true)
      : TextInputType.number;
}

/// In points: an iPad mini is 744 across, an open iPhone Duo 669.
const double _smallestIPadShortSide = 700;

/// [zipKeyboardFor] the device showing [context]. The screen is measured, not
/// the window, which can be narrow on an iPad.
TextInputType zipKeyboard(BuildContext context) {
  final display = View.of(context).display;
  return zipKeyboardFor(
    defaultTargetPlatform,
    screenShortSide: display.size.shortestSide / display.devicePixelRatio,
  );
}

import 'package:flutter/widgets.dart';

/// From this width up, a window has room for two things side by side: the
/// tabs down the edge, and the map beside its list. A laptop browser, a
/// tablet on its side, and an iPhone Duo opened and turned sideways all
/// clear it. Every upright phone falls below it.
const double wideWindowWidth = 840;

/// Whether the window is wide right now. A browser can be resized, and a
/// folding phone opened, so ask on every build rather than remembering it.
bool isWideWindow(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideWindowWidth;

import 'package:flutter/widgets.dart';

/// From this width up, a window has room for two things side by side: the
/// tabs down the edge, and the map beside its list. A laptop browser, a
/// tablet on its side, and an iPhone Duo opened and turned sideways all
/// clear it. Every upright phone falls below it.
const double wideWindowWidth = 840;

/// From this width up, and tall enough, a window has room for the map with
/// its list underneath: a tablet held upright, or an iPhone Duo opened and
/// held upright. No closed phone is this wide unless it is on its side.
const double mediumWindowWidth = 600;

/// From this width up, a list has room for two columns. An iPad held upright
/// has it; an open iPhone Duo held upright doesn't.
const double twoColumnWidth = 720;

/// Shorter than this, as a phone on its side is, a window can't stack things:
/// a map above a list would leave too little of either.
const double tallWindowHeight = 600;

/// Where the list of places goes in a window.
enum ListPlacement {
  /// Rising over the map from the bottom edge.
  overMap,

  /// In a place of its own under the map.
  belowMap,

  /// In a place of its own beside the map.
  besideMap;

  /// By size alone, never by device: an iPad is all three, depending on how
  /// it is held and what it shares its screen with.
  static ListPlacement forWindow(Size window) {
    if (window.width >= wideWindowWidth) return besideMap;
    if (window.width < mediumWindowWidth) return overMap;
    return window.height >= tallWindowHeight ? belowMap : besideMap;
  }
}

/// Whether the window is wide right now. A browser can be resized, and a
/// folding phone opened, so ask on every build rather than remembering it.
bool isWideWindow(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideWindowWidth;

import 'package:material_ui/material_ui.dart';

/// Keeps a page's content to a comfortable width, centered, however wide the
/// window. It changes nothing on a phone.
///
/// Put it inside the page's scroll view, not around it, so the whole width
/// still scrolls.
class ContentWidth extends StatelessWidget {
  const ContentWidth({
    super.key,
    required this.child,
    this.maxWidth = reading,
  });

  /// For text and lists: lines stay short enough to read.
  static const double reading = 640;

  /// For cards that set two values side by side.
  static const double comparison = 800;

  /// For a short form or a few buttons, which look lost any wider.
  static const double form = 480;

  /// For a page that puts two columns beside each other in a wide window.
  static const double twoColumns = 960;

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          // As wide as allowed, so content that would shrink to fit still
          // starts at the same edge as the rest of the page.
          child: SizedBox(width: double.infinity, child: child),
        ),
      );
}

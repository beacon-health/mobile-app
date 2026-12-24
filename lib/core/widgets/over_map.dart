import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Wraps anything drawn on top of a Google map. In a browser the map is a web
/// page element of its own, and takes clicks and scrolls meant for what is
/// drawn over it; this puts a shield between the two. Phones don't need one.
class OverMap extends StatelessWidget {
  const OverMap({super.key, required this.child});

  /// Shields the whole map, for when it is only a picture.
  const OverMap.shield({super.key}) : child = const SizedBox.expand();

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;
    return Stack(
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: HtmlElementView.fromTagName(
              tagName: 'div',
              isVisible: false,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:material_ui/material_ui.dart';

/// A card on a manager's or the Beacon team's page, with an optional heading
/// and a button beside it.
class ManageCard extends StatelessWidget {
  const ManageCard({
    super.key,
    this.title,
    this.action,
    this.maxWidth = ContentWidth.reading,
    required this.children,
  });

  final String? title;
  final Widget? action;
  final double maxWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ContentWidth(
      maxWidth: maxWidth,
      child: Card(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.pageGutter,
          AppSpacing.md,
          AppSpacing.pageGutter,
          0,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                TextAndButton(
                  text: Semantics(
                    header: true,
                    child: Text(
                      title!,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  button: action,
                ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Text with a button at the far edge, or beneath it when the text is large
/// or the window is small.
class TextAndButton extends StatelessWidget {
  const TextAndButton({super.key, required this.text, this.button});

  final Widget text;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    if (button == null) return text;
    if (hasLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [text, button!],
      );
    }
    return Row(
      children: [
        Expanded(child: text),
        const SizedBox(width: AppSpacing.md),
        button!,
      ],
    );
  }
}

/// Whether the reader's text is large enough that things side by side should
/// stack instead.
bool hasLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(100) >= 150;

/// How an answer from the server is told: a line at the bottom of the page.
void showManageMessage(ScaffoldMessengerState messenger, String message) =>
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

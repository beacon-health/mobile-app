import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:material_ui/material_ui.dart';

/// The frame the onboarding screens share: the gradient and a way back.
///
/// [children] scroll, so a screen can't clip at the largest text sizes or under
/// the keyboard; [footer] stays pinned beneath them.
class OnboardingScaffold extends StatelessWidget {
  const OnboardingScaffold({
    super.key,
    required this.children,
    this.footer,
    this.onBack,
  });

  final List<Widget> children;
  final Widget? footer;

  /// Where "back" goes when this screen is the bottom of the stack, so there is
  /// nothing to pop. Left null, it pops if it can and otherwise shows
  /// no back button.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final onBack = this.onBack;
    final scaffold = _buildScaffold(context);
    if (onBack == null) return scaffold;
    // Android's back button follows the on-screen one.
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: scaffold,
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppGradients.onboarding(context)),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ContentWidth(
                maxWidth: ContentWidth.form,
                child: _BackHeader(onBack: onBack),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.onboardingGutter,
                    AppSpacing.lg,
                    AppSpacing.onboardingGutter,
                    AppSpacing.xxl,
                  ),
                  child: ContentWidth(
                    maxWidth: ContentWidth.form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),
                ),
              ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.onboardingGutter,
                    AppSpacing.sm,
                    AppSpacing.onboardingGutter,
                    AppSpacing.lg,
                  ),
                  child: ContentWidth(
                    maxWidth: ContentWidth.form,
                    child: footer!,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackHeader extends StatelessWidget {
  const _BackHeader({required this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    // With nothing beneath it and nowhere named to go, the button would do
    // nothing — as when a guest signs in and onboarding restarts.
    final navigator = Navigator.of(context);
    final goBack = onBack ?? (navigator.canPop() ? navigator.maybePop : null);

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.sm,
        top: AppSpacing.sm,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: goBack == null
            ? const SizedBox.shrink()
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: goBack,
              ),
      ),
    );
  }
}

/// A screen's title and the sentence under it.
class OnboardingHeading extends StatelessWidget {
  const OnboardingHeading({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          subtitle,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

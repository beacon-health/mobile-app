import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/constants/legal_urls.dart';
import 'package:beacon_app/core/services/locale_provider.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/beacon_logo.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/core/widgets/native_sign_in_buttons.dart';
import 'package:beacon_app/features/map/presentation/services/url_launcher_service.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:duo_kit/duo_kit.dart';
import 'package:flutter/gestures.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Sign-in entry point: a language picker, the platform's providers, and
/// Continue as guest.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.signInFailed = false});

  /// The browser has just come back from a sign-in that didn't work.
  final bool signInFailed;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _isLoading = false;
  String? _errorMessage;
  late bool _signInFailed = widget.signInFailed;

  // Owned here, not built inline: a recognizer made in `build` is never
  // disposed.
  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () => _openLegal(LegalUrls.termsOfUse);
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = () => _openLegal(LegalUrls.privacyPolicy);

  void _openLegal(String url) =>
      UrlLauncherService.launchUrlString(url, context);

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  void _goToLocationChoice() => context.go(AppRoutes.location);

  /// A guest whose sign-in just failed may be set up already.
  void _continueAsGuest() => context.go(
        ZipCodeService().hasCompletedOnboarding
            ? AppRoutes.home
            : AppRoutes.location,
      );

  Future<void> _showLanguagePicker() async {
    final localeProvider = context.read<LocaleProvider>();
    final currentCode = localeProvider.locale.languageCode;
    final selected = await showModalBottomSheet<String>(
      context: context,
      anchorPoint: FoldAnchor.controls.resolvePoint(context),
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sheetGutter,
                  AppSpacing.xs,
                  AppSpacing.sheetGutter,
                  AppSpacing.md,
                ),
                child: Text(
                  AppLocalizations.of(ctx)?.authSelectLanguage ??
                      'Select a language',
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
              ),
              for (final locale in LocaleProvider.supportedLocales)
                ListTile(
                  // Each language under its own name, not the current one's.
                  title: Text(
                    LocaleProvider.localeDisplayNames[locale.languageCode] ??
                        locale.languageCode,
                    locale: locale,
                  ),
                  selected: locale.languageCode == currentCode,
                  trailing: locale.languageCode == currentCode
                      ? Icon(
                          Icons.check,
                          color: Theme.of(ctx).colorScheme.primary,
                        )
                      : null,
                  onTap: () => Navigator.pop(ctx, locale.languageCode),
                ),
            ],
          ),
        );
      },
    );
    if (selected != null && selected != currentCode) {
      await localeProvider.setLocale(Locale(selected));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final errorMessage =
        _errorMessage ?? (_signInFailed ? l10n.authSignInError : null);
    final muted = theme.colorScheme.onSurfaceVariant;
    final languageCode = context.watch<LocaleProvider>().locale.languageCode;
    final language =
        LocaleProvider.localeDisplayNames[languageCode] ?? languageCode;
    final legalLink = TextStyle(
      color: theme.colorScheme.onSurface,
      decoration: TextDecoration.underline,
      fontWeight: FontWeight.w600,
    );

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: AppGradients.onboarding(context),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.onboardingGutter,
                ),
                child: ContentWidth(
                  maxWidth: ContentWidth.form,
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          children: [
                            // First thing on the first screen, and in the
                            // language itself, so nobody has to read English to
                            // find it.
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton.icon(
                                onPressed:
                                    _isLoading ? null : _showLanguagePicker,
                                icon: const Icon(Icons.language),
                                label: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        language,
                                        // "Language: English. Change language"
                                        semanticsLabel:
                                            l10n.authLanguageButton(language),
                                      ),
                                    ),
                                    const Icon(Icons.arrow_drop_down),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            const BeaconLogo(width: AppSizes.logoHero),
                            const SizedBox(height: AppSpacing.sm),
                            // Live text, not part of the logo artwork: it is
                            // translated, scales, and is read aloud.
                            Text(
                              l10n.brandTagline,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.secondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Text(
                              l10n.onboardingTagline,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: theme.colorScheme.secondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.huge),
                            NativeSignInButtons(
                              onSuccess: _goToLocationChoice,
                              onFailure: (message) =>
                                  setState(() => _errorMessage = message),
                              onLoadingChanged: (loading) => setState(() {
                                _isLoading = loading;
                                if (loading) {
                                  _errorMessage = null;
                                  _signInFailed = false;
                                }
                              }),
                            ),
                            if (errorMessage != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  errorMessage,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.error,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.xl),
                            Row(
                              children: [
                                const Expanded(child: Divider()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.lg,
                                  ),
                                  child: Text(
                                    l10n.authOr,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: muted,
                                    ),
                                  ),
                                ),
                                const Expanded(child: Divider()),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: _isLoading ? null : _continueAsGuest,
                                child: Text(l10n.authContinueAsGuest),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xxl,
                          ),
                          child: Text.rich(
                            TextSpan(
                              text: l10n.authTermsPrefix,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: muted,
                              ),
                              children: [
                                TextSpan(
                                  text: l10n.authTermsOfService,
                                  style: legalLink,
                                  recognizer: _termsTap,
                                ),
                                TextSpan(text: l10n.authAnd),
                                TextSpan(
                                  text: l10n.authPrivacyPolicy,
                                  style: legalLink,
                                  recognizer: _privacyTap,
                                ),
                                TextSpan(text: l10n.authTermsSuffix),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

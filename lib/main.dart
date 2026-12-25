import 'package:beacon_app/app.dart';
import 'package:beacon_app/core/services/accessibility_settings.dart';
import 'package:beacon_app/core/services/browser.dart';
import 'package:beacon_app/core/services/coverage_service.dart';
import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/local_user_data.dart';
import 'package:beacon_app/core/services/locale_provider.dart';
import 'package:beacon_app/core/services/maps_availability.dart';
import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/core/services/theme_mode_provider.dart';
import 'package:beacon_app/core/services/user_settings_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/core/utils/window_size.dart';
import 'package:duo_kit/duo_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const _sentryDsn = String.fromEnvironment('SENTRY_DSN');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Addresses like /map rather than /#/map. Does nothing on phones.
  usePathUrlStrategy();

  // Sentry starts first, so a failure in any service below is reported too.
  // Debug skips it so hot-reload exceptions don't burn the free-tier quota;
  // ErrorReporter no-ops its release path when disabled.
  // So does a web build tried on this computer.
  final shouldEnableSentry = !kDebugMode &&
      _sentryDsn.isNotEmpty &&
      !ErrorReporter.isLocalPage(Uri.base);
  if (shouldEnableSentry) {
    await SentryFlutter.init(
      (options) {
        options.dsn = _sentryDsn;
        options.tracesSampleRate = 0.1;
        options.attachStacktrace = true;
        // Never let user emails/IPs into crash payloads.
        options.sendDefaultPii = false;
      },
      appRunner: _startApp,
    );
    return;
  }

  await _startApp();
}

/// Sets up every service the first screen reads, then shows the app.
Future<void> _startApp() async {
  await LocaleProvider().init();
  await ThemeModeProvider().init();
  await AccessibilitySettings().init();
  // Fetched while the services below start, and waited for at the end.
  final maps = _loadMaps();

  if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
    throw Exception(
      'Missing SUPABASE_URL or SUPABASE_ANON_KEY. '
      'Pass them via --dart-define at build/run time.',
    );
  }
  await Supabase.initialize(
    url: _supabaseUrl,
    publishableKey: _supabaseAnonKey,
    debug: kDebugMode,
  );

  await GuestModeService().init();
  await CoverageService().init();
  await ZipCodeService().init();
  await forgetRetiredAnswers();
  await RecentFacilitiesService().init();
  await UserSettingsService.instance.init();
  await maps;

  // Phones stay upright; tablets may turn. iOS decides for itself in
  // AppDelegate.swift, by the same width, because an iPhone Duo can open.
  final display = PlatformDispatcher.instance.displays.firstOrNull;
  final shortSide = display == null
      ? 0
      : display.size.shortestSide / display.devicePixelRatio;
  if (!kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      shortSide < mediumWindowWidth) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  // Tells the app where an iPhone Duo's fold, camera, and status icons are.
  runApp(const FoldBridge(child: BeaconApp()));
}

/// A browser fetches Google Maps separately. Without it the rest of Beacon
/// still works, so a failure is reported and the app goes on.
Future<void> _loadMaps() async {
  try {
    await loadMapsScript(
      languageCode: LocaleProvider().locale.languageCode,
      onRefused: _onMapsRefused,
    );
  } catch (e, stackTrace) {
    MapsAvailability.isMissing = true;
    ErrorReporter.instance.report(e, stackTrace, context: 'main._loadMaps');
  }
}

/// Google turned the Maps key down, usually because it doesn't allow the
/// address the site is on. It says so once for every map.
void _onMapsRefused() {
  if (MapsAvailability.isMissing) return;
  MapsAvailability.isMissing = true;
  ErrorReporter.instance.report(
    StateError('Google refused the Maps key at this address'),
    StackTrace.current,
    context: 'main._onMapsRefused',
  );
}

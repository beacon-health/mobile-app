import 'package:beacon_app/core/navigation/app_router.dart';
import 'package:beacon_app/core/services/accessibility_settings.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/locale_provider.dart';
import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/core/services/theme_mode_provider.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/presentation/providers/listing_access_provider.dart';
import 'package:beacon_app/features/map/data/facility_repository.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class BeaconApp extends StatefulWidget {
  const BeaconApp({super.key});

  @override
  State<BeaconApp> createState() => _BeaconAppState();
}

class _BeaconAppState extends State<BeaconApp> {
  final GoRouter _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // The one place the real repository is built. Home and Map read it
        // from here, which is also what lets tests hand them a fake.
        Provider<FacilityRepositoryBase>(create: (_) => FacilityRepository()),
        ChangeNotifierProvider<FacilityProvider>(
          create: (context) => FacilityProvider(
            repository: context.read<FacilityRepositoryBase>(),
          ),
        ),
        // Swap in SupabaseListingRepository once its database functions exist.
        // Until then nobody is shown that facilities can be managed.
        Provider<ListingRepository>(create: (_) => const NoListingBackend()),
        ChangeNotifierProvider<ListingAccessProvider>(
          create: (context) => ListingAccessProvider(
            repository: context.read<ListingRepository>(),
          ),
        ),
        ChangeNotifierProvider<GuestModeService>.value(
          value: GuestModeService(),
        ),
        ChangeNotifierProvider<ZipCodeService>.value(
          value: ZipCodeService(),
        ),
        ChangeNotifierProvider<LocaleProvider>.value(
          value: LocaleProvider(),
        ),
        ChangeNotifierProvider<ThemeModeProvider>.value(
          value: ThemeModeProvider(),
        ),
        ChangeNotifierProvider<RecentFacilitiesService>.value(
          value: RecentFacilitiesService(),
        ),
        ChangeNotifierProvider<AccessibilitySettings>.value(
          value: AccessibilitySettings(),
        ),
      ],
      child: Consumer2<LocaleProvider, ThemeModeProvider>(
        builder: (context, localeProvider, themeModeProvider, _) {
          return MaterialApp.router(
            routerConfig: _router,
            title: 'Beacon',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            // Picked by MaterialApp when the OS asks for more contrast.
            highContrastTheme: AppTheme.highContrastLightTheme,
            highContrastDarkTheme: AppTheme.highContrastDarkTheme,
            themeMode: themeModeProvider.themeMode,
            locale: localeProvider.locale,
            supportedLocales: LocaleProvider.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            // Status/nav-bar icons follow the in-app theme (which can differ
            // from the OS setting) on both platforms, including screens
            // without an AppBar. The theme itself is fitted to the reader
            // here, where the language and the OS's Bold Text setting are
            // known.
            builder: (context, child) => Theme(
              data: AppTheme.adapted(
                Theme.of(context),
                locale: Localizations.localeOf(context),
                boldText: MediaQuery.boldTextOf(context),
              ),
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: AppTheme.systemOverlayStyleFor(
                  Theme.of(context).brightness,
                ),
                child: child!,
              ),
            ),
          );
        },
      ),
    );
  }
}

import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/utils/window_size.dart';
import 'package:beacon_app/features/home/presentation/pages/home_page.dart';
import 'package:beacon_app/features/map/constants/map_constants.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/pages/map_page.dart';
import 'package:beacon_app/features/profile/presentation/pages/profile_page.dart';
import 'package:beacon_app/features/settings/presentation/pages/settings_page.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Index of each tab in the bottom bar, in the order of `AppRoutes.tabs`.
abstract final class NavTab {
  static const int home = 0;
  static const int map = 1;
  static const int profile = 2;
  static const int settings = 3;
}

/// The four tabs. Which one shows is up to the address, so the browser's back
/// button and a reload both land where the person was.
class MainNavBar extends StatefulWidget {
  const MainNavBar({super.key, this.selectedTab = NavTab.home});

  final int selectedTab;

  @override
  State<MainNavBar> createState() => _MainNavBarState();
}

class _MainNavBarState extends State<MainNavBar> {
  /// The map is built when it is first opened. Google bills each map shown in
  /// a browser, and most visits to Home don't go on to the Map tab. On phones
  /// maps are free, and building it early makes the tab open at once.
  late bool _isMapBuilt = !kIsWeb || widget.selectedTab == NavTab.map;

  final PageStorageBucket _bucket = PageStorageBucket();
  final GlobalKey<_MapPageWrapperState> _mapPageKey =
      GlobalKey<_MapPageWrapperState>();

  @override
  void didUpdateWidget(MainNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedTab == NavTab.map) _isMapBuilt = true;
  }

  void _openTab(int index) => context.go(AppRoutes.tabs[index]);

  void _handleNavigateToMap(
    int pageIndex,
    Facility? facility, {
    String? categoryFilter,
  }) {
    _openTab(pageIndex);

    if (facility != null) {
      Future.delayed(MapConstants.navSettleDelay, () {
        _mapPageKey.currentState?.showFacility(facility);
      });
    } else if (categoryFilter != null) {
      Future.delayed(MapConstants.navSettleDelay, () {
        _mapPageKey.currentState?.filterByCategory(categoryFilter);
      });
    } else {
      // Plain "open the map" (e.g. the Home map cutout) — re-center on the
      // user's saved location.
      Future.delayed(MapConstants.navSettleDelay, () {
        _mapPageKey.currentState?.recenterOnUserLocation();
      });
    }
  }

  /// A back press the system did not act on, because [PopScope] below said it
  /// couldn't. The tabs share one page, so going "back one step" is ours to
  /// define: first whatever is open on the map, then the Home tab.
  void _onBackBlocked() {
    if (widget.selectedTab == NavTab.map &&
        (_mapPageKey.currentState?.handleBack() ?? false)) {
      return;
    }
    _openTab(NavTab.home);
  }

  @override
  Widget build(BuildContext context) {
    // Only Home lets a back press through, which is what leaves the app —
    // Android's convention for the start tab. Dialogs, sheets, and pushed
    // pages are routes above this one and pop before this is ever asked.
    return PopScope<void>(
      canPop: widget.selectedTab == NavTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBackBlocked();
      },
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final isWide = isWideWindow(context);
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Always two children, so the pages keep their place (and the map
          // its state) when the window widens or a phone unfolds.
          if (isWide) _buildRail(context) else const SizedBox.shrink(),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: isWide,
              child: PageStorage(
                bucket: _bucket,
                child: IndexedStack(
                  index: widget.selectedTab,
                  children: [
                    HomePage(
                      key: const PageStorageKey('home_page'),
                      onNavigateToMap: _handleNavigateToMap,
                    ),
                    if (_isMapBuilt)
                      _MapPageWrapper(key: _mapPageKey)
                    else
                      const SizedBox.shrink(),
                    const ProfilePage(),
                    const SettingsPage(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: isWide ? null : _buildBar(context),
    );
  }

  /// Each tab pairs an outlined icon with a filled one, so the active tab
  /// differs in shape as well as color.
  static List<({IconData icon, IconData selectedIcon, String label})> _tabs(
    BuildContext context,
  ) {
    final l10n = AppLocalizations.of(context)!;
    return [
      (
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
        label: l10n.navHome,
      ),
      (icon: Icons.map_outlined, selectedIcon: Icons.map, label: l10n.navMap),
      (
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        label: l10n.navProfile,
      ),
      (
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings,
        label: l10n.navSettings,
      ),
    ];
  }

  /// The tabs along the bottom. Colors, the indicator pill, and label styles
  /// come from navigationBarTheme.
  Widget _buildBar(BuildContext context) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: widget.selectedTab,
          onDestinationSelected: _openTab,
          destinations: [
            for (final tab in _tabs(context))
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selectedIcon),
                label: tab.label,
              ),
          ],
        ),
      );

  /// The same tabs down the side of a wide window, in the bar's own style.
  Widget _buildRail(BuildContext context) {
    final bar = NavigationBarTheme.of(context);
    const selected = {WidgetState.selected};
    const unselected = <WidgetState>{};
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: BorderDirectional(
          end: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: NavigationRail(
        // A phone browser on its side is wide but short.
        scrollable: true,
        labelType: NavigationRailLabelType.all,
        backgroundColor: bar.backgroundColor,
        indicatorColor: bar.indicatorColor,
        selectedIconTheme: bar.iconTheme?.resolve(selected),
        unselectedIconTheme: bar.iconTheme?.resolve(unselected),
        selectedLabelTextStyle: bar.labelTextStyle?.resolve(selected),
        unselectedLabelTextStyle: bar.labelTextStyle?.resolve(unselected),
        selectedIndex: widget.selectedTab,
        onDestinationSelected: _openTab,
        destinations: [
          for (final tab in _tabs(context))
            NavigationRailDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: Text(tab.label),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            ),
        ],
      ),
    );
  }
}

class _MapPageWrapper extends StatefulWidget {
  const _MapPageWrapper({super.key});

  @override
  State<_MapPageWrapper> createState() => _MapPageWrapperState();
}

class _MapPageWrapperState extends State<_MapPageWrapper> {
  final GlobalKey<MapPageState> _mapPageKey = GlobalKey<MapPageState>();

  void showFacility(Facility facility) {
    // Pass the full object so the map can center even on out-of-region
    // favorites (it no longer holds the whole dataset in memory).
    _mapPageKey.currentState?.showFacility(facility);
  }

  void filterByCategory(String category) {
    _mapPageKey.currentState?.filterByCategory(category);
  }

  void recenterOnUserLocation() {
    _mapPageKey.currentState?.recenterOnUserLocation();
  }

  /// See [MapPageState.handleBack].
  bool handleBack() => _mapPageKey.currentState?.handleBack() ?? false;

  @override
  Widget build(BuildContext context) {
    return MapPage(key: _mapPageKey);
  }
}

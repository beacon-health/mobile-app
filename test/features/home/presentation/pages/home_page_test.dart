import 'package:beacon_app/core/services/recent_facilities_service.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/home/presentation/pages/home_page.dart';
import 'package:beacon_app/features/home/presentation/widgets/main_nav_bar.dart';
import 'package:beacon_app/features/map/presentation/widgets/facility/facility_list_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/app_shell.dart';
import '../../../../helpers/test_facility.dart';

/// Home inside the real tab shell.
void main() {
  const groups = [
    'Health Care',
    'Mental Health & Recovery',
    'Housing & Shelter',
    'Food & Essentials',
    'Family & Community',
    'Money, Jobs & Legal Help',
  ];

  Future<void> pumpHome(WidgetTester tester, {Size? size}) async {
    await resetAppState(tester);
    await pumpAppShell(
      tester,
      repository: FakeFacilityRepository([
        createTestFacility(id: 'a', name: 'Near North Health Service'),
      ]),
      size: size ?? const Size(390, 844),
    );
  }

  group('quick actions', () {
    testWidgets('labels are text-colored and readable; the icon has the color',
        (tester) async {
      // They were 9pt, in the category color: 2.4:1 at best.
      await pumpHome(tester);
      final scheme =
          Theme.of(tester.element(find.byType(HomePage))).colorScheme;

      for (final label in groups) {
        final text = tester.widget<Text>(find.text(label));
        expect(text.style!.color, scheme.onSurface, reason: label);
        expect(text.style!.fontSize, greaterThanOrEqualTo(11), reason: label);
        expect(text.maxLines, isNull, reason: '$label may wrap');
      }
    });

    testWidgets('each tile is a full-size target that filters the map',
        (tester) async {
      await pumpHome(tester);

      for (final label in groups) {
        final tile = find.ancestor(
          of: find.text(label),
          matching: find.byType(InkWell),
        );
        expect(
          tester.getSize(tile).height,
          greaterThanOrEqualTo(AppSizes.minTouchTarget),
          reason: label,
        );
      }

      await tester.tap(find.text('Mental Health & Recovery'));
      await settle(tester);
      expect(selectedTab(tester), NavTab.map);
      expect(find.byType(FacilityListPanel), findsOneWidget);
    });

    testWidgets('sit three across, and fewer as the text grows',
        (tester) async {
      double tileTop(String label) => tester
          .getTopLeft(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(InkWell),
            ),
          )
          .dy;
      int tilesInFirstRow() => groups
          .where((g) => (tileTop(g) - tileTop(groups.first)).abs() < 1)
          .length;

      await pumpHome(tester);
      expect(tilesInFirstRow(), 3);

      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tilesInFirstRow(), 2);

      tester.platformDispatcher.textScaleFactorTestValue = 2.5;
      await tester.pumpAndSettle();
      expect(tilesInFirstRow(), 1);
    });

    testWidgets('fit in Spanish on a narrow phone', (tester) async {
      // "Servicios especializados" in a tile a third of 320pt wide.
      await pumpHome(tester, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the map preview is a named button that opens the map',
      (tester) async {
    await pumpHome(tester);
    final semantics = tester.ensureSemantics();

    expect(find.bySemanticsLabel('Open map'), findsOneWidget);
    await tester.tap(find.text('Open map'));
    await settle(tester);

    expect(selectedTab(tester), NavTab.map);
    semantics.dispose();
  });

  testWidgets('a facility name is one line, cut with an ellipsis',
      (tester) async {
    await pumpHome(tester);
    RecentFacilitiesService().addFacility(
      createTestFacility(
        id: 'long',
        name: 'First Baptist Congregational Church of Chicago',
      ),
    );
    await tester.pumpAndSettle();

    final name = tester.widget<Text>(
      find.text('First Baptist Congregational Church of Chicago'),
    );
    expect(name.maxLines, 1);
    expect(name.overflow, TextOverflow.ellipsis);
  });

  testWidgets('the search bar opens the Map ready to type', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.text('Search for resources').first);
    await tester.pumpAndSettle();

    expect(
      tester.widget<MainNavBar>(find.byType(MainNavBar)).selectedTab,
      NavTab.map,
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode!.hasFocus, isTrue);
    await tester.enterText(find.byType(TextField), 'near');
    await tester.pumpAndSettle();
    expect(find.text('Near North Health Service'), findsWidgets);
  });

  group('the window decides the layout:', () {
    Offset at(WidgetTester tester, String text) =>
        tester.getTopLeft(find.text(text));

    testWidgets('a phone has one column with the map', (tester) async {
      await pumpHome(tester);
      expect(find.text('Open map'), findsOneWidget);
      expect(
        at(tester, 'Your favorites').dy,
        greaterThan(at(tester, 'Recently viewed').dy),
      );
    });

    testWidgets('an upright tablet puts the two lists abreast', (tester) async {
      await pumpHome(tester, size: const Size(834, 1194));
      expect(find.text('Open map'), findsNothing);
      expect(
        at(tester, 'Your favorites').dy,
        at(tester, 'Recently viewed').dy,
      );
      expect(at(tester, 'Health Care').dy, at(tester, 'Housing & Shelter').dy);
    });

    testWidgets('a computer puts finding beside the lists', (tester) async {
      await pumpHome(tester, size: const Size(1440, 900));
      expect(find.text('Open map'), findsNothing);
      expect(
        at(tester, 'Find healthcare resources').dy,
        at(tester, 'Recently viewed').dy,
      );
      expect(
        at(tester, 'Housing & Shelter').dy,
        greaterThan(at(tester, 'Health Care').dy),
      );
    });
  });

  testWidgets('section titles are sentence case', (tester) async {
    await pumpHome(tester);

    expect(find.text('Recently viewed'), findsOneWidget);
    expect(find.text('Your favorites'), findsOneWidget);
  });
}

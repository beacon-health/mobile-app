import 'package:beacon_app/core/services/facility_share_service.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/test_facility.dart';

const _shareChannel = MethodChannel('dev.fluttercommunity.plus/share');

void main() {
  final site = Uri.parse('https://example.org/app/');
  final facility = createTestFacility(
    id: 'abc/1',
    name: 'Loop Clinic',
    phones: const [PhoneContact(number: '3125550100')],
  );

  test('the link is the facility page, inside whatever folder the site has',
      () {
    expect(
      FacilityShareService.linkTo(facility, site: site).toString(),
      'https://example.org/app/place/abc%2F1',
    );
  });

  test('only a browser on a computer copies instead of sharing', () {
    for (final platform in TargetPlatform.values) {
      expect(FacilityShareService.copies(platform, isWeb: false), isFalse);
    }
    bool inBrowser(TargetPlatform p) =>
        FacilityShareService.copies(p, isWeb: true);
    expect(inBrowser(TargetPlatform.iOS), isFalse);
    expect(inBrowser(TargetPlatform.android), isFalse);
    expect(inBrowser(TargetPlatform.macOS), isTrue);
    expect(inBrowser(TargetPlatform.windows), isTrue);
  });

  test('sends the name, address, and phone, with no link yet', () {
    expect(
      FacilityShareService.textFor(facility),
      'Loop Clinic\n${facility.address}\n(312) 555-0100',
    );
  });

  test('adds the link once the site has an address', () {
    expect(
      FacilityShareService.textFor(facility, site: site).split('\n').last,
      'https://example.org/app/place/abc%2F1',
    );
  });

  test('missing details are left out rather than named as missing', () {
    final bare = createTestFacility(
      name: 'Bare Place',
      address: Facility.addressUnavailable,
    );
    expect(FacilityShareService.textFor(bare), 'Bare Place');
  });

  group('the button', () {
    late List<MethodCall> shared;
    late List<String?> copied;

    Future<void> tapShare(
      WidgetTester tester, {
      required bool isWeb,
      bool sheetFails = false,
    }) async {
      shared = [];
      copied = [];
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(_shareChannel, (call) async {
          if (sheetFails) throw PlatformException(code: 'none');
          shared.add(call);
          return 'com.example.messages';
        })
        ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String?);
          }
          return null;
        });
      addTearDown(() {
        messenger
          ..setMockMethodCallHandler(_shareChannel, null)
          ..setMockMethodCallHandler(SystemChannels.platform, null);
      });
      await pumpThemed(
        tester,
        Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => FacilityShareService.share(
                  context,
                  facility,
                  isWeb: isWeb,
                ),
                child: const Text('Share'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'opens the share sheet in the apps, pointed at the button',
      (tester) async {
        await tapShare(tester, isWeb: false);

        final sent = shared.single.arguments as Map;
        expect(sent['text'], startsWith('Loop Clinic\n'));
        expect(sent['originWidth'], greaterThan(0));
        expect(copied, isEmpty);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets(
      'copies on a computer, and says so',
      (tester) async {
        await tapShare(tester, isWeb: true);

        expect(copied, [FacilityShareService.textFor(facility)]);
        expect(shared, isEmpty);
        expect(find.text('Details copied'), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.windows),
    );

    testWidgets(
      'copies when a phone browser has no share sheet',
      (tester) async {
        await tapShare(tester, isWeb: true, sheetFails: true);

        expect(copied, [FacilityShareService.textFor(facility)]);
        expect(find.text('Details copied'), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );

    testWidgets(
      'says so when sharing fails',
      (tester) async {
        await tapShare(tester, isWeb: false, sheetFails: true);

        expect(
          find.text("Couldn't share this. Please try again."),
          findsOneWidget,
        );
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  });
}

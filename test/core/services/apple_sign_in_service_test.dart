import 'package:beacon_app/core/services/apple_sign_in_service.dart';
import 'package:beacon_app/core/services/sign_in_result.dart';
import 'package:beacon_app/core/widgets/native_sign_in_buttons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_supabase.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeSupabase server;

  /// What Apple's sheet comes back with.
  late Object? Function() apple;

  setUp(() async {
    server = await FakeSupabase.signedIn();
    apple = () => {
          'type': 'appleid',
          'userIdentifier': 'apple-user',
          'identityToken': 'token',
          'authorizationCode': 'code',
        };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.aboutyou.dart_packages.sign_in_with_apple'),
      (_) async => apple(),
    );
  });

  test('an iPhone that cannot use Sign in with Apple is told so', () async {
    apple = () => throw PlatformException(
          code: 'authorization-error/unknown',
          message: 'error 1000',
        );
    final result = await AppleSignInService.signIn();
    expect(result.outcome, SignInOutcome.appleUnavailable);
    expect(server.requests, isEmpty);
  });

  testWidgets(
    'a server that is down is explained in plain words',
    (tester) async {
      server.status = 503;
      String? shown;
      await pumpThemed(
        tester,
        Scaffold(
          body: NativeSignInButtons(onFailure: (message) => shown = message),
        ),
      );
      await tester.tap(find.text('Continue with Apple'));
      await tester.pumpAndSettle();
      expect(server.requests, hasLength(1));
      expect(
        shown,
        "Couldn't reach Beacon. Check your connection, or try again in a few "
        'minutes.',
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}

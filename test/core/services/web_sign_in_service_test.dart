import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/services/web_sign_in_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('comes back to the same site, whatever folder it is in', () {
    String from(String site) => WebSignInService.returnAddress(Uri.parse(site));

    expect(from('https://example.org/'), 'https://example.org/signed-in');
    expect(
      from('https://example.org/beacon/'),
      'https://example.org/beacon/signed-in',
    );
    expect(from('http://localhost:8123/'), 'http://localhost:8123/signed-in');
  });

  group('after the provider returns', () {
    String to(String address, {bool isGuest = true}) =>
        WebSignInService.destinationFor(Uri.parse(address), isGuest: isGuest);

    test('someone signed in goes on to the location step', () {
      expect(to('/signed-in?code=abc', isGuest: false), AppRoutes.location);
      expect(to('/signed-in', isGuest: false), AppRoutes.location);
    });

    test('changing your mind is not a failure', () {
      expect(to('/signed-in?error=access_denied'), AppRoutes.start);
      expect(to('/signed-in#error=access_denied'), AppRoutes.start);
      expect(to('/signed-in?error=user_cancelled_authorize'), AppRoutes.start);
      // Typed by hand, or reached with the back button.
      expect(to('/signed-in'), AppRoutes.start);
    });

    test('anything else says that it failed', () {
      expect(
        to('/signed-in?error=server_error&error_code=unexpected_failure'),
        AppRoutes.welcomeSignInFailed,
      );
      expect(
        to('/signed-in?code=spent'),
        AppRoutes.welcomeSignInFailed,
        reason: 'a code that bought no session',
      );
    });
  });
}

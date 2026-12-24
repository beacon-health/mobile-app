import 'dart:async';
import 'dart:convert';

import 'package:beacon_app/core/services/coverage_service.dart';
import 'package:beacon_app/core/services/locale_provider.dart';
import 'package:beacon_app/core/services/theme_mode_provider.dart';
import 'package:beacon_app/core/services/user_settings_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_supabase.dart';

void main() {
  final service = UserSettingsService.instance;
  final zipService = ZipCodeService();
  late FakeSupabase server;
  late List<String> geocoded;

  Map<String, Object?> row({String zip = '60601', String theme = 'dark'}) => {
        'user_id': 'user-1',
        'zip_code': zip,
        'theme_mode': theme,
        'locale': 'en',
        'location_search_enabled': false,
      };

  setUp(() async {
    server = await FakeSupabase.signedIn();
    CoverageService()
      ..debugReset()
      ..debugSetStates(['IL']);
    await ThemeModeProvider().setThemeMode(ThemeMode.light, syncToCloud: false);
    await zipService.clear();
    await zipService.setZipAndLocation('60601', 41.9, -87.6,
        syncToCloud: false);
    await LocaleProvider().setLocale(const Locale('en'), syncToCloud: false);
    geocoded = [];
    zipService.debugLocate = (_) async => null;
    zipService.debugGeocode = (address) async {
      geocoded.add(address);
      return [
        Location(latitude: 39.8, longitude: -89.6, timestamp: DateTime(2026)),
      ];
    };
  });

  tearDown(() {
    zipService
      ..debugLocate = null
      ..debugGeocode = null;
    CoverageService().debugReset();
    service.dispose();
  });

  test('startup does not wait for the server', () async {
    final answer = Completer<Object?>();
    server.respond = (_) => answer.future;

    // Before, this only finished once the server answered.
    await service.init().timeout(const Duration(seconds: 1));
    expect(ThemeModeProvider().themeMode, ThemeMode.light);

    answer.complete([row()]);
    await service.syncOnSignIn();
    expect(ThemeModeProvider().themeMode, ThemeMode.dark);
  });

  test('a ZIP this device already has is not looked up again', () async {
    server.respond = (_) async => [row()];
    await service.syncOnSignIn();
    expect(geocoded, isEmpty);
    expect(zipService.latitude, 41.9);
  });

  test('a ZIP saved on another device is', () async {
    server.respond = (_) async => [row(zip: '62701')];
    await service.syncOnSignIn();
    expect(geocoded, ['62701, USA']);
    expect(zipService.zipCode, '62701');
  });

  test('a change made while syncing is not undone by the old value', () async {
    final answer = Completer<Object?>();
    server.respond = (request) async =>
        request.method == 'GET' ? await answer.future : <Object?>[];

    final syncing = service.syncOnSignIn();
    await ThemeModeProvider().setThemeMode(ThemeMode.system);
    answer.complete([row()]);
    await syncing;

    expect(ThemeModeProvider().themeMode, ThemeMode.system);
  });

  test('settings saved on another device arrive here', () async {
    server.respond = (_) async => [
          {
            ...row(),
            'locale': 'es',
            'location_search_enabled': true,
          },
        ];
    await service.syncOnSignIn();

    expect(LocaleProvider().locale, const Locale('es'));
    expect(zipService.locationSearchEnabled, isTrue);
    // Reading them is not a change to send back.
    expect(server.requests.map((r) => r.method), ['GET']);
  });

  test('answers an older version saved are never overwritten', () async {
    // An upsert changes only the columns it names, so leaving these out is
    // what keeps them for a phone that still runs that version.
    await service.syncOnSignIn();
    expect(_sent(server).keys, isNot(contains('eligibility')));
    expect(_sent(server).keys, isNot(contains('preferences')));

    await service.pushLocal();
    expect(_sent(server).keys, isNot(contains('eligibility')));
    expect(_sent(server).keys, isNot(contains('preferences')));
  });

  test('a value this build does not know is left alone', () async {
    server.respond = (_) async => [row(theme: 'sepia')];
    await service.syncOnSignIn();
    expect(ThemeModeProvider().themeMode, ThemeMode.light);
  });

  test("a first sign-in saves this device's settings", () async {
    await service.syncOnSignIn();

    expect(server.requests.map((r) => r.method), ['GET', 'POST']);
    final sent = _sent(server);
    expect(sent['user_id'], 'user-1');
    expect(sent['zip_code'], '60601');
    expect(sent['theme_mode'], 'light');
    expect(sent['locale'], 'en');
    expect(sent, contains('created_at'));
    // Another device may have made the row first; it wins.
    expect(
      server.requests.last.headers['Prefer'],
      contains('resolution=ignore-duplicates'),
    );
  });

  test('a GPS location is never saved as a ZIP code', () async {
    await zipService.setCurrentLocation(
      latitude: 41.9,
      longitude: -87.6,
      syncToCloud: false,
    );
    await service.pushLocal();

    final sent = _sent(server);
    expect(sent['zip_code'], isNull);
    expect(sent['location_search_enabled'], isTrue);
    // Nor are the coordinates themselves.
    expect(server.requests.last.body, isNot(contains('41.9')));
  });

  test('offline, this device keeps its own settings', () async {
    server.respond = (_) async => throw Exception('offline');
    await service.syncOnSignIn();
    await service.pushLocal();

    expect(zipService.zipCode, '60601');
    expect(ThemeModeProvider().themeMode, ThemeMode.light);
  });
}

/// The row in the last request.
Map<String, dynamic> _sent(FakeSupabase server) {
  final body = jsonDecode(server.requests.last.body);
  return (body is List ? body.single : body) as Map<String, dynamic>;
}

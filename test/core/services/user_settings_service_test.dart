import 'dart:async';

import 'package:beacon_app/core/services/coverage_service.dart';
import 'package:beacon_app/core/services/theme_mode_provider.dart';
import 'package:beacon_app/core/services/user_settings_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';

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
    geocoded = [];
    zipService.debugGeocode = (address) async {
      geocoded.add(address);
      return [
        Location(latitude: 39.8, longitude: -89.6, timestamp: DateTime(2026)),
      ];
    };
  });

  tearDown(() {
    zipService.debugGeocode = null;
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
}

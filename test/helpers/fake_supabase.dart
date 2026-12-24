import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'pump_app.dart';

/// A Supabase client whose server lives in the test, for the services that
/// read the signed-in session directly.
///
/// Each request goes to [respond], which returns the JSON to answer with, or
/// throws to stand in for a lost connection.
class FakeSupabase {
  FakeSupabase._();

  /// Every request made, oldest first.
  final List<http.Request> requests = [];

  /// Answers the next requests. Defaults to an empty table.
  Future<Object?> Function(http.Request request) respond = (_) async => [];

  /// HTTP status of the next answers. Anything from 400 up is the server
  /// refusing, which reaches the app as a `PostgrestException`.
  int status = 200;

  static final FakeSupabase _instance = FakeSupabase._();
  static bool _started = false;

  /// Starts the client once per test file and signs [userId] in.
  static Future<FakeSupabase> signedIn({String userId = 'user-1'}) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    mockPlatformServices();
    if (!_started) {
      _started = true;
      await Supabase.initialize(
        url: 'http://localhost',
        publishableKey: 'test',
        debug: false,
        httpClient: MockClient(_instance._handle),
        authOptions: const FlutterAuthClientOptions(
          localStorage: EmptyLocalStorage(),
          detectSessionInUri: false,
          autoRefreshToken: false,
        ),
      );
    }
    _instance
      ..requests.clear()
      ..status = 200
      ..respond = (_) async => [];
    await Supabase.instance.client.auth.recoverSession(_session(userId));
    return _instance;
  }

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final body = await respond(request);
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
      request: request,
    );
  }

  static String _session(String userId) {
    String part(Object json) =>
        base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
    final expires =
        DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
            1000;
    return jsonEncode({
      'access_token': '${part({'alg': 'none'})}.'
          '${part({'sub': userId, 'exp': expires})}.x',
      'refresh_token': 'refresh',
      'token_type': 'bearer',
      'expires_in': 3600,
      'expires_at': expires,
      'user': {
        'id': userId,
        'aud': 'authenticated',
        'app_metadata': <String, Object?>{},
        'user_metadata': <String, Object?>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    });
  }
}

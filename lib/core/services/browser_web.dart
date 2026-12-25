import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Visible to anyone who opens the page, as every browser Maps key is. What
/// protects it is Google only accepting it from Beacon's own addresses.
const _mapsWebKey = String.fromEnvironment('GOOGLE_MAPS_WEB_KEY');

/// How long the first screen waits for Google before going on without maps.
const _timeout = Duration(seconds: 15);

/// Where the site lives, ending in a slash: `https://host/`, or
/// `https://host/folder/` when it shares its host.
Uri get siteAddress => Uri.parse(web.document.baseURI);

@JS('beaconMapsReady')
external set _onMapsReady(JSFunction callback);

/// Google calls this by name when it won't accept the key. It only finds out
/// after drawing the first map.
@JS('gm_authFailure')
external set _onMapsRefused(JSFunction callback);

/// Adds Google's script to the page and completes when it can draw a map.
/// Throws if it doesn't arrive: offline, or blocked by an extension. Calls
/// [onRefused] later if Google turns the key down.
Future<void> loadMapsScript({
  required String languageCode,
  required void Function() onRefused,
}) {
  final ready = Completer<void>();
  _onMapsReady = () {
    if (!ready.isCompleted) ready.complete();
  }.toJS;
  _onMapsRefused = onRefused.toJS;

  final script = web.HTMLScriptElement()
    ..async = true
    ..src = Uri.https('maps.googleapis.com', '/maps/api/js', {
      if (_mapsWebKey.isNotEmpty) 'key': _mapsWebKey,
      'loading': 'async',
      'callback': 'beaconMapsReady',
      'language': languageCode,
    }).toString()
    ..onerror = (web.Event _) {
      if (!ready.isCompleted) {
        ready.completeError(StateError('Google Maps did not load'));
      }
    }.toJS;
  web.document.head!.append(script);
  return ready.future.timeout(_timeout);
}

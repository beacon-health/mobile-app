/// Loads Google Maps in a browser, where it is a script rather than part of
/// the app. Phones carry it in the build, so there it does nothing.
library;

export 'maps_script_stub.dart'
    if (dart.library.js_interop) 'maps_script_web.dart';

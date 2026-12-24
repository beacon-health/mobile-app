/// What only a web page can do. Phones get stand-ins that do nothing, so
/// callers need no platform check of their own.
library;

export 'browser_stub.dart' if (dart.library.js_interop) 'browser_web.dart';

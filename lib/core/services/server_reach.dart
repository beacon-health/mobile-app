import 'package:supabase_flutter/supabase_flutter.dart';

/// What a gateway on the way to Supabase answers with when it can't get
/// through: a bare 502, 503, or 504, or Cloudflare's 521 to 524 when the
/// server behind it is down, as during a database upgrade. The database's own
/// errors carry their own codes, such as `42501` or `PGRST205`, and a 500 is
/// Supabase answering that something is wrong.
const _gatewayStatuses = {'502', '503', '504', '521', '522', '523', '524'};

/// Whether [error] came from a gateway that couldn't reach Supabase. It passes
/// on its own, so there is nothing to fix in the app.
bool isGatewayFailure(Object error) => switch (error) {
      PostgrestException(:final code) => _gatewayStatuses.contains(code),
      AuthRetryableFetchException(:final statusCode) =>
        _gatewayStatuses.contains(statusCode),
      _ => false,
    };

/// Whether [error] is a sign-in request nothing answered: the phone is
/// offline, or lost its connection on the way.
bool isUnansweredSignIn(Object error) =>
    error is AuthRetryableFetchException && error.statusCode == null;

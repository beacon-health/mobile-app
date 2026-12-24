import 'package:beacon_app/core/services/error_reporter.dart';
import 'package:beacon_app/l10n/app_localizations.dart';

/// The database turned a facility read away because this network address has
/// asked for too many. It passes on its own within a minute or so.
class SearchLimitException implements ExpectedFailure {
  const SearchLimitException();

  /// The `code` the database answers with.
  static const String code = 'rate_limited';

  /// What to tell the person after [error]: to wait, when the limit is why,
  /// or else [otherwise].
  static String messageFor(
    Object? error,
    AppLocalizations l10n, {
    required String otherwise,
  }) =>
      error is SearchLimitException ? l10n.commonTooManySearches : otherwise;

  @override
  String toString() => 'SearchLimitException';
}

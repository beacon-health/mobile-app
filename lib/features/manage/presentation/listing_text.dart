import 'package:beacon_app/core/utils/phone_format.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/domain/weekly_hours.dart';
import 'package:beacon_app/features/map/domain/models/facility_closure.dart';
import 'package:beacon_app/features/map/utils/facility_text.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

/// One line of a change: what it is about, and the value before and after.
typedef ListingChange = ({String label, String from, String to});

/// A listing's fields and values, in the reader's language.
abstract final class ListingText {
  static String label(AppLocalizations l10n, ListingField field) =>
      switch (field) {
        ListingField.name => l10n.correctionFieldName,
        ListingField.address => l10n.correctionFieldAddress,
        ListingField.phone => l10n.correctionFieldPhone,
        ListingField.website => l10n.correctionFieldWebsite,
        ListingField.closure => l10n.managePartStatus,
        ListingField.hours => l10n.cardHours,
        ListingField.walkIns => l10n.manageAskWalkIn,
        ListingField.appointmentOnly => l10n.manageAskAppointment,
        ListingField.referral => l10n.manageAskReferral,
        ListingField.proofOfAddress => l10n.manageAskProofOfAddress,
        ListingField.proofOfIncome => l10n.manageAskProofOfIncome,
        ListingField.insurance => l10n.manageAskInsurance,
        ListingField.freeServices => l10n.manageAskFree,
        ListingField.slidingScale => l10n.manageAskSlidingScale,
        ListingField.medicaid => l10n.manageAskMedicaid,
        ListingField.ages => l10n.manageAges,
        ListingField.incomeLimit => l10n.cardIncomeLimit,
        ListingField.serviceArea => l10n.cardServiceArea,
        ListingField.goodToKnow => l10n.visitGoodToKnow,
        ListingField.services => l10n.cardServices,
        ListingField.otherLanguages => l10n.manageAskLanguages,
        ListingField.telehealth => l10n.manageAskTelehealth,
        ListingField.wheelchair => l10n.manageAskWheelchair,
      };

  static String value(
    AppLocalizations l10n,
    ListingField field,
    Object? value,
  ) {
    if (field.isAnswer) return answer(l10n, value);
    return switch ((field, value)) {
      (ListingField.address, final Map<dynamic, dynamic> parts) =>
        _address(l10n, parts),
      (ListingField.closure, _) => closure(l10n, parseClosure(value)),
      (ListingField.hours, _) => _hours(l10n, value as String?),
      (ListingField.phone, final String phone) => formatPhoneForDisplay(phone),
      (_, final String text) when text.trim().isNotEmpty => text,
      _ => l10n.manageNotListed,
    };
  }

  static String answer(AppLocalizations l10n, Object? value) => switch (value) {
        'Y' => l10n.answerYes,
        'N' => l10n.answerNo,
        _ => l10n.answerNone,
      };

  static String closure(AppLocalizations l10n, FacilityClosure? closure) {
    if (closure == null) return l10n.manageClosureNone;
    if (closure.isPermanent) return l10n.statusPermanentlyClosed;
    final reopens = closure.reopensOn;
    return reopens == null
        ? l10n.statusTemporarilyClosed
        : l10n.statusTemporarilyClosedUntil(FacilityText.date(l10n, reopens));
  }

  /// The database's shape for a closure, where "open" is a value too.
  static FacilityClosure? parseClosure(Object? value) => value is Map
      ? FacilityClosure.fromColumns(value['kind'], value['reopens_on'])
      : null;

  static Map<String, String?> closureValue(FacilityClosure? closure) => {
        'kind': closure == null
            ? 'open'
            : closure.isPermanent
                ? 'permanent'
                : 'temporary',
        if (closure != null)
          'reopens_on': closure.reopensOn == null
              ? null
              : DateFormat('yyyy-MM-dd', 'en').format(closure.reopensOn!),
      };

  static String _address(AppLocalizations l10n, Map<dynamic, dynamic> parts) {
    String part(String key) => (parts[key] as String? ?? '').trim();
    final region =
        [part('state'), part('postal_code')].where((p) => p.isNotEmpty);
    final text = [part('street'), part('city'), region.join(' ')]
        .where((p) => p.isNotEmpty)
        .join(', ');
    return text.isEmpty ? l10n.manageNotListed : text;
  }

  /// A line per day, or that there is nothing.
  static String _hours(AppLocalizations l10n, String? source) {
    final week = WeeklyHours.parse(source);
    if (week.toSource() == null) return l10n.manageNotListed;
    return [
      for (final (index, day) in week.days.indexed)
        '${weekday(l10n, index)}${l10n.labelSeparator}${dayHours(l10n, day)}',
    ].join('\n');
  }

  /// "9 AM - 12 PM, 1 PM - 5 PM (1st Saturday)", "Closed", "Not listed".
  static String dayHours(AppLocalizations l10n, DayHours day) {
    final hours = switch (day.state) {
      DayState.closed => l10n.statusClosed,
      DayState.unknown => l10n.manageNotListed,
      DayState.open => day.ranges.map((r) => range(l10n, r)).join(', '),
    };
    return day.note == null ? hours : '$hours (${day.note})';
  }

  static String range(AppLocalizations l10n, (String, String) range) =>
      '${FacilityText.time(l10n, range.$1)} - '
      '${FacilityText.time(l10n, range.$2)}';

  /// "Monday" for 0. 2024-01-01 was one.
  static String weekday(AppLocalizations l10n, int index) =>
      DateFormat.EEEE(l10n.localeName).format(DateTime(2024, 1, index + 1));

  /// What [to] changes about [from]. Hours are told day by day, so that one
  /// new closing time isn't lost in a whole week.
  static List<ListingChange> changes(
    AppLocalizations l10n,
    ListingField field,
    Object? from,
    Object? to,
  ) {
    if (field == ListingField.hours) {
      final before = WeeklyHours.parse(from as String?).days;
      final after = WeeklyHours.parse(to as String?).days;
      final days = [
        for (final (index, day) in after.indexed)
          if (day != before[index])
            (
              label: l10n.manageHoursOfDay(weekday(l10n, index)),
              from: dayHours(l10n, before[index]),
              to: dayHours(l10n, day),
            ),
      ];
      // A week that reads the same but is written differently.
      if (days.isNotEmpty) return days;
    }
    return [
      (
        label: label(l10n, field),
        from: value(l10n, field, from),
        to: value(l10n, field, to),
      ),
    ];
  }
}

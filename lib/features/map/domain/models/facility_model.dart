import 'package:beacon_app/features/map/constants/facility_categories.dart';
import 'package:beacon_app/features/map/domain/models/eligibility_model.dart';
import 'package:beacon_app/features/map/domain/models/facility_closure.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Represents a phone contact with its type (e.g., "Business Line", "Contact").
class PhoneContact {
  final String number;
  final String? type;
  final bool isMain;

  const PhoneContact({
    required this.number,
    this.type,
    this.isMain = false,
  });

  factory PhoneContact.fromJson(Map<String, dynamic> json) {
    return PhoneContact(
      number: json['number'] as String? ?? '',
      type: json['type'] as String?,
      isMain: json['isMain'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'number': number,
        'type': type,
        'isMain': isMain,
      };

  @override
  String toString() => type != null ? '$type: $number' : number;
}

/// One stretch of opening hours on one day. A day that closes for lunch has
/// two, one after the other.
class OperatingHours {
  final String day;
  final String? opensAt;
  final String? closesAt;

  /// The source says the facility is closed this day. A day with neither
  /// times nor this is one the source doesn't know.
  final bool isClosed;

  /// What the source adds about these hours, as it wrote it ("1st Saturday
  /// only", "By appointment"). Hours with a note hold only some of the time,
  /// so they never count as open.
  final String? note;

  const OperatingHours({
    required this.day,
    this.opensAt,
    this.closesAt,
    this.isClosed = false,
    this.note,
  });

  factory OperatingHours.fromJson(Map<String, dynamic> json) {
    return OperatingHours(
      day: json['day'] as String? ?? '',
      opensAt: json['opens_at'] as String? ?? json['opensAt'] as String?,
      closesAt: json['closes_at'] as String? ?? json['closesAt'] as String?,
      isClosed: json['closed'] == true,
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'day': day,
        'opens_at': opensAt,
        'closes_at': closesAt,
        if (isClosed) 'closed': true,
        if (note != null) 'note': note,
      };

  /// Formats hours for display (e.g., "Mon: 9:00am - 5:00pm").
  String toDisplayString() {
    final dayName = _formatDay(day);
    if (opensAt == null || closesAt == null) return dayName;
    return '$dayName: ${_formatTime(opensAt!)} - ${_formatTime(closesAt!)}';
  }

  static String _formatDay(String day) {
    const dayMap = {
      'mon': 'Mon',
      'tue': 'Tue',
      'wed': 'Wed',
      'thu': 'Thu',
      'fri': 'Fri',
      'sat': 'Sat',
      'sun': 'Sun',
    };
    return dayMap[day.toLowerCase()] ?? day;
  }

  static String _formatTime(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return time;
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts[1];
    final period = hour >= 12 ? 'pm' : 'am';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute$period';
  }
}

/// Healthcare facility model for the Beacon app.
class Facility {
  final String id;
  final String name;
  final String description;
  final LatLng location;
  final String address;
  final String city;
  final String state;
  final String? postalCode;
  final String? website;
  final String? email;

  /// All phone contacts with their types.
  final List<PhoneContact> phones;

  /// Structured operating hours.
  final List<OperatingHours> hours;

  /// List of service names offered by this facility.
  final List<String> services;

  /// `service_tags`: every subcategory chip the facility offers, main one
  /// first (`FacilityCategories.serviceTagGroups`). The dimension the map's
  /// Category filter operates on. Empty until the data pipeline tags it.
  final List<String> serviceTags;

  /// `category_broad` (13 known values + null) — the fallback group for a
  /// facility with no [serviceTags] yet.
  final String? categoryBroad;

  /// `category_detail` (21 known values + null) — the finer grain beneath
  /// [categoryBroad]. Not a filter dimension, but it is searchable.
  final String? categoryDetail;

  /// Structured eligibility data from DM_Supabase_Eligibility.
  final FacilityEligibility? eligibility;

  /// When the team last checked this listing (`last_checked_at`). Null for
  /// most facilities: only checked ones have a date.
  final DateTime? lastCheckedAt;

  /// Set when the place has closed, for a while or for good. Read it with
  /// [closureAt], since a temporary one ends by itself.
  final FacilityClosure? closure;

  /// Eligibility requirement flags derived from [eligibility].
  ///
  /// Y → true, N → false, U → omitted. Used by the filter system.
  final Map<String, bool> eligibilityRequirements;

  /// Plain-language summary of the facility's services.
  final String? servicesSummary;

  /// Plain-language summary of other eligibility details.
  final String? otherEligibilitySummary;

  final bool isFavorite;
  final bool isVisited;

  /// What [address] holds when the record has no street, city, or state.
  static const String addressUnavailable = 'Address not available';

  /// Whether there is a real address to show or route to.
  bool get hasAddress => address.isNotEmpty && address != addressUnavailable;

  /// Primary phone number for quick display.
  String get primaryPhone =>
      phones.isNotEmpty ? phones.first.number : 'Phone not available';

  /// Formatted hours string for display.
  String get hoursDisplay {
    if (hours.isEmpty) return 'Contact facility for hours';
    return hours.map((h) => h.toDisplayString()).join('\n');
  }

  /// [closure], if it still holds at [moment].
  FacilityClosure? closureAt(DateTime moment) =>
      closure?.isInEffect(moment) ?? false ? closure : null;

  /// Checks if the facility is currently open based on operating hours.
  bool get isOpenNow => isOpenAt(DateTime.now());

  /// Whether the facility is open at [moment], by its listed hours. A
  /// facility with no hours on file is never "open" — unknown isn't yes — and
  /// neither is one that has closed, whatever its hours say.
  ///
  /// Hours that close at or before they open run past midnight ("8:00PM to
  /// 6:00AM"), so they count for the evening of their own day and the early
  /// morning of the next.
  bool isOpenAt(DateTime moment) {
    if (hours.isEmpty || closureAt(moment) != null) return false;

    final today = _getDayAbbreviation(moment.weekday);
    final yesterday = _getDayAbbreviation(
      moment.weekday == DateTime.monday ? DateTime.sunday : moment.weekday - 1,
    );
    final minutes = moment.hour * 60 + moment.minute;

    for (final h in hours) {
      if (h.note != null) continue;
      final open = _parseTimeToMinutes(h.opensAt);
      final close = _parseTimeToMinutes(h.closesAt);
      if (open == null || close == null) continue;

      final day = h.day.toLowerCase();
      final runsPastMidnight = close <= open;
      if (day == today) {
        final openNow = runsPastMidnight
            ? minutes >= open
            : minutes >= open && minutes <= close;
        if (openNow) return true;
      }
      if (day == yesterday && runsPastMidnight && minutes <= close) {
        return true;
      }
    }
    return false;
  }

  static String _getDayAbbreviation(int weekday) {
    const days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    return days[weekday - 1];
  }

  static int? _parseTimeToMinutes(String? time) {
    if (time == null) return null;
    final parts = time.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return hour * 60 + minute;
  }

  /// Consolidated high-level group used for marker icons/colors and the small
  /// category icon on cards/lists: the main chip's group, else
  /// [categoryBroad]'s, so the Home groups stay consistent across the app.
  String get primaryCategory => FacilityCategories.groupFor(
        serviceTags.isNotEmpty ? serviceTags.first : categoryBroad,
      );

  const Facility({
    required this.id,
    required this.name,
    required this.description,
    required this.location,
    required this.address,
    required this.city,
    required this.state,
    this.postalCode,
    this.website,
    this.email,
    this.phones = const [],
    this.hours = const [],
    this.services = const [],
    this.serviceTags = const [],
    this.categoryBroad,
    this.categoryDetail,
    this.eligibility,
    this.lastCheckedAt,
    this.closure,
    this.eligibilityRequirements = const {},
    this.servicesSummary,
    this.otherEligibilitySummary,
    this.isFavorite = false,
    this.isVisited = false,
  });

  /// Creates a Facility from a `fct_supabase_full` row (or the equivalent
  /// `facilities_near` RPC row), which joins `FCT_Supabase` with
  /// `DM_Supabase_Eligibility` and adds a computed `app_category` column.
  factory Facility.fromSupabase(Map<String, dynamic> data) {
    final latitude = _parseDouble(data['latitude']);
    final longitude = _parseDouble(data['longitude']);
    final location = LatLng(latitude, longitude);

    final phones = _extractPhones(data);

    var hours = _parseHours(data['hours']);

    final services = _extractServiceNames(data['services']);

    final street = data['street_address'] as String? ?? '';
    final city = data['city'] as String? ?? '';
    final state = data['state'] as String? ?? '';
    final postalCode = data['postal_code'] as String?;
    final address = _formatAddress(street, city, state, postalCode);

    FacilityEligibility? eligibility;
    if (data['operational'] != null || data['proof_of_income'] != null) {
      eligibility = FacilityEligibility.fromSupabase(data);
    }

    // Derive filter map from eligibility (Y→true, N→false, U→omit)
    final eligReqs = eligibility?.toFilterMap() ?? <String, bool>{};

    // Fall back to the eligibility table's free-text hours when the
    // structured JSONB hours are absent.
    if (hours.isEmpty && eligibility?.operatingHours != null) {
      hours = parseOperatingHours(
        eligibility!.operatingHours!,
      );
    }

    return Facility(
      id: data['id'] as String? ?? '',
      name: data['facility_name'] as String? ?? 'Healthcare Facility',
      description: data['facility_description'] as String? ?? '',
      location: location,
      address: address,
      city: city,
      state: state,
      postalCode: postalCode,
      website: data['website_url'] as String?,
      email: data['contact_email'] as String?,
      phones: phones,
      hours: hours,
      services: services,
      serviceTags: _parseServiceTags(data['service_tags']),
      categoryBroad: data['category_broad'] as String?,
      categoryDetail: data['category_detail'] as String?,
      eligibility: eligibility,
      eligibilityRequirements: eligReqs,
      servicesSummary: eligibility?.servicesSummary,
      otherEligibilitySummary: eligibility?.otherEligibilitySummary,
      lastCheckedAt: _parseTimestamp(data['last_checked_at']),
      closure: FacilityClosure.fromColumns(data['closure'], data['reopens_on']),
    );
  }

  /// A `timestamptz` arrives as an ISO 8601 string; anything else is no date.
  static DateTime? _parseTimestamp(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;

  static List<PhoneContact> _extractPhones(Map<String, dynamic> data) {
    final phones = <PhoneContact>[];
    final seenNumbers = <String>{};

    // A list from the map's queries, but a bare number from the view behind
    // favorites and facility links.
    var contactPhones = data['contact_phones'];
    if (contactPhones is String) contactPhones = [contactPhones];
    if (contactPhones is List) {
      for (final phone in contactPhones) {
        final number = phone?.toString();
        if (number != null &&
            number.isNotEmpty &&
            !seenNumbers.contains(number)) {
          seenNumbers.add(number);
          phones.add(PhoneContact(number: number));
        }
      }
    }

    // services JSONB can carry additional, more specific numbers.
    final services = data['services'];
    if (services is List) {
      for (final service in services) {
        if (service is Map) {
          final servicePhones = service['phones'];
          if (servicePhones is List) {
            for (final phone in servicePhones) {
              if (phone is Map) {
                final number = phone['number']?.toString();
                if (number != null &&
                    number.isNotEmpty &&
                    !seenNumbers.contains(number)) {
                  seenNumbers.add(number);
                  phones.add(
                    PhoneContact.fromJson(Map<String, dynamic>.from(phone)),
                  );
                }
              }
            }
          }
        }
      }
    }

    return phones;
  }

  static List<OperatingHours> _parseHours(dynamic hoursData) {
    if (hoursData == null) return [];
    if (hoursData is! List) return [];

    return hoursData
        .whereType<Map<dynamic, dynamic>>()
        .map((h) => OperatingHours.fromJson(Map<String, dynamic>.from(h)))
        .toList();
  }

  /// `service_tags` is a text[]: a list of known keys. An unknown key (a
  /// newer pipeline than this app) is dropped, never shown raw.
  static List<String> _parseServiceTags(dynamic data) {
    if (data is! List) return const [];
    return [
      for (final tag in data)
        if (tag is String && FacilityCategories.isServiceTag(tag)) tag,
    ];
  }

  static List<String> _extractServiceNames(dynamic servicesData) {
    if (servicesData == null) return [];
    if (servicesData is! List) return [];

    return servicesData
        .whereType<Map<dynamic, dynamic>>()
        .map((s) => s['name']?.toString())
        .whereType<String>()
        .where((name) => name.isNotEmpty)
        .toList();
  }

  /// Parses num (double precision columns) or String (legacy text columns).
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  /// Where one day ends and the next begins: a comma with a day after it, so
  /// a comma inside a note doesn't cut the day short.
  static final RegExp _nextDay = RegExp(r',\s*(?=(?:M|T|W|Th|F|Sa|Su)\s*:)');

  /// A day's hours, then an optional note in parentheses.
  static final RegExp _timesAndNote = RegExp(r'^([^(]*)(?:\((.*?)\)?)?$');

  /// "9:00AM-12:00PM", and nothing else.
  static final RegExp _timeRange = RegExp(
    r'^(\d{1,2}:\d{2}\s*[AP]M)\s*-\s*(\d{1,2}:\d{2}\s*[AP]M)$',
    caseSensitive: false,
  );

  /// Parses "M: 9:00AM-5:00PM, T: Closed, …" (days M/T/W/Th/F/Sa/Su) into
  /// structured [OperatingHours]. A day may hold several ranges joined by
  /// "&", and end with a note: "Sa: 9:00AM-12:00PM (1st Saturday only)".
  static List<OperatingHours> parseOperatingHours(String raw) {
    if (raw.isEmpty || raw.toUpperCase() == 'N') return [];

    const dayMap = {
      'M': 'mon',
      'T': 'tue',
      'W': 'wed',
      'Th': 'thu',
      'F': 'fri',
      'Sa': 'sat',
      'Su': 'sun',
    };

    final result = <OperatingHours>[];
    for (final entry in raw.split(_nextDay).map((e) => e.trim())) {
      final colonIdx = entry.indexOf(':');
      if (colonIdx < 0) continue;

      final dayKey = dayMap[entry.substring(0, colonIdx).trim()];
      final match =
          _timesAndNote.firstMatch(entry.substring(colonIdx + 1).trim());
      if (dayKey == null || match == null) continue;
      final times = match.group(1)!.trim();
      final rawNote = match.group(2)?.replaceAll('*', '').trim() ?? '';
      final note = rawNote.isEmpty ? null : rawNote;

      if (times.toLowerCase() == 'closed') {
        result.add(OperatingHours(day: dayKey, isClosed: true, note: note));
        continue;
      }
      // "U": the source lists the day but doesn't know its hours.
      if (times.toUpperCase() == 'U') {
        result.add(OperatingHours(day: dayKey, note: note));
        continue;
      }
      for (final range in times.split('&')) {
        final parts = _timeRange.firstMatch(range.trim());
        if (parts == null) continue;
        result.add(
          OperatingHours(
            day: dayKey,
            opensAt: _convertTo24h(parts.group(1)!),
            closesAt: _convertTo24h(parts.group(2)!),
            note: note,
          ),
        );
      }
    }
    // Nothing but unknown days is no hours at all.
    if (result.every((h) => h.opensAt == null && !h.isClosed)) return [];
    return result;
  }

  /// Converts "9:00AM" / "5:00PM" to 24-hour "09:00" / "17:00".
  static String _convertTo24h(String time) {
    final upper = time.toUpperCase().replaceAll(' ', '');
    final isPm = upper.contains('PM');
    final isAm = upper.contains('AM');
    final cleaned = upper.replaceAll('AM', '').replaceAll('PM', '').trim();
    final parts = cleaned.split(':');
    if (parts.length < 2) return time;

    var hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts[1];

    if (isPm && hour < 12) hour += 12;
    if (isAm && hour == 12) hour = 0;

    return '${hour.toString().padLeft(2, '0')}:$minute';
  }

  static String _formatAddress(
    String street,
    String city,
    String state,
    String? postalCode,
  ) {
    final parts = <String>[];
    if (street.isNotEmpty) parts.add(street);
    if (city.isNotEmpty || state.isNotEmpty) {
      final cityState = [city, state].where((s) => s.isNotEmpty).join(', ');
      if (postalCode != null && postalCode.isNotEmpty) {
        parts.add('$cityState $postalCode');
      } else {
        parts.add(cityState);
      }
    }
    return parts.isNotEmpty ? parts.join(', ') : addressUnavailable;
  }

  Facility copyWith({
    bool? isFavorite,
    bool? isVisited,
  }) {
    return Facility(
      id: id,
      name: name,
      description: description,
      location: location,
      address: address,
      city: city,
      state: state,
      postalCode: postalCode,
      website: website,
      email: email,
      phones: phones,
      hours: hours,
      services: services,
      serviceTags: serviceTags,
      categoryBroad: categoryBroad,
      categoryDetail: categoryDetail,
      eligibility: eligibility,
      lastCheckedAt: lastCheckedAt,
      closure: closure,
      eligibilityRequirements: eligibilityRequirements,
      servicesSummary: servicesSummary,
      otherEligibilitySummary: otherEligibilitySummary,
      isFavorite: isFavorite ?? this.isFavorite,
      isVisited: isVisited ?? this.isVisited,
    );
  }
}

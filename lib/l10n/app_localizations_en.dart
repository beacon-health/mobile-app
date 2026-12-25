// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navMap => 'Map';

  @override
  String get navSettings => 'Settings';

  @override
  String get homeGreeting => 'Find healthcare resources';

  @override
  String get homeFavorites => 'Your favorites';

  @override
  String get homeNoFavorites => 'No favorites yet';

  @override
  String get homeNoFavoritesHint =>
      'Add favorites from the map page to see them here';

  @override
  String get homeFavoritesSignInTitle => 'Sign in to save favorites';

  @override
  String get homeFavoritesSignInHint =>
      'Save your favorite facilities by signing in.';

  @override
  String get homeRecentlyViewed => 'Recently viewed';

  @override
  String get homeNoRecentlyViewed => 'No recently viewed facilities';

  @override
  String get homeNoRecentlyViewedHint =>
      'Tap a facility on the map to see it here.';

  @override
  String get mapSearchLocation => 'Enter ZIP code';

  @override
  String get mapSearchResourcesHint => 'Search for resources';

  @override
  String get mapAreaLabel => 'Map area';

  @override
  String get mapSearchThisArea => 'Search this area';

  @override
  String get mapSearching => 'Searching…';

  @override
  String get mapSwipeUpToView => 'Swipe up to view resources';

  @override
  String get mapResourcesNearYou => 'Resources near you';

  @override
  String get mapNoFacilitiesInArea => 'No facilities in this area';

  @override
  String get mapCantFindFacility =>
      'Can\'t find a facility? Submit a request to add one.';

  @override
  String get mapRequestFacility => 'Request a facility';

  @override
  String get mapLoadFailed => 'Failed to load facilities. Please try again.';

  @override
  String get mapRetry => 'Retry';

  @override
  String get mapUnavailable => 'The map couldn\'t load';

  @override
  String get mapUnavailableDetail =>
      'The list still works. If your browser blocks Google Maps, allow it and reload the page.';

  @override
  String get mapBackToList => 'Back to list';

  @override
  String get placeLoadFailed => 'Couldn\'t load this place';

  @override
  String get placeNotFound => 'This place isn\'t in Beacon';

  @override
  String get placeNotFoundDetail =>
      'It may have closed, or the link may be out of date.';

  @override
  String get placeNotFoundAction => 'Find care near you';

  @override
  String get mapInvalidZip => 'Enter a 5-digit ZIP code.';

  @override
  String mapZipNotFound(String zipCode) {
    return 'Couldn\'t find ZIP code $zipCode.';
  }

  @override
  String get filterOpenNow => 'Open now';

  @override
  String get filterFavorites => 'Favorites';

  @override
  String get filterCategory => 'Category';

  @override
  String get filterPreferences => 'Preferences';

  @override
  String get filterFilters => 'Filters';

  @override
  String get filterClearAll => 'Clear all';

  @override
  String get filterApply => 'Apply';

  @override
  String get eligProofOfIncome => 'Proof of income';

  @override
  String get eligProofOfResidency => 'Proof of address';

  @override
  String get eligInsuranceRequired => 'Health insurance';

  @override
  String get eligReferralRequired => 'A doctor\'s referral';

  @override
  String get prefNoProofOfIncome => 'Don\'t ask for proof of income';

  @override
  String get prefNoProofOfAddress => 'Don\'t ask for proof of address';

  @override
  String get prefNoInsurance => 'Don\'t ask for health insurance';

  @override
  String get prefNoReferral => 'Don\'t ask for a doctor\'s referral';

  @override
  String get prefAcceptsMedicaid => 'Accept Medicaid';

  @override
  String get prefAcceptsWalkIns => 'Accept walk-ins';

  @override
  String get prefAppointmentOnly => 'Require an appointment';

  @override
  String get prefOpenToImmigrants => 'Serve immigrants';

  @override
  String get prefFreeServices => 'Offer free services';

  @override
  String get prefSlidingScale => 'Charge on a sliding scale';

  @override
  String get prefOtherLanguages => 'Serve non-English speakers';

  @override
  String get prefTelehealth => 'Offer telehealth';

  @override
  String get prefWheelchairAccessible => 'Are wheelchair accessible';

  @override
  String get prefServesOutsideArea => 'Serve people outside their area';

  @override
  String get cardHours => 'Hours';

  @override
  String get cardServices => 'Services';

  @override
  String get cardServicesAiDisclaimer =>
      'Summary written by AI. It may contain mistakes.';

  @override
  String get cardAtAGlance => 'At a glance';

  @override
  String get cardContactForHours => 'Contact facility for hours';

  @override
  String get cardOpen247 => 'Open 24/7';

  @override
  String get cardAddressNotAvailable =>
      'Address information not available for this facility';

  @override
  String get chipWalkIns => 'Walk-ins';

  @override
  String get chipFree => 'Free services available';

  @override
  String get chipTelehealth => 'Telehealth';

  @override
  String get chipAccessible => 'Accessible';

  @override
  String get chipSlidingScale => 'Sliding scale';

  @override
  String get chipOtherLanguages => 'Other languages';

  @override
  String get ratingAlreadyRated => 'You already rated this — update it below.';

  @override
  String get ratingDateVisited => 'Date visited';

  @override
  String get ratingRemove => 'Remove';

  @override
  String get ratingSubmit => 'Submit';

  @override
  String get ratingUpdate => 'Update';

  @override
  String get ratingThanks => 'Thanks for your rating!';

  @override
  String get ratingUpdated => 'Rating updated.';

  @override
  String get ratingRemoved => 'Rating removed.';

  @override
  String get ratingSendFailed => 'Couldn\'t send rating. Please try again.';

  @override
  String get ratingRemoveFailed => 'Couldn\'t remove rating. Please try again.';

  @override
  String get ratingSignInRequired => 'Sign in required to rate a facility.';

  @override
  String get requestDialogTitle => 'Request a facility';

  @override
  String get requestDialogIntro =>
      'Tell us about a facility we\'re missing and our team will review it.';

  @override
  String get requestFieldName => 'Facility name *';

  @override
  String get requestFieldNameError => 'Please enter the facility name';

  @override
  String get requestSubmitted =>
      'Request submitted — we\'ll review it soon. Thanks!';

  @override
  String get requestSubmitFailed =>
      'Couldn\'t submit request. Please try again.';

  @override
  String get requestSignInRequired => 'Sign in required to submit a request.';

  @override
  String get settingsYourRatings => 'Your ratings';

  @override
  String get settingsYourRequests => 'Your requests';

  @override
  String get settingsDirectionsApp => 'Directions app';

  @override
  String get settingsAskEachTime => 'Ask each time';

  @override
  String get settingsSignInHint =>
      'Sign in to save favorites and use them on any device.';

  @override
  String get settingsZipUpdated => 'ZIP code updated';

  @override
  String get settingsUpdateZipTitle => 'Update ZIP code';

  @override
  String get settingsZipValidation => 'Enter a 5-digit ZIP code.';

  @override
  String get settingsZipNotFoundError =>
      'Couldn\'t find that ZIP code. If it\'s for a PO box, try one for a street address nearby.';

  @override
  String get settingsZipCheckFailed =>
      'Couldn\'t look up that ZIP code. Check the number and your connection, then try again.';

  @override
  String get commonCheckConnection => 'Check your connection, then try again.';

  @override
  String get commonTooManySearches =>
      'Too many searches in a short time. Wait a minute, then try again.';

  @override
  String get homeFavoritesLoadFailed => 'Couldn\'t load your favorites';

  @override
  String get ratingsLoadFailed => 'Couldn\'t load your ratings';

  @override
  String get requestsLoadFailed => 'Couldn\'t load your requests';

  @override
  String get requestStatusPending => 'Pending';

  @override
  String get requestStatusApproved => 'Approved';

  @override
  String get requestStatusRejected => 'Not approved';

  @override
  String get requestEditTitle => 'Edit request';

  @override
  String get requestEditIntro =>
      'You can change this request until our team reviews it.';

  @override
  String get requestEditSaved => 'Changes saved. We\'ll review them soon.';

  @override
  String get requestEditFailed =>
      'Couldn\'t save your changes. Please try again.';

  @override
  String get requestWithdraw => 'Withdraw';

  @override
  String get requestWithdrawTitle => 'Withdraw this request?';

  @override
  String get requestWithdrawBody =>
      'Our team won\'t review it. You can send a new one any time.';

  @override
  String get requestWithdrawn => 'Request withdrawn.';

  @override
  String get requestWithdrawFailed =>
      'Couldn\'t withdraw your request. Please try again.';

  @override
  String get requestNoLongerPending =>
      'This request is no longer pending, so it can\'t be changed.';

  @override
  String get requestBeingChecked =>
      'We\'re checking this request right now. Please try again in a few minutes.';

  @override
  String get requestStatusWithdrawn => 'Withdrawn';

  @override
  String get locationNotFound =>
      'Couldn\'t find your location. Try again, or use a ZIP code.';

  @override
  String get ratingsEmptyTitle => 'You haven\'t rated any facilities yet.';

  @override
  String get ratingsEmptyHint =>
      'Rate a facility from the map or from Recently Viewed on the Home page. Your ratings show up here.';

  @override
  String ratingsVisitedOn(String date) {
    return 'Visited $date';
  }

  @override
  String get requestsEmptyTitle => 'No requests yet';

  @override
  String get requestsEmptyHint =>
      'Know a facility we\'re missing? Submit a request and we\'ll review it.';

  @override
  String get directionsOpenWith => 'Open directions with';

  @override
  String get directionsChangeLater => 'You can change this later in Settings.';

  @override
  String get directionsOpenFailed => 'Couldn\'t open directions.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsApp => 'App';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsZipCode => 'ZIP code';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsPrivacyPolicy => 'Privacy policy';

  @override
  String get settingsTermsOfService => 'Terms of service';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get settingsSignOutConfirm =>
      'Your favorites and settings stay with your account. They\'re removed from this phone.';

  @override
  String get settingsDeleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This permanently deletes your account, saved favorites, eligibility answers, and settings. Ratings and corrections you submitted stay in the directory but are no longer linked to you. This cannot be undone.';

  @override
  String get deleteAccountConfirm => 'Delete account';

  @override
  String get deleteAccountInProgress => 'Deleting your account…';

  @override
  String get deleteAccountSuccess => 'Your account has been deleted';

  @override
  String get deleteAccountFailed =>
      'Couldn\'t delete your account. Please try again.';

  @override
  String coverageNotice(String states) {
    return 'Beacon currently shows facilities in $states. We\'re adding more states over time.';
  }

  @override
  String get profileTitle => 'Profile';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authContinueWithApple => 'Continue with Apple';

  @override
  String get authContinueAsGuest => 'Continue as guest';

  @override
  String get authOr => 'or';

  @override
  String get authTermsPrefix => 'By continuing, you agree to our ';

  @override
  String get authTermsOfService => 'Terms of Service';

  @override
  String get authAnd => ' and ';

  @override
  String get authPrivacyPolicy => 'Privacy Policy';

  @override
  String get authSelectLanguage => 'Select a language';

  @override
  String get authSignInPromptTitle => 'Sign in to use this feature';

  @override
  String get authSignInPromptBody =>
      'Sign in to save favorites and rate places.';

  @override
  String get authSignInError => 'Sign-in failed. Please try again.';

  @override
  String get authNoGoogleAccount =>
      'There\'s no Google account on this phone. Add one in Settings, then try again.';

  @override
  String get authAppleUnavailable =>
      'Sign in with Apple couldn\'t finish. Check that this iPhone is signed in to an Apple Account in Settings, then try again.';

  @override
  String get authServerUnreachable =>
      'Couldn\'t reach Beacon. Check your connection, or try again in a few minutes.';

  @override
  String get authGoogleUnavailable =>
      'This iPhone couldn\'t open Google\'s sign-in page. Safari may be restricted in Settings. You can continue as a guest instead.';

  @override
  String get locationChoiceTitle => 'How would you like to find resources?';

  @override
  String get locationChoiceSubtitle =>
      'We\'ll use this to show resources near you.';

  @override
  String get locationChoiceUseLocation => 'Use my location';

  @override
  String get locationChoiceUseLocationDesc =>
      'Most accurate. We\'ll ask for permission next.';

  @override
  String get locationChoiceEnterZip => 'Enter a ZIP code';

  @override
  String get locationChoiceEnterZipDesc =>
      'Search one area without sharing your location.';

  @override
  String get locationCurrentLocation => 'Current location';

  @override
  String get locationPermissionDenied =>
      'Location access is off. Turn it on for Beacon in your phone\'s settings.';

  @override
  String get locationPermissionDeniedTitle => 'Location access needed';

  @override
  String get locationPermissionDeniedBody =>
      'To search by your location, turn on location access for Beacon in your phone\'s settings.';

  @override
  String get locationUseMyLocationTooltip => 'Use my location';

  @override
  String get settingsUseMyLocation => 'Use my location';

  @override
  String get settingsUseMyLocationDesc => 'Instead of a ZIP code';

  @override
  String get settingsSignOutSuccess => 'Signed out';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get navProfile => 'Profile';

  @override
  String get profileSignedIn => 'Signed in';

  @override
  String profileSignedInThrough(String provider) {
    return 'Signed in through $provider';
  }

  @override
  String get commonSave => 'Save';

  @override
  String get homeCategoryHealthCare => 'Health Care';

  @override
  String get homeCategoryMentalHealth => 'Mental Health & Recovery';

  @override
  String get homeCategoryHousing => 'Housing & Shelter';

  @override
  String get homeCategoryBasicNeeds => 'Food & Essentials';

  @override
  String get homeCategoryFamilyCommunity => 'Family & Community';

  @override
  String get homeCategoryMoneyJobsLegal => 'Money, Jobs & Legal Help';

  @override
  String get categoryChipMedicalClinic => 'Medical Clinics';

  @override
  String get categoryChipHospital => 'Hospitals';

  @override
  String get categoryChipDentalVision => 'Dental & Vision';

  @override
  String get categoryChipHomeCare => 'Home Care & Hospice';

  @override
  String get categoryChipMentalHealthCare => 'Mental Health Care';

  @override
  String get categoryChipCrisis => 'Crisis Support';

  @override
  String get categoryChipAddiction => 'Addiction Treatment';

  @override
  String get categoryChipRecovery => 'Sober Living';

  @override
  String get categoryChipEmergencyShelter => 'Emergency Shelters';

  @override
  String get categoryChipAbuseShelter => 'Domestic Violence Shelters';

  @override
  String get categoryChipTransitionalHousing => 'Transitional Housing';

  @override
  String get categoryChipAffordableHousing => 'Affordable Housing';

  @override
  String get categoryChipFoodPantry => 'Food Pantries';

  @override
  String get categoryChipMeals => 'Free Meals';

  @override
  String get categoryChipEssentials => 'Clothing & Household Items';

  @override
  String get categoryChipBabySupplies => 'Baby Supplies';

  @override
  String get categoryChipLegal => 'Legal Aid';

  @override
  String get categoryChipJobsEducation => 'Jobs & Education';

  @override
  String get categoryChipFinancialSupport => 'Financial Help';

  @override
  String get categoryChipTransportation => 'Rides & Transportation';

  @override
  String get categoryChipChildrenFamilies => 'Children & Families';

  @override
  String get categoryChipDisability => 'Disability Services';

  @override
  String get categoryChipSeniors => 'Seniors';

  @override
  String get categoryChipVeterans => 'Veterans';

  @override
  String get commonLinkFailed => 'Could not open that link.';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingTagline => 'Find free and low-cost resources near you.';

  @override
  String get zipEntryTitle => 'What\'s your ZIP code?';

  @override
  String get zipEntrySubtitle => 'We\'ll use this to show resources near you.';

  @override
  String get zipEntryInvalid => 'Enter a 5-digit ZIP code.';

  @override
  String get requestFieldWebsite => 'Facility website *';

  @override
  String get requestFieldWebsiteError => 'Please enter the facility website';

  @override
  String get correctionDialogTitle => 'Submit corrections';

  @override
  String get correctionDialogIntro =>
      'Update anything that\'s wrong and our team will review it.';

  @override
  String get correctionFieldName => 'Name';

  @override
  String get correctionFieldWebsite => 'Website';

  @override
  String get correctionFieldPhone => 'Phone';

  @override
  String get correctionFieldHours => 'Hours';

  @override
  String get correctionFieldAddress => 'Address';

  @override
  String get correctionSubmitted =>
      'Correction submitted — we\'ll review it. Thanks!';

  @override
  String get correctionSubmitFailed =>
      'Couldn\'t submit correction. Please try again.';

  @override
  String get requestTypeNew => 'New facility';

  @override
  String get requestTypeCorrection => 'Correction';

  @override
  String get cardRatePromptLead => 'Already visited? ';

  @override
  String get cardRatePromptAction => 'Rate your experience';

  @override
  String get cardCorrectionPromptLead => 'Incorrect info? ';

  @override
  String get cardCorrectionPromptAction => 'Submit corrections here';

  @override
  String zipOutsideCoverage(String states) {
    return 'Beacon isn\'t available in that area yet. It currently covers $states.';
  }

  @override
  String stateName(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'AL': 'Alabama',
        'AK': 'Alaska',
        'AZ': 'Arizona',
        'AR': 'Arkansas',
        'CA': 'California',
        'CO': 'Colorado',
        'CT': 'Connecticut',
        'DE': 'Delaware',
        'DC': 'Washington, D.C.',
        'FL': 'Florida',
        'GA': 'Georgia',
        'GU': 'Guam',
        'HI': 'Hawaii',
        'ID': 'Idaho',
        'IL': 'Illinois',
        'IN': 'Indiana',
        'IA': 'Iowa',
        'KS': 'Kansas',
        'KY': 'Kentucky',
        'LA': 'Louisiana',
        'ME': 'Maine',
        'MD': 'Maryland',
        'MA': 'Massachusetts',
        'MI': 'Michigan',
        'MN': 'Minnesota',
        'MS': 'Mississippi',
        'MO': 'Missouri',
        'MT': 'Montana',
        'NE': 'Nebraska',
        'NV': 'Nevada',
        'NH': 'New Hampshire',
        'NJ': 'New Jersey',
        'NM': 'New Mexico',
        'NY': 'New York',
        'NC': 'North Carolina',
        'ND': 'North Dakota',
        'OH': 'Ohio',
        'OK': 'Oklahoma',
        'OR': 'Oregon',
        'PA': 'Pennsylvania',
        'PR': 'Puerto Rico',
        'RI': 'Rhode Island',
        'SC': 'South Carolina',
        'SD': 'South Dakota',
        'TN': 'Tennessee',
        'TX': 'Texas',
        'UT': 'Utah',
        'VT': 'Vermont',
        'VA': 'Virginia',
        'VI': 'U.S. Virgin Islands',
        'WA': 'Washington',
        'WV': 'West Virginia',
        'WI': 'Wisconsin',
        'WY': 'Wyoming',
        'other': '$code',
      },
    );
    return '$_temp0';
  }

  @override
  String listTwo(String first, String second) {
    return '$first and $second';
  }

  @override
  String listTwoBeforeI(String first, String second) {
    return '$first and $second';
  }

  @override
  String listMany(String rest, String last) {
    return '$rest, and $last';
  }

  @override
  String listManyBeforeI(String rest, String last) {
    return '$rest, and $last';
  }

  @override
  String get listSeparator => ', ';

  @override
  String mapResourcesInView(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resources in this area',
      one: '1 resource in this area',
    );
    return '$_temp0';
  }

  @override
  String mapSearchResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String get mapNothingInView => 'Nothing in this part of the map';

  @override
  String get mapNothingInViewHint => 'Zoom out or move the map to see more.';

  @override
  String get chipMedicaid => 'Medicaid';

  @override
  String get cardIncomeLimit => 'Income limit';

  @override
  String get cardServiceArea => 'Service area';

  @override
  String get labelSeparator => ': ';

  @override
  String get correctionFieldClosed => 'Permanently closed';

  @override
  String get correctionFieldClosedHint =>
      'Turn this on if the location has shut down for good.';

  @override
  String get requestTypeClosure => 'Reported closed';

  @override
  String get homeOpenMap => 'Open map';

  @override
  String filterShowResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count results',
      one: 'Show 1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String get filterOnlyShowPlacesThat => 'Only show places that';

  @override
  String get filterUnconfirmedHint =>
      'Places we\'re not sure about still show, marked \"Not confirmed\".';

  @override
  String get filterClose => 'Close filters';

  @override
  String filterCategoriesSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories',
      one: '1 category',
    );
    return '$_temp0';
  }

  @override
  String get cardDirections => 'Directions';

  @override
  String get cardCall => 'Call';

  @override
  String cardCallNumber(String phone) {
    return 'Call $phone';
  }

  @override
  String get cardWebsite => 'Website';

  @override
  String get cardShare => 'Share';

  @override
  String get shareCopied => 'Details copied';

  @override
  String get shareFailed => 'Couldn\'t share this. Please try again.';

  @override
  String cardSave(String name) {
    return 'Save $name';
  }

  @override
  String cardUnsave(String name) {
    return 'Remove $name from favorites';
  }

  @override
  String get cardShowDetails => 'Show details';

  @override
  String get cardHideDetails => 'Hide details';

  @override
  String get eligProofOfIncomeHint =>
      'Pay stub, tax return, or benefits letter';

  @override
  String get eligProofOfResidencyHint => 'ID, lease, or utility bill';

  @override
  String get authTermsSuffix => '.';

  @override
  String authLanguageButton(String language) {
    return 'Language: $language. Change language';
  }

  @override
  String get zipEntryHelper => '5 digits';

  @override
  String get zipEntryLocationOff =>
      'Location access is off, so enter a ZIP code instead.';

  @override
  String get settingsSignOutTitle => 'Sign out?';

  @override
  String settingsVersionFooter(String version) {
    return 'Beacon $version';
  }

  @override
  String get settingsAccessibility => 'Accessibility';

  @override
  String get settingsMapAsList => 'Open Map as a list';

  @override
  String get settingsMapAsListDesc =>
      'The Map tab opens with its list raised, for screen readers';

  @override
  String get settingsLargerPins => 'Larger map pins';

  @override
  String get settingsLargerPinsDesc => 'Bigger pins and names on the map';

  @override
  String get settingsAppearanceSystem => 'Match device';

  @override
  String get settingsAppearanceLight => 'Light';

  @override
  String get settingsAppearanceDark => 'Dark';

  @override
  String get commonNotSet => 'Not set';

  @override
  String get brandTagline => 'Healthcare made lighter.';

  @override
  String get cardHoursClosed => 'Closed';

  @override
  String get cardHoursUnknown => 'Unknown';

  @override
  String cardLastUpdated(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat('MM/dd/yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Last updated: $dateString';
  }

  @override
  String get cardCopyAddress => 'Copy address';

  @override
  String get cardAddressCopied => 'Address copied';

  @override
  String get visitTitle => 'Before you go';

  @override
  String get visitNotNeeded => 'You don\'t need';

  @override
  String get visitNeeded => 'You\'ll need';

  @override
  String get visitCost => 'Cost';

  @override
  String get visitGoodToKnow => 'Good to know';

  @override
  String get visitAppointment => 'An appointment';

  @override
  String get visitAppointmentHint => 'Book one before you go';

  @override
  String get visitWalkIn => 'An appointment. You can walk in.';

  @override
  String get visitMedicaid => 'Medicaid accepted';

  @override
  String get visitSlidingScaleHint => 'What you pay depends on your income';

  @override
  String get visitNothingKnown => 'We don\'t have this information yet.';

  @override
  String get visitNotSure => 'Not sure if this is for you?';

  @override
  String get visitCallAndAsk => 'Call and ask';

  @override
  String get visitCheckWebsite => 'Check their website';

  @override
  String get cardViewMoreDetails => 'View more details';

  @override
  String get factFreeServices => 'Free services';

  @override
  String factNotConfirmed(String facts) {
    return 'Not confirmed: $facts';
  }

  @override
  String get factServesImmigrants => 'Serves immigrants';

  @override
  String get factServesOutsideArea => 'Serves people outside its area';

  @override
  String get visitWhoFor => 'Who it\'s for';

  @override
  String get factWalkIn => 'Walk in';

  @override
  String get factByAppointment => 'By appointment';

  @override
  String get statusOpen => 'Open';

  @override
  String get statusOpenAllDay => 'Open 24 hours';

  @override
  String get statusClosed => 'Closed';

  @override
  String factBringPapers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bring $count papers',
      one: 'Bring 1 paper',
    );
    return '$_temp0';
  }

  @override
  String distanceMiles(String miles) {
    return '$miles mi';
  }

  @override
  String statusOpenUntil(String time) {
    return 'Open until $time';
  }

  @override
  String statusOpens(String time) {
    return 'Opens $time';
  }

  @override
  String statusOpensDay(String day, String time) {
    return 'Opens $day $time';
  }

  @override
  String get statusTemporarilyClosed => 'Temporarily closed';

  @override
  String statusTemporarilyClosedUntil(String date) {
    return 'Temporarily closed, reopens $date';
  }

  @override
  String get statusPermanentlyClosed => 'Permanently closed';

  @override
  String get closureTemporaryHint => 'Check with them before you go.';

  @override
  String get closurePermanentHint =>
      'This location has shut down. Look for another place on the map.';

  @override
  String get manageFacilities => 'Your facilities';

  @override
  String get manageTeam => 'Beacon team';

  @override
  String get manageAccessFailed =>
      'Couldn\'t check which facilities you manage';

  @override
  String manageWaitingCount(int count) {
    return '$count waiting for review';
  }

  @override
  String get manageNotYours => 'You don\'t manage this facility';

  @override
  String get manageNotYoursHint =>
      'If you work there and should be able to edit it, contact Beacon.';

  @override
  String get manageLoadFailed => 'Couldn\'t load this facility';

  @override
  String managePeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people manage this listing',
      one: 'Only you manage this listing',
    );
    return '$_temp0';
  }

  @override
  String get managePublicPage => 'See public page';

  @override
  String get manageEditListing => 'Edit listing';

  @override
  String get manageEditIntro =>
      'This is what visitors see. Save your changes as you go, then submit them all at the bottom. Beacon reviews every edit before it shows.';

  @override
  String get manageToCheck => 'To check';

  @override
  String get manageStillRight => 'Is everything on your listing still right?';

  @override
  String get manageStillRightYes => 'Yes, still right';

  @override
  String get manageConfirmed => 'Thanks! Your listing is confirmed.';

  @override
  String manageLastConfirmed(String date) {
    return 'Last confirmed $date';
  }

  @override
  String get manageNothingToCheck => 'Nothing to check right now.';

  @override
  String get manageEdit => 'Edit';

  @override
  String manageEditPart(String part) {
    return 'Edit: $part';
  }

  @override
  String get manageAnswer => 'Answer';

  @override
  String get manageAdd => 'Add';

  @override
  String manageAddTo(String part) {
    return 'Add: $part';
  }

  @override
  String get manageWaiting => 'Waiting for Beacon to review';

  @override
  String manageWaitingValue(String value) {
    return 'Waiting for review: $value';
  }

  @override
  String manageSentOn(String date) {
    return 'Sent $date';
  }

  @override
  String get manageTakeBack => 'Take back';

  @override
  String manageTakeBackEdit(String part) {
    return 'Take back: $part';
  }

  @override
  String get manageTakenBack => 'Edit taken back.';

  @override
  String get manageTakeBackLate => 'Beacon has already reviewed this edit.';

  @override
  String get manageDecided => 'Reviewed lately';

  @override
  String manageBeaconNote(String note) {
    return 'Beacon: $note';
  }

  @override
  String get editStatusPending => 'Pending';

  @override
  String get editStatusApproved => 'Approved';

  @override
  String get editStatusDeclined => 'Declined';

  @override
  String get manageClosureHint =>
      'Visitors see this on your listing once Beacon approves it.';

  @override
  String get manageClosureNone => 'Open as usual';

  @override
  String get manageReopens => 'Reopening date';

  @override
  String get manageReopensHint =>
      'Your listing goes back to normal on this day. Leave it out if you don\'t know yet.';

  @override
  String get manageReopensClear => 'Clear the reopening date';

  @override
  String get managePermanentHint => 'Beacon takes the listing off the map.';

  @override
  String get managePartStatus => 'Open or closed';

  @override
  String get managePartContact => 'Phone and website';

  @override
  String get managePartAccess => 'Language and access';

  @override
  String get manageAges => 'Ages served';

  @override
  String get manageAskWalkIn => 'Can visitors walk in?';

  @override
  String get manageAskAppointment => 'Do visitors need an appointment?';

  @override
  String get manageAskReferral => 'Do visitors need a doctor\'s referral?';

  @override
  String get manageAskProofOfAddress => 'Do visitors need proof of address?';

  @override
  String get manageAskProofOfIncome => 'Do visitors need proof of income?';

  @override
  String get manageAskInsurance => 'Do visitors need health insurance?';

  @override
  String get manageAskFree => 'Do you offer free services?';

  @override
  String get manageAskSlidingScale =>
      'Can people pay by income (sliding scale)?';

  @override
  String get manageAskMedicaid => 'Do you accept Medicaid?';

  @override
  String get manageAskLanguages => 'Can you help people in other languages?';

  @override
  String get manageAskTelehealth => 'Do you offer telehealth?';

  @override
  String get manageAskWheelchair => 'Is your building wheelchair accessible?';

  @override
  String get answerYes => 'Yes';

  @override
  String get answerNo => 'No';

  @override
  String get answerByAppointment => 'No, by appointment';

  @override
  String get answerNone => 'Not answered yet';

  @override
  String get manageNotListed => 'Not listed';

  @override
  String get manageStreet => 'Street address';

  @override
  String get manageCity => 'City';

  @override
  String get manageState => 'State';

  @override
  String get manageZip => 'ZIP code';

  @override
  String get manageAddressHint => 'Moving to another state? Contact Beacon.';

  @override
  String get manageRequired => 'Please fill this in';

  @override
  String get managePhoneInvalid =>
      'Enter a 10-digit phone number, like 312-555-0100';

  @override
  String get manageWebsiteInvalid => 'Enter a web address, like example.org';

  @override
  String get manageZipInvalid => 'Enter a 5-digit ZIP code';

  @override
  String manageHoursOpens(String day) {
    return '$day, opens';
  }

  @override
  String manageHoursCloses(String day) {
    return '$day, closes';
  }

  @override
  String get manageHoursAdd => 'Add more hours';

  @override
  String manageHoursAddOn(String day) {
    return '$day: add more hours';
  }

  @override
  String manageHoursRemove(String day, String hours) {
    return '$day: remove $hours';
  }

  @override
  String get manageHoursNote => 'Note, like \"1st and 3rd only\"';

  @override
  String get manageHoursCopy => 'Use Monday\'s hours through Friday';

  @override
  String manageHoursOfDay(String day) {
    return '$day hours';
  }

  @override
  String get manageSave => 'Save changes';

  @override
  String manageUnsentValue(String value) {
    return 'Not submitted yet: $value';
  }

  @override
  String manageUnsentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes ready to submit',
      one: '1 change ready to submit',
    );
    return '$_temp0';
  }

  @override
  String get manageUnsentHint =>
      'Kept on this device until you submit or sign out.';

  @override
  String get manageSubmitTitle => 'Submit these changes?';

  @override
  String get manageSubmitBody =>
      'Beacon reviews each one before visitors see it.';

  @override
  String get manageSubmit => 'Submit';

  @override
  String manageRemoveChange(String part) {
    return 'Remove change: $part';
  }

  @override
  String get manageSend => 'Submit for review';

  @override
  String get manageSent =>
      'Sent to Beacon. Visitors see it once it\'s approved.';

  @override
  String get manageUnchanged =>
      'Nothing new to review. Your listing stays as it is.';

  @override
  String get manageFailed =>
      'That didn\'t work. Check your connection, then try again.';

  @override
  String get reviewTitle => 'Edits to review';

  @override
  String reviewOldestFirst(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count waiting, oldest first',
      one: '1 waiting',
    );
    return '$_temp0';
  }

  @override
  String get reviewWaiting => 'Waiting';

  @override
  String get reviewDone => 'Reviewed';

  @override
  String get reviewNone => 'Nothing to review';

  @override
  String get reviewNoneHint => 'New edits from facility managers show up here.';

  @override
  String get reviewNoneDone => 'No reviewed edits yet';

  @override
  String get reviewLoadFailed => 'Couldn\'t load the edits';

  @override
  String get reviewNotTeam => 'This page is for the Beacon team';

  @override
  String get reviewNotTeamHint => 'Your account doesn\'t have access to it.';

  @override
  String reviewSentBy(String date, String sender) {
    return 'Sent $date by $sender';
  }

  @override
  String get reviewSenderUnknown => 'a manager';

  @override
  String get reviewNow => 'On the listing now';

  @override
  String get reviewBefore => 'Before';

  @override
  String get reviewTheirs => 'Their edit';

  @override
  String get reviewUnusual =>
      'Has accents or unusual characters. Read it closely.';

  @override
  String get reviewContact => 'Has a phone number or link in the text.';

  @override
  String get reviewOwn =>
      'You sent this one, so someone else on the team has to review it.';

  @override
  String reviewApprove(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Approve $count',
      one: 'Approve',
    );
    return '$_temp0';
  }

  @override
  String reviewDecline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Decline $count',
      one: 'Decline',
    );
    return '$_temp0';
  }

  @override
  String reviewDeclineTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Decline $count edits?',
      one: 'Decline this edit?',
    );
    return '$_temp0';
  }

  @override
  String get reviewDeclineNote => 'Why? They see this.';

  @override
  String get reviewApproved => 'Approved. Visitors see it now.';

  @override
  String get reviewDeclined => 'Declined.';

  @override
  String get reviewChanged =>
      'The listing changed in the meantime. Take another look.';

  @override
  String get reviewGone => 'This edit was already reviewed or taken back.';

  @override
  String get reviewSenderGone =>
      'The sender no longer manages this facility. You can only decline it.';

  @override
  String reviewReviewedBy(String date, String reviewer) {
    return 'Reviewed $date by $reviewer';
  }

  @override
  String get reviewPinTitle => 'Where is the new address?';

  @override
  String get reviewPinHint =>
      'Move the map until the pin sits on the building.';

  @override
  String get reviewPinApprove => 'Approve with this pin';

  @override
  String get reviewConfirmTitle => 'Update the listing?';

  @override
  String get reviewConfirmBody =>
      'Visitors see this right away. There\'s no undo, so check it once more.';

  @override
  String get reviewConfirmYes => 'Update listing';

  @override
  String reviewValueNow(String value) {
    return 'Now: $value';
  }

  @override
  String reviewValueNew(String value) {
    return 'New: $value';
  }

  @override
  String get accessAskLead => 'Are you a facility admin? ';

  @override
  String get accessAskAction => 'Request access to edit this page';

  @override
  String get accessManageLead => 'You manage this facility. ';

  @override
  String get accessManageAction => 'Edit it from your dashboard';

  @override
  String get accessWaitingLead => 'You asked to edit this page. ';

  @override
  String get accessWaitingAction => 'See your request';

  @override
  String get accessTitle => 'Request access';

  @override
  String accessIntro(String email) {
    return 'The Beacon team will review this information and may contact you to confirm your role at this facility. You can also reach out to us at $email.';
  }

  @override
  String get accessName => 'Your name';

  @override
  String get accessRole => 'Your role there';

  @override
  String get accessContact => 'Work phone or email';

  @override
  String get accessNote => 'Anything else? (optional)';

  @override
  String get accessSend => 'Send request';

  @override
  String get accessSent => 'Request sent. Follow it on your Profile.';

  @override
  String get accessWaiting =>
      'You already asked for this facility. See your Profile.';

  @override
  String get accessAlready => 'You already manage this facility.';

  @override
  String get accessTooMany =>
      'You\'ve sent several requests lately. Please wait before sending another.';

  @override
  String accessNumber(String number) {
    return 'Request number: $number';
  }

  @override
  String accessNumberHint(String facility) {
    return 'Read this number to Beacon now, on the call to $facility.';
  }

  @override
  String get accessDeclined => 'Access not approved';

  @override
  String accessWithdrawFrom(String facility) {
    return 'Withdraw: $facility';
  }

  @override
  String get accessRequests => 'Access requests';

  @override
  String get accessRequestsNone => 'No requests waiting';

  @override
  String get accessRequestsNoneHint =>
      'People who ask to manage a facility show up here.';

  @override
  String get accessRequestsFailed => 'Couldn\'t load the requests';

  @override
  String accessWho(String name, String role) {
    return '$name, $role';
  }

  @override
  String accessTheirContact(String contact) {
    return 'They gave: $contact. Use it only to arrange the call.';
  }

  @override
  String accessTheirAccount(String email, String date) {
    return 'Account: $email, created $date';
  }

  @override
  String accessManagersAlready(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people already manage it',
      one: '1 person already manages it',
      zero: 'Nobody manages this facility yet',
    );
    return '$_temp0';
  }

  @override
  String accessCallSteps(String name) {
    return '1. Call this number, and no other.\n2. Ask whether $name works there and should edit the page.\n3. Have $name open Beacon, go to Profile, and read you the number that shows.';
  }

  @override
  String get accessNoPhone =>
      'There\'s no number on the listing. Find one on the facility\'s official website before you call.';

  @override
  String accessPhoneEdited(String date) {
    return 'This number was changed through Beacon on $date. Check it on their official website first.';
  }

  @override
  String get accessNumberField => 'Number they read to you';

  @override
  String get accessWrongNumber => 'That isn\'t the number they see';

  @override
  String get accessGive => 'Give access';

  @override
  String accessGiven(String name, String facility) {
    return '$name can now edit $facility.';
  }

  @override
  String get accessDeclineTitle => 'Decline this request?';

  @override
  String get managersTitle => 'Facility managers';

  @override
  String get managersNone => 'No facility managers yet';

  @override
  String get managersFailed => 'Couldn\'t load the managers';

  @override
  String managersSince(String date) {
    return 'Since $date';
  }

  @override
  String managersRemove(String name, String facility) {
    return 'Remove access: $name, $facility';
  }

  @override
  String managersRemoveTitle(String name) {
    return 'Remove $name\'s access?';
  }

  @override
  String managersRemoveBody(String facility) {
    return 'They can\'t edit $facility any more, and their edits still waiting are dropped.';
  }

  @override
  String get managersRemoveYes => 'Remove access';

  @override
  String get managersRemoved => 'Access removed.';

  @override
  String accessPending(String facility) {
    return 'Beacon is reviewing your request for $facility';
  }

  @override
  String get accessPendingHint =>
      'If Beacon calls to confirm your role, tap \"Show number\" and read it out.';

  @override
  String get accessShowNumber => 'Show number';

  @override
  String get accessNoNumberYet =>
      'No number yet. It shows once Beacon starts the call.';

  @override
  String get accessBusy =>
      'Several people have already asked for this facility. Contact Beacon instead.';

  @override
  String get accessStartCall => 'Start the call';

  @override
  String get accessNumberRanOut =>
      'The number ran out. Start the call again for a new one.';

  @override
  String accessPhoneShared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count other listings have this number',
      one: '1 other listing has this number',
    );
    return '$_temp0';
  }

  @override
  String accessDeclinedBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count earlier requests from this account were declined',
      one: '1 earlier request from this account was declined',
    );
    return '$_temp0';
  }

  @override
  String get accessRequestGone =>
      'This request was already answered or withdrawn.';
}

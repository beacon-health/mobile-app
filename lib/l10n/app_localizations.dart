import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('zh')
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get navMap;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Find healthcare resources'**
  String get homeGreeting;

  /// No description provided for @homeFavorites.
  ///
  /// In en, this message translates to:
  /// **'Your favorites'**
  String get homeFavorites;

  /// No description provided for @homeNoFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get homeNoFavorites;

  /// No description provided for @homeNoFavoritesHint.
  ///
  /// In en, this message translates to:
  /// **'Add favorites from the map page to see them here'**
  String get homeNoFavoritesHint;

  /// No description provided for @homeFavoritesSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save favorites'**
  String get homeFavoritesSignInTitle;

  /// No description provided for @homeFavoritesSignInHint.
  ///
  /// In en, this message translates to:
  /// **'Save your favorite facilities by signing in.'**
  String get homeFavoritesSignInHint;

  /// No description provided for @homeRecentlyViewed.
  ///
  /// In en, this message translates to:
  /// **'Recently viewed'**
  String get homeRecentlyViewed;

  /// No description provided for @homeNoRecentlyViewed.
  ///
  /// In en, this message translates to:
  /// **'No recently viewed facilities'**
  String get homeNoRecentlyViewed;

  /// No description provided for @homeNoRecentlyViewedHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a facility on the map to see it here.'**
  String get homeNoRecentlyViewedHint;

  /// No description provided for @mapSearchLocation.
  ///
  /// In en, this message translates to:
  /// **'Enter ZIP code'**
  String get mapSearchLocation;

  /// No description provided for @mapSearchResourcesHint.
  ///
  /// In en, this message translates to:
  /// **'Search for resources'**
  String get mapSearchResourcesHint;

  /// No description provided for @mapAreaLabel.
  ///
  /// In en, this message translates to:
  /// **'Map area'**
  String get mapAreaLabel;

  /// No description provided for @mapSearchThisArea.
  ///
  /// In en, this message translates to:
  /// **'Search this area'**
  String get mapSearchThisArea;

  /// No description provided for @mapSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get mapSearching;

  /// No description provided for @mapSwipeUpToView.
  ///
  /// In en, this message translates to:
  /// **'Swipe up to view resources'**
  String get mapSwipeUpToView;

  /// No description provided for @mapResourcesNearYou.
  ///
  /// In en, this message translates to:
  /// **'Resources near you'**
  String get mapResourcesNearYou;

  /// No description provided for @mapNoFacilitiesInArea.
  ///
  /// In en, this message translates to:
  /// **'No facilities in this area'**
  String get mapNoFacilitiesInArea;

  /// No description provided for @mapCantFindFacility.
  ///
  /// In en, this message translates to:
  /// **'Can\'t find a facility? Submit a request to add one.'**
  String get mapCantFindFacility;

  /// No description provided for @mapRequestFacility.
  ///
  /// In en, this message translates to:
  /// **'Request a facility'**
  String get mapRequestFacility;

  /// No description provided for @mapLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load facilities. Please try again.'**
  String get mapLoadFailed;

  /// No description provided for @mapRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get mapRetry;

  /// No description provided for @mapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The map couldn\'t load'**
  String get mapUnavailable;

  /// No description provided for @mapUnavailableDetail.
  ///
  /// In en, this message translates to:
  /// **'The list still works. If your browser blocks Google Maps, allow it and reload the page.'**
  String get mapUnavailableDetail;

  /// No description provided for @mapBackToList.
  ///
  /// In en, this message translates to:
  /// **'Back to list'**
  String get mapBackToList;

  /// No description provided for @placeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this place'**
  String get placeLoadFailed;

  /// No description provided for @placeNotFound.
  ///
  /// In en, this message translates to:
  /// **'This place isn\'t in Beacon'**
  String get placeNotFound;

  /// No description provided for @placeNotFoundDetail.
  ///
  /// In en, this message translates to:
  /// **'It may have closed, or the link may be out of date.'**
  String get placeNotFoundDetail;

  /// No description provided for @placeNotFoundAction.
  ///
  /// In en, this message translates to:
  /// **'Find care near you'**
  String get placeNotFoundAction;

  /// No description provided for @mapInvalidZip.
  ///
  /// In en, this message translates to:
  /// **'Enter a 5-digit ZIP code.'**
  String get mapInvalidZip;

  /// No description provided for @mapZipNotFound.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find ZIP code {zipCode}.'**
  String mapZipNotFound(String zipCode);

  /// No description provided for @filterOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get filterOpenNow;

  /// No description provided for @filterFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get filterFavorites;

  /// No description provided for @filterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get filterCategory;

  /// No description provided for @filterPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get filterPreferences;

  /// No description provided for @filterFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filterFilters;

  /// No description provided for @filterClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get filterClearAll;

  /// No description provided for @filterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get filterApply;

  /// No description provided for @eligProofOfIncome.
  ///
  /// In en, this message translates to:
  /// **'Proof of income'**
  String get eligProofOfIncome;

  /// No description provided for @eligProofOfResidency.
  ///
  /// In en, this message translates to:
  /// **'Proof of address'**
  String get eligProofOfResidency;

  /// No description provided for @eligInsuranceRequired.
  ///
  /// In en, this message translates to:
  /// **'Health insurance'**
  String get eligInsuranceRequired;

  /// No description provided for @eligReferralRequired.
  ///
  /// In en, this message translates to:
  /// **'A doctor\'s referral'**
  String get eligReferralRequired;

  /// No description provided for @prefNoProofOfIncome.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask for proof of income'**
  String get prefNoProofOfIncome;

  /// No description provided for @prefNoProofOfAddress.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask for proof of address'**
  String get prefNoProofOfAddress;

  /// No description provided for @prefNoInsurance.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask for health insurance'**
  String get prefNoInsurance;

  /// No description provided for @prefNoReferral.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask for a doctor\'s referral'**
  String get prefNoReferral;

  /// No description provided for @prefAcceptsMedicaid.
  ///
  /// In en, this message translates to:
  /// **'Accept Medicaid'**
  String get prefAcceptsMedicaid;

  /// No description provided for @prefAcceptsWalkIns.
  ///
  /// In en, this message translates to:
  /// **'Accept walk-ins'**
  String get prefAcceptsWalkIns;

  /// No description provided for @prefAppointmentOnly.
  ///
  /// In en, this message translates to:
  /// **'Require an appointment'**
  String get prefAppointmentOnly;

  /// No description provided for @prefOpenToImmigrants.
  ///
  /// In en, this message translates to:
  /// **'Serve immigrants'**
  String get prefOpenToImmigrants;

  /// No description provided for @prefFreeServices.
  ///
  /// In en, this message translates to:
  /// **'Offer free services'**
  String get prefFreeServices;

  /// No description provided for @prefSlidingScale.
  ///
  /// In en, this message translates to:
  /// **'Charge on a sliding scale'**
  String get prefSlidingScale;

  /// No description provided for @prefOtherLanguages.
  ///
  /// In en, this message translates to:
  /// **'Serve non-English speakers'**
  String get prefOtherLanguages;

  /// No description provided for @prefTelehealth.
  ///
  /// In en, this message translates to:
  /// **'Offer telehealth'**
  String get prefTelehealth;

  /// No description provided for @prefWheelchairAccessible.
  ///
  /// In en, this message translates to:
  /// **'Are wheelchair accessible'**
  String get prefWheelchairAccessible;

  /// No description provided for @prefServesOutsideArea.
  ///
  /// In en, this message translates to:
  /// **'Serve people outside their area'**
  String get prefServesOutsideArea;

  /// No description provided for @cardHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get cardHours;

  /// No description provided for @cardServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get cardServices;

  /// No description provided for @cardServicesAiDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Summary written by AI. It may contain mistakes.'**
  String get cardServicesAiDisclaimer;

  /// No description provided for @cardAtAGlance.
  ///
  /// In en, this message translates to:
  /// **'At a glance'**
  String get cardAtAGlance;

  /// No description provided for @cardContactForHours.
  ///
  /// In en, this message translates to:
  /// **'Contact facility for hours'**
  String get cardContactForHours;

  /// No description provided for @cardOpen247.
  ///
  /// In en, this message translates to:
  /// **'Open 24/7'**
  String get cardOpen247;

  /// No description provided for @cardAddressNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Address information not available for this facility'**
  String get cardAddressNotAvailable;

  /// No description provided for @chipWalkIns.
  ///
  /// In en, this message translates to:
  /// **'Walk-ins'**
  String get chipWalkIns;

  /// No description provided for @chipFree.
  ///
  /// In en, this message translates to:
  /// **'Free services available'**
  String get chipFree;

  /// No description provided for @chipTelehealth.
  ///
  /// In en, this message translates to:
  /// **'Telehealth'**
  String get chipTelehealth;

  /// No description provided for @chipAccessible.
  ///
  /// In en, this message translates to:
  /// **'Accessible'**
  String get chipAccessible;

  /// No description provided for @chipSlidingScale.
  ///
  /// In en, this message translates to:
  /// **'Sliding scale'**
  String get chipSlidingScale;

  /// No description provided for @chipOtherLanguages.
  ///
  /// In en, this message translates to:
  /// **'Other languages'**
  String get chipOtherLanguages;

  /// No description provided for @ratingAlreadyRated.
  ///
  /// In en, this message translates to:
  /// **'You already rated this — update it below.'**
  String get ratingAlreadyRated;

  /// No description provided for @ratingDateVisited.
  ///
  /// In en, this message translates to:
  /// **'Date visited'**
  String get ratingDateVisited;

  /// No description provided for @ratingRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get ratingRemove;

  /// No description provided for @ratingSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get ratingSubmit;

  /// No description provided for @ratingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get ratingUpdate;

  /// No description provided for @ratingThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks for your rating!'**
  String get ratingThanks;

  /// No description provided for @ratingUpdated.
  ///
  /// In en, this message translates to:
  /// **'Rating updated.'**
  String get ratingUpdated;

  /// No description provided for @ratingRemoved.
  ///
  /// In en, this message translates to:
  /// **'Rating removed.'**
  String get ratingRemoved;

  /// No description provided for @ratingSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send rating. Please try again.'**
  String get ratingSendFailed;

  /// No description provided for @ratingRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove rating. Please try again.'**
  String get ratingRemoveFailed;

  /// No description provided for @ratingSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in required to rate a facility.'**
  String get ratingSignInRequired;

  /// No description provided for @requestDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Request a facility'**
  String get requestDialogTitle;

  /// No description provided for @requestDialogIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us about a facility we\'re missing and our team will review it.'**
  String get requestDialogIntro;

  /// No description provided for @requestFieldName.
  ///
  /// In en, this message translates to:
  /// **'Facility name *'**
  String get requestFieldName;

  /// No description provided for @requestFieldNameError.
  ///
  /// In en, this message translates to:
  /// **'Please enter the facility name'**
  String get requestFieldNameError;

  /// No description provided for @requestSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Request submitted — we\'ll review it soon. Thanks!'**
  String get requestSubmitted;

  /// No description provided for @requestSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t submit request. Please try again.'**
  String get requestSubmitFailed;

  /// No description provided for @requestSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in required to submit a request.'**
  String get requestSignInRequired;

  /// No description provided for @settingsYourRatings.
  ///
  /// In en, this message translates to:
  /// **'Your ratings'**
  String get settingsYourRatings;

  /// No description provided for @settingsYourRequests.
  ///
  /// In en, this message translates to:
  /// **'Your requests'**
  String get settingsYourRequests;

  /// No description provided for @settingsDirectionsApp.
  ///
  /// In en, this message translates to:
  /// **'Directions app'**
  String get settingsDirectionsApp;

  /// No description provided for @settingsAskEachTime.
  ///
  /// In en, this message translates to:
  /// **'Ask each time'**
  String get settingsAskEachTime;

  /// No description provided for @settingsSignInHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save favorites and use them on any device.'**
  String get settingsSignInHint;

  /// No description provided for @settingsZipUpdated.
  ///
  /// In en, this message translates to:
  /// **'ZIP code updated'**
  String get settingsZipUpdated;

  /// No description provided for @settingsUpdateZipTitle.
  ///
  /// In en, this message translates to:
  /// **'Update ZIP code'**
  String get settingsUpdateZipTitle;

  /// No description provided for @settingsZipValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter a 5-digit ZIP code.'**
  String get settingsZipValidation;

  /// No description provided for @settingsZipNotFoundError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find that ZIP code. If it\'s for a PO box, try one for a street address nearby.'**
  String get settingsZipNotFoundError;

  /// No description provided for @settingsZipCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t look up that ZIP code. Check the number and your connection, then try again.'**
  String get settingsZipCheckFailed;

  /// No description provided for @commonCheckConnection.
  ///
  /// In en, this message translates to:
  /// **'Check your connection, then try again.'**
  String get commonCheckConnection;

  /// No description provided for @commonTooManySearches.
  ///
  /// In en, this message translates to:
  /// **'Too many searches in a short time. Wait a minute, then try again.'**
  String get commonTooManySearches;

  /// No description provided for @homeFavoritesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your favorites'**
  String get homeFavoritesLoadFailed;

  /// No description provided for @ratingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your ratings'**
  String get ratingsLoadFailed;

  /// No description provided for @requestsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your requests'**
  String get requestsLoadFailed;

  /// No description provided for @requestStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get requestStatusPending;

  /// No description provided for @requestStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get requestStatusApproved;

  /// No description provided for @requestStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Not approved'**
  String get requestStatusRejected;

  /// No description provided for @requestEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit request'**
  String get requestEditTitle;

  /// No description provided for @requestEditIntro.
  ///
  /// In en, this message translates to:
  /// **'You can change this request until our team reviews it.'**
  String get requestEditIntro;

  /// No description provided for @requestEditSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved. We\'ll review them soon.'**
  String get requestEditSaved;

  /// No description provided for @requestEditFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your changes. Please try again.'**
  String get requestEditFailed;

  /// No description provided for @requestWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get requestWithdraw;

  /// No description provided for @requestWithdrawTitle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw this request?'**
  String get requestWithdrawTitle;

  /// No description provided for @requestWithdrawBody.
  ///
  /// In en, this message translates to:
  /// **'Our team won\'t review it. You can send a new one any time.'**
  String get requestWithdrawBody;

  /// No description provided for @requestWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Request withdrawn.'**
  String get requestWithdrawn;

  /// No description provided for @requestWithdrawFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t withdraw your request. Please try again.'**
  String get requestWithdrawFailed;

  /// No description provided for @requestNoLongerPending.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer pending, so it can\'t be changed.'**
  String get requestNoLongerPending;

  /// No description provided for @requestBeingChecked.
  ///
  /// In en, this message translates to:
  /// **'We\'re checking this request right now. Please try again in a few minutes.'**
  String get requestBeingChecked;

  /// No description provided for @requestStatusWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get requestStatusWithdrawn;

  /// No description provided for @locationNotFound.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find your location. Try again, or use a ZIP code.'**
  String get locationNotFound;

  /// No description provided for @ratingsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t rated any facilities yet.'**
  String get ratingsEmptyTitle;

  /// No description provided for @ratingsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Rate a facility from the map or from Recently Viewed on the Home page. Your ratings show up here.'**
  String get ratingsEmptyHint;

  /// No description provided for @ratingsVisitedOn.
  ///
  /// In en, this message translates to:
  /// **'Visited {date}'**
  String ratingsVisitedOn(String date);

  /// No description provided for @requestsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No requests yet'**
  String get requestsEmptyTitle;

  /// No description provided for @requestsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Know a facility we\'re missing? Submit a request and we\'ll review it.'**
  String get requestsEmptyHint;

  /// No description provided for @directionsOpenWith.
  ///
  /// In en, this message translates to:
  /// **'Open directions with'**
  String get directionsOpenWith;

  /// No description provided for @directionsChangeLater.
  ///
  /// In en, this message translates to:
  /// **'You can change this later in Settings.'**
  String get directionsChangeLater;

  /// No description provided for @directionsOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open directions.'**
  String get directionsOpenFailed;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get settingsApp;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsZipCode.
  ///
  /// In en, this message translates to:
  /// **'ZIP code'**
  String get settingsZipCode;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsPrivacyPolicy;

  /// No description provided for @settingsTermsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get settingsTermsOfService;

  /// No description provided for @settingsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// No description provided for @settingsSignOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Your favorites and settings stay with your account. They\'re removed from this phone.'**
  String get settingsSignOutConfirm;

  /// No description provided for @settingsDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDeleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account, saved favorites, eligibility answers, and settings. Ratings and corrections you submitted stay in the directory but are no longer linked to you. This cannot be undone.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountInProgress.
  ///
  /// In en, this message translates to:
  /// **'Deleting your account…'**
  String get deleteAccountInProgress;

  /// No description provided for @deleteAccountSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your account has been deleted'**
  String get deleteAccountSuccess;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete your account. Please try again.'**
  String get deleteAccountFailed;

  /// No description provided for @coverageNotice.
  ///
  /// In en, this message translates to:
  /// **'Beacon currently shows facilities in {states}. We\'re adding more states over time.'**
  String coverageNotice(String states);

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authContinueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get authContinueWithApple;

  /// No description provided for @authContinueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get authContinueAsGuest;

  /// No description provided for @authOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get authOr;

  /// No description provided for @authTermsPrefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our '**
  String get authTermsPrefix;

  /// No description provided for @authTermsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get authTermsOfService;

  /// No description provided for @authAnd.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get authAnd;

  /// No description provided for @authPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get authPrivacyPolicy;

  /// No description provided for @authSelectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select a language'**
  String get authSelectLanguage;

  /// No description provided for @authSignInPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use this feature'**
  String get authSignInPromptTitle;

  /// No description provided for @authSignInPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save favorites and rate places.'**
  String get authSignInPromptBody;

  /// No description provided for @authSignInError.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Please try again.'**
  String get authSignInError;

  /// Shown when Sign in with Google finds no Google account on the device (Android).
  ///
  /// In en, this message translates to:
  /// **'There\'s no Google account on this phone. Add one in Settings, then try again.'**
  String get authNoGoogleAccount;

  /// Shown when Sign in with Apple fails with Apple's unnamed error 1000, usually no Apple Account on the iPhone.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple couldn\'t finish. Check that this iPhone is signed in to an Apple Account in Settings, then try again.'**
  String get authAppleUnavailable;

  /// Shown when iOS refuses to open the web page Google signs in on, usually because Safari is restricted.
  ///
  /// In en, this message translates to:
  /// **'This iPhone couldn\'t open Google\'s sign-in page. Safari may be restricted in Settings. You can continue as a guest instead.'**
  String get authGoogleUnavailable;

  /// No description provided for @locationChoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'How would you like to find resources?'**
  String get locationChoiceTitle;

  /// No description provided for @locationChoiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll use this to show resources near you.'**
  String get locationChoiceSubtitle;

  /// No description provided for @locationChoiceUseLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get locationChoiceUseLocation;

  /// No description provided for @locationChoiceUseLocationDesc.
  ///
  /// In en, this message translates to:
  /// **'Most accurate. We\'ll ask for permission next.'**
  String get locationChoiceUseLocationDesc;

  /// No description provided for @locationChoiceEnterZip.
  ///
  /// In en, this message translates to:
  /// **'Enter a ZIP code'**
  String get locationChoiceEnterZip;

  /// No description provided for @locationChoiceEnterZipDesc.
  ///
  /// In en, this message translates to:
  /// **'Search one area without sharing your location.'**
  String get locationChoiceEnterZipDesc;

  /// No description provided for @locationCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get locationCurrentLocation;

  /// No description provided for @locationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location access is off. Turn it on for Beacon in your phone\'s settings.'**
  String get locationPermissionDenied;

  /// No description provided for @locationPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Location access needed'**
  String get locationPermissionDeniedTitle;

  /// No description provided for @locationPermissionDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'To search by your location, turn on location access for Beacon in your phone\'s settings.'**
  String get locationPermissionDeniedBody;

  /// No description provided for @locationUseMyLocationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get locationUseMyLocationTooltip;

  /// No description provided for @settingsUseMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get settingsUseMyLocation;

  /// No description provided for @settingsUseMyLocationDesc.
  ///
  /// In en, this message translates to:
  /// **'Instead of a ZIP code'**
  String get settingsUseMyLocationDesc;

  /// No description provided for @settingsSignOutSuccess.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get settingsSignOutSuccess;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @profileSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get profileSignedIn;

  /// No description provided for @profileSignedInThrough.
  ///
  /// In en, this message translates to:
  /// **'Signed in through {provider}'**
  String profileSignedInThrough(String provider);

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @homeCategoryHealthCare.
  ///
  /// In en, this message translates to:
  /// **'Health Care'**
  String get homeCategoryHealthCare;

  /// No description provided for @homeCategoryMentalHealth.
  ///
  /// In en, this message translates to:
  /// **'Mental Health & Recovery'**
  String get homeCategoryMentalHealth;

  /// No description provided for @homeCategoryHousing.
  ///
  /// In en, this message translates to:
  /// **'Housing & Shelter'**
  String get homeCategoryHousing;

  /// No description provided for @homeCategoryBasicNeeds.
  ///
  /// In en, this message translates to:
  /// **'Food & Essentials'**
  String get homeCategoryBasicNeeds;

  /// No description provided for @homeCategoryFamilyCommunity.
  ///
  /// In en, this message translates to:
  /// **'Family & Community'**
  String get homeCategoryFamilyCommunity;

  /// No description provided for @homeCategoryMoneyJobsLegal.
  ///
  /// In en, this message translates to:
  /// **'Money, Jobs & Legal Help'**
  String get homeCategoryMoneyJobsLegal;

  /// Map filter chip for the service tag 'medical_clinic' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Medical Clinics'**
  String get categoryChipMedicalClinic;

  /// Map filter chip for the service tag 'hospital' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Hospitals'**
  String get categoryChipHospital;

  /// Map filter chip for the service tag 'dental_vision' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Dental & Vision'**
  String get categoryChipDentalVision;

  /// Map filter chip for the service tag 'home_care' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Home Care & Hospice'**
  String get categoryChipHomeCare;

  /// Map filter chip for the service tag 'mental_health_care' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Mental Health Care'**
  String get categoryChipMentalHealthCare;

  /// Map filter chip for the service tag 'crisis' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Crisis Support'**
  String get categoryChipCrisis;

  /// Map filter chip for the service tag 'addiction' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Addiction Treatment'**
  String get categoryChipAddiction;

  /// Map filter chip for the service tag 'recovery' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Sober Living'**
  String get categoryChipRecovery;

  /// Map filter chip for the service tag 'emergency_shelter' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Emergency Shelters'**
  String get categoryChipEmergencyShelter;

  /// Map filter chip for the service tag 'abuse_shelter' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Domestic Violence Shelters'**
  String get categoryChipAbuseShelter;

  /// Map filter chip for the service tag 'transitional_housing' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Transitional Housing'**
  String get categoryChipTransitionalHousing;

  /// Map filter chip for the service tag 'affordable_housing' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Affordable Housing'**
  String get categoryChipAffordableHousing;

  /// Map filter chip for the service tag 'food_pantry' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Food Pantries'**
  String get categoryChipFoodPantry;

  /// Map filter chip for the service tag 'meals' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Free Meals'**
  String get categoryChipMeals;

  /// Map filter chip for the service tag 'essentials' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Clothing & Household Items'**
  String get categoryChipEssentials;

  /// Map filter chip for the service tag 'baby_supplies' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Baby Supplies'**
  String get categoryChipBabySupplies;

  /// Map filter chip for the service tag 'legal' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Legal Aid'**
  String get categoryChipLegal;

  /// Map filter chip for the service tag 'jobs_education' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Jobs & Education'**
  String get categoryChipJobsEducation;

  /// Map filter chip for the service tag 'financial_support' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Financial Help'**
  String get categoryChipFinancialSupport;

  /// Map filter chip for the service tag 'transportation' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Rides & Transportation'**
  String get categoryChipTransportation;

  /// Map filter chip for the service tag 'children_families' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Children & Families'**
  String get categoryChipChildrenFamilies;

  /// Map filter chip for the service tag 'disability' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Disability Services'**
  String get categoryChipDisability;

  /// Map filter chip for the service tag 'seniors' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Seniors'**
  String get categoryChipSeniors;

  /// Map filter chip for the service tag 'veterans' (beacon-data service_tags.py).
  ///
  /// In en, this message translates to:
  /// **'Veterans'**
  String get categoryChipVeterans;

  /// No description provided for @commonLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open that link.'**
  String get commonLinkFailed;

  /// No description provided for @onboardingContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingContinue;

  /// No description provided for @onboardingTagline.
  ///
  /// In en, this message translates to:
  /// **'Find free and low-cost resources near you.'**
  String get onboardingTagline;

  /// No description provided for @zipEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s your ZIP code?'**
  String get zipEntryTitle;

  /// No description provided for @zipEntrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll use this to show resources near you.'**
  String get zipEntrySubtitle;

  /// No description provided for @zipEntryInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a 5-digit ZIP code.'**
  String get zipEntryInvalid;

  /// No description provided for @requestFieldWebsite.
  ///
  /// In en, this message translates to:
  /// **'Facility website *'**
  String get requestFieldWebsite;

  /// No description provided for @requestFieldWebsiteError.
  ///
  /// In en, this message translates to:
  /// **'Please enter the facility website'**
  String get requestFieldWebsiteError;

  /// No description provided for @correctionDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Submit corrections'**
  String get correctionDialogTitle;

  /// No description provided for @correctionDialogIntro.
  ///
  /// In en, this message translates to:
  /// **'Update anything that\'s wrong and our team will review it.'**
  String get correctionDialogIntro;

  /// No description provided for @correctionFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get correctionFieldName;

  /// No description provided for @correctionFieldWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get correctionFieldWebsite;

  /// No description provided for @correctionFieldPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get correctionFieldPhone;

  /// No description provided for @correctionFieldHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get correctionFieldHours;

  /// No description provided for @correctionFieldAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get correctionFieldAddress;

  /// No description provided for @correctionSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Correction submitted — we\'ll review it. Thanks!'**
  String get correctionSubmitted;

  /// No description provided for @correctionSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t submit correction. Please try again.'**
  String get correctionSubmitFailed;

  /// No description provided for @requestTypeNew.
  ///
  /// In en, this message translates to:
  /// **'New facility'**
  String get requestTypeNew;

  /// No description provided for @requestTypeCorrection.
  ///
  /// In en, this message translates to:
  /// **'Correction'**
  String get requestTypeCorrection;

  /// No description provided for @cardRatePromptLead.
  ///
  /// In en, this message translates to:
  /// **'Already visited? '**
  String get cardRatePromptLead;

  /// No description provided for @cardRatePromptAction.
  ///
  /// In en, this message translates to:
  /// **'Rate your experience'**
  String get cardRatePromptAction;

  /// No description provided for @cardCorrectionPromptLead.
  ///
  /// In en, this message translates to:
  /// **'Incorrect info? '**
  String get cardCorrectionPromptLead;

  /// No description provided for @cardCorrectionPromptAction.
  ///
  /// In en, this message translates to:
  /// **'Submit corrections here'**
  String get cardCorrectionPromptAction;

  /// No description provided for @zipOutsideCoverage.
  ///
  /// In en, this message translates to:
  /// **'Beacon isn\'t available in that area yet. It currently covers {states}.'**
  String zipOutsideCoverage(String states);

  /// No description provided for @stateName.
  ///
  /// In en, this message translates to:
  /// **'{code, select, AL{Alabama} AK{Alaska} AZ{Arizona} AR{Arkansas} CA{California} CO{Colorado} CT{Connecticut} DE{Delaware} DC{Washington, D.C.} FL{Florida} GA{Georgia} GU{Guam} HI{Hawaii} ID{Idaho} IL{Illinois} IN{Indiana} IA{Iowa} KS{Kansas} KY{Kentucky} LA{Louisiana} ME{Maine} MD{Maryland} MA{Massachusetts} MI{Michigan} MN{Minnesota} MS{Mississippi} MO{Missouri} MT{Montana} NE{Nebraska} NV{Nevada} NH{New Hampshire} NJ{New Jersey} NM{New Mexico} NY{New York} NC{North Carolina} ND{North Dakota} OH{Ohio} OK{Oklahoma} OR{Oregon} PA{Pennsylvania} PR{Puerto Rico} RI{Rhode Island} SC{South Carolina} SD{South Dakota} TN{Tennessee} TX{Texas} UT{Utah} VT{Vermont} VA{Virginia} VI{U.S. Virgin Islands} WA{Washington} WV{West Virginia} WI{Wisconsin} WY{Wyoming} other{{code}}}'**
  String stateName(String code);

  /// No description provided for @listTwo.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String listTwo(String first, String second);

  /// No description provided for @listTwoBeforeI.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String listTwoBeforeI(String first, String second);

  /// No description provided for @listMany.
  ///
  /// In en, this message translates to:
  /// **'{rest}, and {last}'**
  String listMany(String rest, String last);

  /// No description provided for @listManyBeforeI.
  ///
  /// In en, this message translates to:
  /// **'{rest}, and {last}'**
  String listManyBeforeI(String rest, String last);

  /// No description provided for @listSeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listSeparator;

  /// No description provided for @mapResourcesInView.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 resource in this area} other{{count} resources in this area}}'**
  String mapResourcesInView(int count);

  /// List heading while the search bar has text: matches from anywhere in the covered states, not just on screen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String mapSearchResults(int count);

  /// No description provided for @mapNothingInView.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this part of the map'**
  String get mapNothingInView;

  /// No description provided for @mapNothingInViewHint.
  ///
  /// In en, this message translates to:
  /// **'Zoom out or move the map to see more.'**
  String get mapNothingInViewHint;

  /// No description provided for @chipMedicaid.
  ///
  /// In en, this message translates to:
  /// **'Medicaid'**
  String get chipMedicaid;

  /// No description provided for @cardIncomeLimit.
  ///
  /// In en, this message translates to:
  /// **'Income limit'**
  String get cardIncomeLimit;

  /// No description provided for @cardServiceArea.
  ///
  /// In en, this message translates to:
  /// **'Service area'**
  String get cardServiceArea;

  /// No description provided for @labelSeparator.
  ///
  /// In en, this message translates to:
  /// **': '**
  String get labelSeparator;

  /// No description provided for @correctionFieldClosed.
  ///
  /// In en, this message translates to:
  /// **'Permanently closed'**
  String get correctionFieldClosed;

  /// No description provided for @correctionFieldClosedHint.
  ///
  /// In en, this message translates to:
  /// **'Turn this on if the location has shut down for good.'**
  String get correctionFieldClosedHint;

  /// No description provided for @requestTypeClosure.
  ///
  /// In en, this message translates to:
  /// **'Reported closed'**
  String get requestTypeClosure;

  /// No description provided for @homeOpenMap.
  ///
  /// In en, this message translates to:
  /// **'Open map'**
  String get homeOpenMap;

  /// No description provided for @filterShowResults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No results} =1{Show 1 result} other{Show {count} results}}'**
  String filterShowResults(int count);

  /// No description provided for @filterOnlyShowPlacesThat.
  ///
  /// In en, this message translates to:
  /// **'Only show places that'**
  String get filterOnlyShowPlacesThat;

  /// Under "Only show places that": a place with no answer on file is kept, and says so.
  ///
  /// In en, this message translates to:
  /// **'Places we\'re not sure about still show, marked \"Not confirmed\".'**
  String get filterUnconfirmedHint;

  /// No description provided for @filterClose.
  ///
  /// In en, this message translates to:
  /// **'Close filters'**
  String get filterClose;

  /// No description provided for @filterCategoriesSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 category} other{{count} categories}}'**
  String filterCategoriesSelected(int count);

  /// No description provided for @cardDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get cardDirections;

  /// No description provided for @cardCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get cardCall;

  /// No description provided for @cardCallNumber.
  ///
  /// In en, this message translates to:
  /// **'Call {phone}'**
  String cardCallNumber(String phone);

  /// No description provided for @cardWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get cardWebsite;

  /// No description provided for @cardShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get cardShare;

  /// No description provided for @shareCopied.
  ///
  /// In en, this message translates to:
  /// **'Details copied'**
  String get shareCopied;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share this. Please try again.'**
  String get shareFailed;

  /// No description provided for @cardSave.
  ///
  /// In en, this message translates to:
  /// **'Save {name}'**
  String cardSave(String name);

  /// No description provided for @cardUnsave.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from favorites'**
  String cardUnsave(String name);

  /// No description provided for @cardShowDetails.
  ///
  /// In en, this message translates to:
  /// **'Show details'**
  String get cardShowDetails;

  /// No description provided for @cardHideDetails.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get cardHideDetails;

  /// No description provided for @eligProofOfIncomeHint.
  ///
  /// In en, this message translates to:
  /// **'Pay stub, tax return, or benefits letter'**
  String get eligProofOfIncomeHint;

  /// No description provided for @eligProofOfResidencyHint.
  ///
  /// In en, this message translates to:
  /// **'ID, lease, or utility bill'**
  String get eligProofOfResidencyHint;

  /// No description provided for @authTermsSuffix.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get authTermsSuffix;

  /// No description provided for @authLanguageButton.
  ///
  /// In en, this message translates to:
  /// **'Language: {language}. Change language'**
  String authLanguageButton(String language);

  /// No description provided for @zipEntryHelper.
  ///
  /// In en, this message translates to:
  /// **'5 digits'**
  String get zipEntryHelper;

  /// No description provided for @zipEntryLocationOff.
  ///
  /// In en, this message translates to:
  /// **'Location access is off, so enter a ZIP code instead.'**
  String get zipEntryLocationOff;

  /// No description provided for @settingsSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get settingsSignOutTitle;

  /// No description provided for @settingsVersionFooter.
  ///
  /// In en, this message translates to:
  /// **'Beacon {version}'**
  String settingsVersionFooter(String version);

  /// No description provided for @settingsAccessibility.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get settingsAccessibility;

  /// No description provided for @settingsMapAsList.
  ///
  /// In en, this message translates to:
  /// **'Open Map as a list'**
  String get settingsMapAsList;

  /// No description provided for @settingsMapAsListDesc.
  ///
  /// In en, this message translates to:
  /// **'The Map tab opens with its list raised, for screen readers'**
  String get settingsMapAsListDesc;

  /// No description provided for @settingsLargerPins.
  ///
  /// In en, this message translates to:
  /// **'Larger map pins'**
  String get settingsLargerPins;

  /// No description provided for @settingsLargerPinsDesc.
  ///
  /// In en, this message translates to:
  /// **'Bigger pins and names on the map'**
  String get settingsLargerPinsDesc;

  /// No description provided for @settingsAppearanceSystem.
  ///
  /// In en, this message translates to:
  /// **'Match device'**
  String get settingsAppearanceSystem;

  /// No description provided for @settingsAppearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsAppearanceLight;

  /// No description provided for @settingsAppearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsAppearanceDark;

  /// No description provided for @commonNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get commonNotSet;

  /// Tagline shown under the logo on the sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Healthcare made lighter.'**
  String get brandTagline;

  /// Beside a day the facility is closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get cardHoursClosed;

  /// Beside a day whose hours are not known.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get cardHoursUnknown;

  /// When the team last checked a facility's details. The date is always MM/DD/YYYY.
  ///
  /// In en, this message translates to:
  /// **'Last updated: {date}'**
  String cardLastUpdated(DateTime date);

  /// What tapping a facility's street address does, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get cardCopyAddress;

  /// Shown after a facility's address is copied.
  ///
  /// In en, this message translates to:
  /// **'Address copied'**
  String get cardAddressCopied;

  /// Heading of the short lists on an opened facility.
  ///
  /// In en, this message translates to:
  /// **'Before you go'**
  String get visitTitle;

  /// Heading over things a facility does not ask for: health insurance, a doctor's referral…
  ///
  /// In en, this message translates to:
  /// **'You don\'t need'**
  String get visitNotNeeded;

  /// Heading over things a facility asks for: an appointment, proof of address…
  ///
  /// In en, this message translates to:
  /// **'You\'ll need'**
  String get visitNeeded;

  /// Heading over what a visit costs.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get visitCost;

  /// Heading over the listing's own notes, income limit and service area.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get visitGoodToKnow;

  /// Under "You'll need".
  ///
  /// In en, this message translates to:
  /// **'An appointment'**
  String get visitAppointment;

  /// Under "An appointment".
  ///
  /// In en, this message translates to:
  /// **'Book one before you go'**
  String get visitAppointmentHint;

  /// Under "You don't need".
  ///
  /// In en, this message translates to:
  /// **'An appointment. You can walk in.'**
  String get visitWalkIn;

  /// Under "Cost", and on a result row.
  ///
  /// In en, this message translates to:
  /// **'Medicaid accepted'**
  String get visitMedicaid;

  /// Explains "Sliding scale".
  ///
  /// In en, this message translates to:
  /// **'What you pay depends on your income'**
  String get visitSlidingScaleHint;

  /// Under "Before you go" when nothing is on file.
  ///
  /// In en, this message translates to:
  /// **'We don\'t have this information yet.'**
  String get visitNothingKnown;

  /// Leads into "Call and ask" or "Check their website".
  ///
  /// In en, this message translates to:
  /// **'Not sure if this is for you?'**
  String get visitNotSure;

  /// Link that calls the facility.
  ///
  /// In en, this message translates to:
  /// **'Call and ask'**
  String get visitCallAndAsk;

  /// Link shown in place of "Call and ask" for a facility with no phone.
  ///
  /// In en, this message translates to:
  /// **'Check their website'**
  String get visitCheckWebsite;

  /// Opens the page with the address, hours, services and the rest.
  ///
  /// In en, this message translates to:
  /// **'View more details'**
  String get cardViewMoreDetails;

  /// On a result row. Some services are free, not necessarily all.
  ///
  /// In en, this message translates to:
  /// **'Free services'**
  String get factFreeServices;

  /// On a result, the chosen filters its listing has no answer for: "Not confirmed: Telehealth • Walk-ins".
  ///
  /// In en, this message translates to:
  /// **'Not confirmed: {facts}'**
  String factNotConfirmed(String facts);

  /// A fact about one facility; follows "Not confirmed:".
  ///
  /// In en, this message translates to:
  /// **'Serves immigrants'**
  String get factServesImmigrants;

  /// A fact about one facility; follows "Not confirmed:".
  ///
  /// In en, this message translates to:
  /// **'Serves people outside its area'**
  String get factServesOutsideArea;

  /// Label over a facility's own limits on whom it serves: "60+", "Veterans only".
  ///
  /// In en, this message translates to:
  /// **'Who it\'s for'**
  String get visitWhoFor;

  /// On a result row: no appointment needed.
  ///
  /// In en, this message translates to:
  /// **'Walk in'**
  String get factWalkIn;

  /// On a result row: an appointment is needed.
  ///
  /// In en, this message translates to:
  /// **'By appointment'**
  String get factByAppointment;

  /// A facility that is open now.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get statusOpen;

  /// A facility open around the clock today.
  ///
  /// In en, this message translates to:
  /// **'Open 24 hours'**
  String get statusOpenAllDay;

  /// A facility that is closed now, with no known next opening.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get statusClosed;

  /// On a result row: how many papers to bring.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Bring 1 paper} other{Bring {count} papers}}'**
  String factBringPapers(int count);

  /// Distance from the person's location or ZIP code.
  ///
  /// In en, this message translates to:
  /// **'{miles} mi'**
  String distanceMiles(String miles);

  /// A facility that is open now, and when it closes.
  ///
  /// In en, this message translates to:
  /// **'Open until {time}'**
  String statusOpenUntil(String time);

  /// A closed facility that opens later today.
  ///
  /// In en, this message translates to:
  /// **'Opens {time}'**
  String statusOpens(String time);

  /// A closed facility, and the day and time it next opens.
  ///
  /// In en, this message translates to:
  /// **'Opens {day} {time}'**
  String statusOpensDay(String day, String time);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}

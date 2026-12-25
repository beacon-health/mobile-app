# Beacon

A Flutter app that helps people find free and low-cost healthcare and
social-services facilities near them — clinics, mental health and addiction
services, housing and shelter, food assistance, and more.

The facility dataset is nationwide (~144k geocoded facilities), but only
**launched states** are served. A server-side allow-list gates the data, and the
app reads the same list to name the covered states and to check ZIP codes, so a
new state goes live with a single SQL `insert` and no app release.

| | |
|---|---|
| **Platform** | iOS (App Store), Android (Google Play), and the web |
| **Flutter / Dart** | 3.50.4 stable / 3.14.4 (SDK constraint `^3.6.0`) |
| **Android toolchain** | Gradle 9.5.0 · AGP 9.3.3 · Kotlin 2.4.20 |
| **Backend** | Supabase — Postgres + PostGIS, RLS, Sign in with Apple and Google (iOS, web) / Google (Android) |
| **State management** | `provider` + `ChangeNotifier` singletons |
| **Maps** | `google_maps_flutter` (Maps SDK for iOS, for Android, and Maps JavaScript API — separate keys) |
| **Languages** | English, Spanish, Chinese |
| **Bundle ID** | `org.beaconhealth.app` |

---

## Prerequisites

- **Flutter 3.50.4** (stable channel) — check with `flutter --version`. Match
  this exactly: every workflow in `.github/workflows/` pins it, and a newer
  analyzer will fail the build with no code change. Bump them all together.
- **Xcode 27.1+**, so iPhone Duo gets the same full-screen layout as store
  builds, and CocoaPods (`brew install cocoapods`)
- **JDK 17** and the Android SDK, for Android builds
- Access to the **Supabase project** (URL + publishable anon key)
- **A Google Maps API key per platform** — one restricted to iOS + the Maps SDK
  for iOS, one to Android + the Maps SDK for Android, and one to the site's own
  addresses + the Maps JavaScript API. They are separate APIs; a single key
  cannot serve them all.

> CocoaPods needs a UTF-8 locale. If `pod install` dies with
> `Encoding::CompatibilityError` in `unicode_normalize`, your shell has `LANG`
> unset — export `LANG=en_US.UTF-8` and retry.

> This project uses **CocoaPods, not Swift Package Manager**. If you have SPM
> enabled globally in Flutter, turn it off for this repo
> (`flutter config --no-enable-swift-package-manager`) or the iOS build will try
> to re-migrate the plugins.
>
> TestFlight builds differ: their runner keeps Flutter's default, so plugins
> there build with Swift Package Manager. A plugin setting in the `Podfile`
> doesn't reach them.

---

## Getting started

```bash
git clone https://github.com/beacon-health/mobile-app.git
cd mobile-app
flutter pub get
```

**1. Add the Google keys** (gitignored — never commit them). iOS and Android
each need their own platform-restricted Maps key, and iOS also needs the iOS
OAuth client ID for Sign in with Google (see "Key services"):

```bash
echo "GOOGLE_MAPS_API_KEY=<your-ios-maps-key>" > ios/Flutter/Secrets.xcconfig
echo "GOOGLE_IOS_CLIENT_ID=<your-ios-oauth-client-id>" >> ios/Flutter/Secrets.xcconfig
echo "GOOGLE_MAPS_API_KEY=<your-android-maps-key>" >> android/local.properties
```

Without `GOOGLE_IOS_CLIENT_ID`, "Continue with Google" fails on iOS.

**2. Install the iOS pods:**

```bash
cd ios && pod install && cd ..
```

**3. Run**, injecting the Supabase credentials at build time:

```bash
flutter run --dart-define=SUPABASE_URL=https://<project>.supabase.co --dart-define=SUPABASE_ANON_KEY=<publishable-key>
```

The app **throws on startup** if `SUPABASE_URL` or `SUPABASE_ANON_KEY` is
missing — that's deliberate, so a misconfigured build fails loudly instead of
silently showing an empty map.

Optionally add `--dart-define=SENTRY_DSN=<dsn>` for crash reporting. Sentry only
initializes in **release** builds with a DSN present, so debug runs never send
events.

To avoid retyping the defines, put them in a JSON file and use
`--dart-define-from-file=config/dart_defines.json` (that path is gitignored). Copy
`config/dart_defines.json.example` for the full key list — `make run` and the VS Code
launch configs read that file. Sign in with Google additionally needs
`GOOGLE_WEB_CLIENT_ID` (see "Key services").

> Always open **`ios/Runner.xcworkspace`** in Xcode, never `Runner.xcodeproj`.

---

## Project structure

```
lib/
  main.dart                    Entry point: service init, Supabase, Sentry
  app.dart                     MaterialApp, providers, routing
  core/
    constants/                 Routes, legal URLs
    navigation/                The router: every screen's address
    services/                  App-wide singletons (see "Key services")
    theme/                     Design tokens + AppTheme (see design/README.md)
    utils/                     Formatting, ZIP → state and ZIP → place lookups, coverage text
    widgets/                   Shared dialogs, sign-in button, gates
  features/
    auth/                      Onboarding, login, ZIP entry
    home/                      Home page, quick actions, nav bar
    map/
      constants/               Map + filter + category constants
      data/                    Repository + Supabase facility service
      domain/models/           Facility, eligibility, hours
      presentation/            Map page, filters, cards, markers
      utils/                   Map geometry, category icons
    manage/                    Facility managers editing listings, and the Beacon team reviewing them
    profile/                   Profile tab (account, ratings, requests)
    settings/                  Settings, "Your Ratings", "Your Requests"
  l10n/                        ARB files (en/es/zh) + generated localizations
test/                          Unit, widget, and golden tests mirroring lib/
  helpers/                     Fake map, fake data source, app-shell harness
design/                        Brand book, component guidelines + generated token export
tool/                          Repo scripts: golden adoption, Claude Design bundle, ZIP list
web/                           The page the web version starts in, icons, manifest
```

### Architecture at a glance

**Entry flow:** `/` → `LoginPage` (a language picker, then the platform's
sign-in providers, or guest) → `LocationChoicePage` (GPS, or a ZIP on
`ZipEntryPage`) → `MainNavBar`. The pages between
share `OnboardingScaffold`, which draws the back button. Returning users go straight to `MainNavBar`; the `hasCompletedOnboarding`
flag in `SharedPreferences` decides.

**Every screen has an address, and `app_router.dart` is where they meet.** The
addresses are in `AppRoutes`; pages move with `context.go` and `context.push`,
and `redirectFor` decides who may open what: `/` sends people to the right
first screen, and an address inside the app sends someone who hasn't finished
onboarding to the start. `/place/<id>` is open to anyone, so a facility can be
shared; the map hands `PlacePage` the facility it already has, and a link or a
reload looks it up. The four tabs share one page, which is how they keep their
state while the address changes. Phones follow the same router but don't open
web links.

**The window's size picks the layout, never the device.** `ListPlacement` says
where the Map's list goes:

- **Over the map**, on phones. A row opens in place, a tapped pin opens a sheet,
  and so do the filters.
- **Under the map** from `mediumWindowWidth` up: a tablet or an open iPhone Duo
  held upright. From `twoColumnWidth` the list has two columns.
- **Beside the map** from `wideWindowWidth` up: a computer, or a tablet or Duo on
  its side. A medium window too short to stack them gets this too. From the same
  width the tabs move to the side (`MainNavBar`).

Where the list has a place of its own, an open facility and the filters stand in
it, with "Back to list" and everything the details page holds, so the map is
never covered. The size is asked on every build, and the map stays the same
widget in every layout, so resizing or unfolding keeps the camera, whatever is
open, and filters not yet applied.

Home follows the same widths: one column on phones, its two lists side by side
from `twoColumnWidth`, and finding beside returning from `wideWindowWidth`, where
Settings has two columns too. The map cutout is for one column only. Large text
always gets one column. Home's search bar opens the Map's, so there is one search. Every other page keeps its content to a readable
width with `ContentWidth`.

**Folding phones.** Flutter doesn't report an iPhone Duo's fold or its strip (the
column iOS keeps free beside the camera and clock), so `FoldBridge` from
`duo_kit`, above the app in `main.dart`, does; on Android, Flutter reports the
fold itself. Layouts read `FoldGeometry.of(context)`:

- `MainNavBar` puts the tabs in the strip when there is one, below the clock.
- Half open, `MapPage` keeps the list on one side of the fold and the map on the
  other: side by side like a book, map above list like a laptop.
- Flutter keeps dialogs and sheets on one side of the fold. A new sheet passes
  `anchorPoint: FoldAnchor.controls.resolvePoint(context)`, to open in the half
  that lies flat.

Beacon stays upright on every phone except an open iPhone Duo; the Duo and
tablets may turn. iOS decides that in `AppDelegate.swift`, by the size of the screen Beacon is on,
and Android in `main.dart`. `Info.plist` must not set `UIRequiresFullScreen`:
iOS then hides the fold from the app.

**Guest mode is a first-class state.** `GuestModeService.isGuest` is derived
from the Supabase session. Guests can browse, search, and get directions;
Favorites, ratings, and requests are gated by checking `isGuest` and calling
`showSignInPromptDialog(context)`. A gated control stays live and
full-contrast, with a lock — it does something when tapped, so it must not
look disabled. When adding a feature
that writes to Supabase, gate it — RLS will reject anonymous writes anyway, and
a sign-in prompt is a far better experience than a silent failure.

**Coverage follows the database.** `CoverageService` reads `launched_states`
(cached on device, refreshed at startup and before a ZIP is turned away). The
ZIP gate in `ZipCodeService.setZipCode` and the `CoverageNotice` text both come
from it, so never hardcode a state name or a list of states. A ZIP's state
comes from its three-digit prefix (`ZipState`), which needs no network.

**ZIP codes are placed on the device.** `assets/zip_locations.bin` holds the
middle of every ZIP the Census Bureau draws an area for (`ZipLocations`), so a
lookup works offline and tells no one where the person lives. PO box ZIPs have
no area: phones ask their own geocoder about those, and a browser, which has
none, suggests a street-address ZIP nearby. To refresh the list, download the
year's ZCTA Gazetteer file from census.gov and run
`dart run tool/build_zip_locations.dart <file>`.

**Facility queries are server-side and bounded.** `SupabaseFacilityService`
calls the PostGIS `facilities_near` RPC with a lat/lng + radius, capped at 250
rows, with a quantized per-region in-memory cache. The map deliberately **does
not auto-query on pan** — the user taps "Search this area". Don't reintroduce
load-everything-and-filter-on-device; the table is far too large for it. Home
and Map read the repository from a `Provider<FacilityRepositoryBase>`, which is
also how tests hand them a fake.

**The Map page draws; `MapFacilities` knows.** What is loaded, what a search
found beyond it, the chosen filters, and what they leave live in
`map/presentation/providers/map_facilities.dart`, which knows nothing of the
camera, the panel, or any widget. A wide layout can sit on the same class. New
rules about which facilities show belong there or in `FacilityFilterService`,
not in `map_page.dart`.

**A failed read is never an empty one.** The repository throws, and
`UserFavoritesService.loadFavoriteIds` returns null, so each screen can say
that loading failed and offer Retry instead of claiming there is nothing
there. On the Map that goes in the list, so search and the filters stay in
reach, and a search still finds places in every launched state while the area
itself won't load. Home and the Map number their loads and drop an answer that a newer
one has overtaken.

**The search bar reaches past the loaded area.** Typing filters the loaded
facilities at once; when typing pauses (`MapConstants.searchDebounce`), the
`search_facilities` RPC searches every launched state by name, street, city,
ZIP, or kind of place, nearest the map's center first (50 rows, two characters
minimum). Those matches join the list, and the map's pins, only while the text
they were found for is still in the bar. iPhones type a curly apostrophe and
listings hold both kinds, so compare search text with `searchKey` and ask the
server for each of `searchSpellings`.

**The list follows the map.** The list panel shows the loaded facilities that
are on screen and re-syncs whenever the camera comes to rest — client-side, with
no query. The nearest come first: to the saved location while it is on screen,
since that is the distance a row shows, otherwise to the middle of the map. A
text search lists every match, wherever it is ("12 results"), and the Favorites
filter every favorite in the loaded area. Selecting a
facility remembers the camera and deselecting returns to it, unless the user
moved the map in between. Facilities that share an address stay a count bubble
until the zoom at which their fanned-out pins can be told apart
(`MarkerManagementService.groupForZoom`). "Use my location" lands at
`MapConstants.myLocationZoom`: pins apart, names not yet shown. The filter
sheet lists the subcategory chips under Home's six groups
(`FacilityCategories.quickActionGroups`), named by
`FacilityCategoryIcons.groupLabel` and `FacilityCategoryIcons.tagLabel`.

**What a place may ask for is a filter, not a question.** The switches under
"Only show places that" cover papers and cover ("Don't ask for proof of
income", "Accept Medicaid") alongside services ("Accept walk-ins"). They are
`PreferenceRequirement`s: `fieldKey` names the facility column and `wanted` the
answer that fits, a "no" for the four that say what a place requires. They work
for guests too, start off, and live only in `MapFacilities`, so they reset when
the app restarts and nothing about a person's income or insurance is stored.
Older app versions asked in onboarding and on Profile and saved the answers in
`user_settings` (`eligibility`, `preferences`); this one never reads or writes
those columns.

**Nav pages live in an `IndexedStack`** and keep state alive, so `initState`
runs once. Pages that must react to changes made elsewhere (Settings editing the
ZIP, favorites finishing their load)
subscribe to the relevant service in `initState` and re-filter on notify.

**A facility is one card on one surface, and a page for the rest.**
`FacilityCard` is a row of the map's list, expanding in place, and the whole of
the sheet a tapped pin opens. Its header is the name, then `FacilityText.caption`:
distance, kind of place (`category_detail`), and whether it is open. Distance is
measured from the saved location or ZIP, never the middle of the map; with none
saved, the city stands in. A collapsed row adds up to three facts (cost, access,
papers to bring), and keeps the name to one line. Opening a row raises the list
to make room, and closing it lowers a list the row had raised. The whole row
shows and hides the details; the arrow at the header's bottom-right is only a cue. Opened, the
card holds Directions, Call, Website, and Share, then "Before you go"
(`VisitOverview`), and "View more details" pushes `FacilityDetailsPage`: the
address (a tap copies it), description, At a glance, services, hours, "Last
updated" for listings the team has checked (`last_checked_at`), and feedback.
That page is a route, so back returns to the map as it was. In the sheet, a band
a full touch target tall around the handle takes the swipes, since everything
beneath it scrolls. Home's Favorites and Recently viewed both open the card on
the Map.

**"Before you go" says only what is on file.** `VisitFacts` sorts a facility's
Y/N/U eligibility fields into "You don't need", "You'll need", "Cost", and "Good
to know". Unknown appears nowhere, because it must never read as "you don't need
it"; a heading with nothing under it is left out, and a facility with nothing at
all says so and offers a call. "You can walk in" needs `accepts_walkins`: not
being appointment-only doesn't promise it, and a listing that claims both reads
as needing one. "Who it's for" joins `age_restriction` and `restricted_groups`,
in the listing's own words, when the row carries them. There is no field for
ID, so the app makes no claim about one; the listing's own note often does,
under "Good to know".

**A filter never hides an unknown, so a result says when it is one.** Each
"Only show places that…" switch hides only the places known not to match. A
place whose listing has no answer stays, with "Not confirmed: Telehealth" on
its card (`FacilityFilterService.unconfirmed`), and the filter sheet says so.

**Open or closed comes from `OpenStatus`**, which agrees with the Open now
filter. Days the source doesn't know, or qualifies ("1st Saturday only"), are
unknown rather than closed, and the row then says nothing about hours. A
`FacilityClosure` ("Temporarily closed", "Permanently closed") outranks the
hours. A temporary one with a reopening date ends by itself on that day, so
read it through `Facility.closureAt(moment)`, never the bare field.

**Facility managers edit; Beacon Admins approve.** Two kinds of account can do
more than a visitor, and `ListingAccessProvider` says which this one is:

- A **facility manager** runs one or more listings. They ask from the facility's
  own page ("Are you a facility admin?"), and a Beacon Admin confirms it by
  calling the number already on the listing. The form itself promises no call,
  only that the team may be in touch. The person who asked reads out a number
  that only their Profile shows, during that call.
- A **Beacon Admin** is on the Beacon team. They are added in the database,
  never in the app.

Profile lists what each may open. A manager's dashboard (`ManagedFacilityPage`)
shows what to check and what is waiting, and "Edit listing" opens every part of
the public page with an Edit beside it. "Save changes" keeps a part's changes on
the device (`ListingDrafts`, cleared at sign-out), and one "Submit for review"
at the bottom of either page lists them all, old beside new, and sends them
together. An answer the listing lacks shows as not answered rather than as a
choice, so the database keeps its `U` until a manager knows. No edit reaches
visitors by itself: it waits as `pending` until a Beacon Admin approves it in
"Edits to review", after a confirmation that shows the old and the new value. An
approval overwrites the listing and has no undo; a mistake is put right with a
new edit.

`ListingField` is the list of what a manager may change, and `ListingInput`
turns what they type into the values the database takes. The database makes
every decision and answers with a status; an answer the app doesn't know
throws, so it can never pass for success. With `NoListingBackend`, whose
`isAvailable` is false, none of this shows; tests start from it.

**Tabs and map overlays are not routes, so Android's back button is handled by
hand.** `MainNavBar` wraps the shell in a `PopScope`: back first asks
`MapPageState.handleBack()` to close the innermost thing open on the map
(filters in the list's place, facility card, open row, raised list, search text
— the order lives in `mapBackTarget`; a list with a place of its own is never
"raised"), then returns to Home, and only leaves the app from Home.
Dialogs, sheets, and pushed pages are routes and pop on their own. Anything new
that opens over a tab without being a route must be added to that chain.

### Key services

All are `ChangeNotifier` singletons in `lib/core/services/`, initialized in
`main.dart` before `runApp`.

| Service | Responsibility |
|---|---|
| `GuestModeService` | Signed-in vs guest, and the current user, from the Supabase session |
| `CoverageService` | Which states are live, from `launched_states`; drives the ZIP gate and coverage notice |
| `AppleSignInService` | Native Sign in with Apple (iOS) → `signInWithIdToken` |
| `GoogleSignInService` | Native Sign in with Google (Android: Credential Manager; iOS: Google's sign-in sheet) → `signInWithIdToken` |
| `WebSignInService` | Sign-in on the web: off to the provider's own page through Supabase, and back at `/signed-in` |
| `ZipCodeService` | ZIP ↔ coordinates (covered ZIPs only), GPS toggle, onboarding flag; tells an unknown ZIP from a lookup that got no answer |
| `AccessibilitySettings` | Beacon's own accessibility options (open Map as a list, larger pins); device-only |
| `UserSettingsService` | Mirrors settings to the `user_settings` Supabase row, in the background: startup never waits on the network |
| `UserFavoritesService` | Favorites sync, region-independent |
| `FacilityFeedbackService` | Ratings: read / upsert / delete |
| `FacilityRequestService` | New-facility requests, corrections, and "permanently closed" reports; edits and withdrawals while one is pending |
| `RecentFacilitiesService` | Last 3 viewed facilities, persisted locally as a short record; Home looks up the full one before opening it on the Map |
| `MapLauncherService` | Directions chooser + remembered choice. Apple Maps, Google Maps, Waze on iOS; Google Maps, Waze on Android; web links only in a browser |
| `FacilityShareService` | Shares a facility's name, address, and phone: a share sheet on phones, the clipboard in a browser on a computer |
| `ErrorReporter` | `developer.log` in debug, Sentry in release |

**Error handling convention:** never `print` or `debugPrint`. Every catch site
calls `ErrorReporter.instance.report(e, stack, context: 'WhereItHappened')`.
Report bugs, not user choices: expected outcomes such as a declined location
prompt, a phone with no Google account, an iPhone that won't open Google's
sign-in page or can't use Sign in with Apple, a sign-in or session refresh with
no connection, or a coverage refresh that a gateway on the way to the database
gave up on (a bare 502, 503, or 504, or Cloudflare's 521 to 524) return a
status (or are dropped) instead of reaching Sentry. One that has to be thrown
implements `ExpectedFailure`, which `ErrorReporter` drops. The deliberate
exception is `GoogleSignInService`, which on Android reports a Credential
Manager `canceled` because configuration failures arrive with that same code;
only its own "cancelled by the user" message is let through as a choice
(`GoogleSignInService.interpret`). Every `onAuthStateChange` listener passes
`onError: onAuthStreamError(...)`: gotrue puts a failed background refresh on
that stream, and without a handler it escapes as an uncaught error.

**When Supabase can't be reached** (`isGatewayFailure` in `server_reach.dart`),
loading places tries once more, sign-in says so in plain words, and
`ErrorReporter` sends every report to one Sentry issue, so an outage is one
issue rather than one per request.

**Nothing async touches a `BuildContext` after an await.** Read what you need
from it first: marker drawing takes a `MarkerStyle.of(context)` captured before
the first pin, because signing in or out replaces the whole shell mid-loop.

**Sign-in providers by platform:** Sign in with Apple, then Sign in with
Google on iOS (Apple first, the option the App Store asks to see beside any
other); Sign in with Google alone on Android; Google, then Apple, on the web
(Apple only once `appleWebSignInReady` says its web setup is done).
`nativeSignInProvidersFor` is the only place the rule lives (unit-tested), and
every sign-in surface uses `NativeSignInButtons`. Supabase links an Apple and a Google sign-in with the
same verified email into one account; someone who chose Apple's "Hide My
Email" gets a second account if they later use Google.

Google needs the **Web** OAuth client ID as the `GOOGLE_WEB_CLIENT_ID`
dart-define on both platforms, listed first under Client IDs on the Supabase
Google provider. Android also needs an **Android** OAuth client in Google
Cloud for `org.beaconhealth.app` for every key that signs a build people run:
debug, upload, and Play's app-signing key; the Android Maps key restriction
needs the same SHA-1s. iOS needs an **iOS** OAuth client for the same bundle
ID: its ID is `GOOGLE_IOS_CLIENT_ID` in `ios/Flutter/Secrets.xcconfig`, which
`Info.plist` turns into `GIDClientID` and the reversed-ID URL scheme Google's
sheet returns through. It is also listed under Client IDs on Supabase, and
the provider's "Skip nonce check" is on, since Google's iOS SDK adds a nonce
of its own to every ID token.

**Platform differences live in one function each** and take the platform as an
argument so both can be tested: `nativeSignInProvidersFor` for sign-in,
`MapLauncherService.appsFor` / `probeUri` / `directionsUri` for map apps. A map
app's URL scheme must also be declared natively — `<queries>` in
`AndroidManifest.xml`, `LSApplicationQueriesSchemes` in `Info.plist` — or the OS
reports it as not installed; `test/core/config/platform_config_test.dart`
checks the two stay in step.

### The web version

```bash
flutter build web --release --dart-define-from-file=config/dart_defines.json
```

The build in `build/web` is plain files that any host can serve. The host must
answer a path it has no file for with `index.html`, since `/map` and
`/place/<id>` exist only inside the app. For a site in a folder, add
`--base-href /folder/`.

What differs in a browser:

- **Everything in the build is public**, dart-defines included. Only the
  publishable Supabase key, the web client ID, and `GOOGLE_MAPS_WEB_KEY` belong
  there; the Maps key is protected by the addresses Google accepts it from.
- **The map is a page element of its own** and takes the clicks meant for
  anything drawn over it. Wrap whatever sits on a map in `OverMap`.
- **Google Maps arrives as a separate script** (`loadMapsScript`). If it is
  blocked, or Google refuses the key, `MapsAvailability.isMissing` is set and
  the list works without it.
- **Browser-only code** sits behind `core/services/browser.dart`, which gives
  phones a stand-in; importing `package:web` anywhere else breaks their build.
- **A browser says every link opened**, even one it can't open, so nothing
  falls back. Directions uses only addresses that are web pages: Google Maps,
  and on an iPhone or iPad a choice between that and Apple Maps.
- **Sharing sends no link yet.** Setting `publicWebAddress`
  (`core/constants/web_address.dart`) to the site's permanent address adds each
  facility's `/place/<id>` link to what every platform shares.
- **Sign-in leaves the page** and returns to `<site>/signed-in`. Each address
  the site runs at needs that URL under Redirect URLs in Supabase (Auth → URL
  Configuration). Google also needs Supabase's callback URL on the **Web**
  OAuth client, and Apple needs a Services ID with that callback plus a client
  secret, which expires every six months and must be renewed in Supabase.

---

## Backend

Supabase Postgres with PostGIS. The app talks to:

| Object | Purpose |
|---|---|
| `FCT_Supabase` | Facility master table (geocoded, `geom` + GiST index) |
| `DM_Supabase_Eligibility` | Per-facility eligibility attributes |
| `facility_last_checked` | When each listing was last checked (`last_checked_at`); the view and the RPC both return it |
| `fct_supabase_full` | View joining the facility, eligibility, and last-checked tables; its columns are what `facilities_by_ids` returns |
| `facilities_by_ids(ids)` | Full records by id, up to 100 a call — favorites, ratings, recently viewed, and links to a place. Same state allow-list as `facilities_near` |
| `facilities_near(...)` | PostGIS RPC — bounded, distance-sorted proximity search; enforces the state allow-list. Must return the same facility and eligibility columns as the view |
| `search_facilities(q, lat, lng, max_results)` | Text search across every launched state (name, street, city, ZIP, `category_detail`), nearest `lat`/`lng` first. Same columns and state allow-list as `facilities_near`, plus `distance_m` |
| `facility_closures` | Listings that are temporarily or permanently closed. The view and the RPCs return `closure` and `reopens_on`; the map and search leave out permanently closed places |
| `my_access`, `request_facility_access`, `managed_listing`, `submit_facility_edits`, … | What facility managers and Beacon Admins may see and do. Managers, requests, and edits are in tables the API doesn't expose, so a new screen needs a function |
| `launched_states` | Allow-list of live states (`ALL` = nationwide). Enforced by the RPCs and by row-level security, and read by the app |
| `user_favorites`, `user_settings`, `facility_feedback`, `facility_requests` | Per-user data, all protected by owner-only RLS |

Every user table has RLS with `using (auth.uid() = user_id)` **and** a matching
`with check` clause — omitting `with check` makes inserts fail with a 42501.

The app reads facilities only through the three RPCs. They run as their owner,
because row-level security would keep the spatial index from being used, so
each one checks `launched_states` itself. They also count calls per network
address: over the limit they answer 429 with the code `rate_limited`, which the
app turns into a `SearchLimitException` and a message to wait. Counting writes a
row, so they are `volatile` and answer `POST` only.

`facility_requests` holds new-facility requests and corrections
(`request_type`); a correction with `reported_closed = true` is a user saying
the facility has permanently closed.

On the table itself people can submit requests and read their own, nothing
more: the app's roles have no update or delete rights, and the insert grant
lists only the columns the forms fill in. A new form field needs its column
added to that grant.

While a request is `pending`, its sender can change it through
`edit_facility_request(...)` or take it back through
`withdraw_facility_request(id)`, both from "Your requests". They act on the
caller's own row and change only the submitted details, so a new form field
joins `edit_facility_request` too. A saved change stamps `edited_at` and clears
the enrichment and verification results, which puts the request back at the
start of the automatic checks; it is refused while a check is running. A
withdrawn request keeps its row with status `withdrawn`. Anything that records
a review should first recheck that the request is still `pending`.

**Launching a state** is one statement, and the app follows without a release:

```sql
insert into public.launched_states (state_code) values ('OK');
```

**Categories** come from `service_tags` (24 chip keys, the filter dimension:
3-5 under each Home group, every chip a facility offers, main one first),
`category_broad` (13 values, the group of a facility not tagged yet) and
`category_detail` (21 values, searchable). `FacilityCategories` is the single
source of truth: `serviceTagGroups` is the one list of chips, in filter-sheet
order, and it maps chips and broad values into the 6 Home quick-action
groups, each with its own marker icon and color, plus a neutral fallback used
only for unknown/null values. The keys belong to the data pipeline
(`service_tags.py`; a database CHECK refuses others), so regrouping or
renaming chips is an app change: their group in `serviceTagGroups`, their
names in the ARB files (`categoryChip*`, `homeCategory*`). No chip may share
its group's name or one part of it (`facility_formatting_test.dart`). A Home
group tap selects all of its chips, which also finds untagged facilities of
that group; a single chip finds tagged ones only. Search matches chip names in
English and in the reader's language. If the taxonomy changes, update that
file — tests assert the key list and full group coverage, so drift fails CI.

> **Schema and migrations are applied by hand** through the Supabase SQL Editor;
> there is no migration tool in this repo, and the DDL is not tracked here.
> Ask the project owner for the current schema reference before changing
> anything that touches the database.

---

## Development

```bash
flutter analyze                       # must be clean — CI runs --fatal-infos
flutter test                          # unit tests
dart format .                         # CI fails on unformatted code
```

**Linting** is `very_good_analysis` with a few rules relaxed in
`analysis_options.yaml`, and the analyzer's strict type checks are on: spell
out a type it can't work out (`void Function(String)`, `Future<void>.delayed`).
Note that `require_trailing_commas` is **off**: it
fights Dart 3.7+'s "tall style" formatter, which owns line breaking.

### Design system

Style with tokens, never literals: colors from `AppColors` or the
`ColorScheme`, text from `Theme.of(context).textTheme`, and `AppSpacing`,
`AppRadii`, `AppShadows` for layout. Import them all from
`package:beacon_app/core/theme/theme.dart`.

`test/design_system_lint_test.dart` fails CI on hardcoded styles. After changing
a token, regenerate the Claude Design export:

```bash
flutter test test/design_tokens_test.dart --update-goldens
```

The full guide is in [`design/README.md`](design/README.md), with each
component's guidelines in [`design/components/`](design/components). The Beacon
Design System artifact that Claude Design works from is built from these with
`dart run tool/build_design_bundle.dart` and published with `/design-sync` (see
[`.design-sync/NOTES.md`](.design-sync/NOTES.md)).

### Accessibility

The bar is WCAG 2.2 AA, and the app answers to the OS settings rather than
only tolerating them:

| Setting | What Beacon does | Where |
|---|---|---|
| Text size | Every screen reflows to 310%: rows grow, grids drop columns, trailing values move under their titles | each screen; `test/accessibility/large_text_test.dart` |
| Bold text | Steps every weight up (Inter is bundled, so the OS can't) | `AppTheme.adapted` |
| Increase contrast | Switches to themes with stronger outlines | `AppTheme.highContrast*Theme` |
| Reduce motion | Sheets cut instead of sliding; the map jumps instead of flying | `AppMotion.of` / `AppMotion.reduced` |
| Screen readers, Voice Control | Every control has a name that contains its visible label; headings are marked; the result count is announced when it changes | `tooltip` / `Semantics` at each control |
| Keyboard and switch access | Buttons draw a focus ring | `FocusRingBorder` |

Rules that follow from it:

- **Text is at least 11pt and 4.5:1.** Brand colors are for fills and icons;
  text takes `colorScheme.primaryText` / `tertiaryText`.
  `test/core/theme/contrast_test.dart` pins the pairings.
- **Anything tappable is at least 48×48** (`AppSizes.minTouchTarget`), sized
  with a minimum, never a fixed height.
- **State never shows by color alone**: the active tab has a pill and a filled
  icon, a selected option a check mark and a thicker outline.
- **Anything that moves takes its duration from `AppMotion.of(context, …)`.**

Settings → Accessibility adds two options of Beacon's own (`AccessibilitySettings`):
opening the Map tab with its list raised, and larger pins. Both apply as soon
as they're switched.

### Localization

User-facing strings must never be hardcoded. Add the key to **all three** ARB
files in `lib/l10n/` (`app_en.arb`, `app_es.arb`, `app_zh.arb`), then:

```bash
flutter gen-l10n
```

Use it as `AppLocalizations.of(context)!.yourKey`. The three files must stay at
identical key counts.

**Deliberately not translated:** facility names, descriptions, and services
(database content), and rating tag phrases (stored verbatim in the `comment`
column, so translating them would break round-tripping).

### Testing

Tests live in `test/`, mirroring `lib/`. Use `createTestFacility(...)` from
`test/helpers/test_facility.dart` to build fixtures rather than hand-rolling
`Facility` objects, and `pumpThemed(...)` from `test/helpers/pump_app.dart` to
render widgets with the real theme, localizations, and providers.

- **Unit tests** cover services, models, filtering, map geometry, marker
  grouping, and the category taxonomy.
- **Widget tests** cover the shared components, the facility card, "Before you
  go", the details page, the list panel, the dialogs, sign-in, Settings, Profile, and the first-run flow.
- **Accessibility tests** (`test/accessibility/`) run every screen at 200% and
  310% text on a small phone, in English and Spanish, and fail on any
  overflow. `test/core/theme/contrast_test.dart` holds the painted color
  pairings to WCAG AA.
- **Shell tests** run the real `MainNavBar` — Home, Map, Profile, Settings —
  over a fake map and a fake data source: Android back in every state, the
  list following the map, cluster taps, selection, location changes, guest
  locks, filters. `pumpAppShell` and `FakeFacilityRepository` are in
  `test/helpers/app_shell.dart`; `FakeGoogleMaps`
  (`test/helpers/fake_google_maps.dart`) stands in for the Maps SDK and lets a
  test move the camera or tap a marker. `pressBack(tester)` presses Android's
  back button.
- **Managing listings** is tested over `FakeListings`
  (`test/helpers/fake_listings.dart`), which stands in for the database and
  records what the app asked of it. Pass it as `listings:` to `pumpThemed` or
  `pumpAppShell`; without it the feature is hidden.
- **Signed-in services** that read the Supabase session directly are tested
  over `FakeSupabase` (`test/helpers/fake_supabase.dart`), a real client whose
  server is a function in the test: account deletion, settings sync, favorites.
- **Guard tests** fail CI on drift that no build catches:
  `test/core/config/platform_config_test.dart` (native manifest and plist
  entries the Dart code relies on), `test/l10n_lint_test.dart` (the three ARB
  files agree; no sentence-like string literal outside them), and
  `test/design_system_lint_test.dart` (no hardcoded styles).
- **Golden tests** (`test/goldens/`) snapshot the component gallery, the
  facility card, and the onboarding, login, settings, and guest-profile
  screens in light and dark. Screens without platform-specific pieces render
  under both iOS and Android against a single image, so the two platforms
  can't drift apart.

  Golden images are canonical on **Linux**, because macOS rasterizes glyphs
  differently. They run in CI and skip locally on macOS. After an intentional
  visual change, push and let CI fail: it uploads the new renders and diffs as
  the `golden-failures` artifact. Review them, then adopt them with:

  ```bash
  tool/update_goldens_from_ci.sh
  ```

Plugins are faked through their method channels (see `resetAppState` in
`test/helpers/app_shell.dart`), so no mocking packages are needed;
`mockPlatformServices()` stubs the ones screens touch on first build. Run a
test on both platforms with `variant: TargetPlatformVariant.only(...)` or
`shippingPlatforms`.

Tests draw every glyph as a full-width block, about twice as wide as the real
typeface, so a row that fits on a phone can overflow in a test; give such a
test a wider surface.

Not covered by any automated test: the native sign-in sheets, and anything
that depends on how a store build is signed (see "Releasing").

---

## CI/CD

| Workflow | Trigger | Does |
|---|---|---|
| `.github/workflows/ci.yml` | push / PR to `main` | format check, `flutter analyze --fatal-infos`, `flutter test`, a debug Android build and the release build's lint, a web build, and a check that the Android build requests only the permissions in `android/permissions.txt`; uploads a `golden-failures` artifact when a golden test fails; merges Dependabot's patch updates |
| `.github/workflows/ios-build.yml` | push to `main` (docs ignored), or manual | builds and uploads to TestFlight via Fastlane |
| `.github/workflows/android-build.yml` | push to `main` (docs ignored), or manual | builds a signed AAB and uploads to the Play internal track via Fastlane |
| `.github/workflows/web-preview.yml` | manual only | builds the web version and publishes it to GitHub Pages for testing, hidden from search engines; Pages must be on, with GitHub Actions as its source |

- **PR CI never builds iOS.** Changes that touch native iOS code (plugin
  bumps, the Podfile, Xcode settings) need a local
  `flutter build ios --release --no-codesign` before merging.
- **Every merge to `main` ships builds** to Play's internal track and to
  TestFlight; only `**.md` / `docs/**` changes are skipped. Each workflow
  cancels its in-progress run, so merge related PRs in one sitting and only
  the last build completes. Dependabot's patch updates are the exception: they
  ship with the next merge.
- **TestFlight builds use GitHub's `xcode-27` runner**, not `macos-latest`. Apps
  built with Xcode 26 run in a smaller window on iPhone Duo; filling its
  screens takes the iOS 27.1 SDK or later.
- **Each App Store release needs a version bump** in `pubspec.yaml`. Once a
  version is approved, TestFlight rejects further builds on it (ITMS-90186, "the
  pre-release train is closed"), so `ios-build.yml` fails until the bump lands.
- **Beacon runs on iPad as an iPad app.** Apple doesn't let a later version drop
  it, and the App Store listing needs at least one 13-inch iPad screenshot
  (2064 × 2752 or 2048 × 2732, either way up).

TestFlight uses **automatic signing with an App Store Connect API key** — no
Fastlane Match, no certificates repo. Every run signs with the team's one
Apple Distribution certificate, which the `beta` lane imports from the
`IOS_DISTRIBUTION_CERT_P12_BASE64` / `IOS_DISTRIBUTION_CERT_PASSWORD` secrets
into a temporary keychain; the API key (**App Manager** access) lets Xcode
fetch or create the provisioning profile. Without the imported certificate, a
fresh runner creates a new one every time ("Created by API" in the developer
portal) until Apple's limit fails the build. To replace the certificate: create
an Apple Distribution certificate in Xcode (Settings → Accounts → Manage
Certificates), export it from Keychain Access as a `.p12` with a password,
store `base64 -i cert.p12` and the password in those two secrets, and delete
the file. The build number is `1000 + github.run_number`, so uploads never
collide.

**Location is only ever asked for while in use.** geolocator's request for
"always" access is compiled out with `BYPASS_PERMISSION_LOCATION_ALWAYS`, so the
binary never references it and App Store Connect doesn't ask for an
`NSLocationAlwaysAndWhenInUseUsageDescription` (ITMS-90683). It is set twice:
in the `Podfile` for CocoaPods builds, and as an environment variable in
`ios-build.yml`, whose runner uses Flutter's default, Swift Package Manager.
The workflow checks the built app, and `platform_config_test.dart` checks both
settings. Don't add the key.

Android releases are signed in CI with the upload key, rebuilt from secrets
because the keystore and `android/key.properties` are gitignored; the workflow
deletes both afterwards. A local release build without `android/key.properties`
falls back to debug keys: it runs, but can't be uploaded to Play. Play uploads
authenticate with **Workload Identity Federation** rather than a
service-account key — GitHub's OIDC token is exchanged for short-lived Google
credentials, so nothing long-lived is stored.

The Play upload needs three things outside this repository: the
`PLAY_UPLOAD_ENABLED` repository variable set to `true`, the **Google Play
Android Developer API** enabled in the Google Cloud project the service account
lives in, and that service account added in Play Console (Users and
permissions) with permission to release the app to testing tracks. The signed
bundle is kept as the `beacon-release-aab` artifact either way, so a build can
be uploaded by hand.

**Plugins can add Android permissions.** Their manifests are merged into the
app's, so a dependency bump can ship a permission nobody asked for, and Play
refuses an upload that carries certain permissions (foreground services, for
one) until they are declared in Play Console. `tool/check_android_permissions.sh`
fails CI when the built app's permissions differ from `android/permissions.txt`.
If Beacon doesn't use a new permission, remove it in the app manifest with
`tools:node="remove"`, as is done for geolocator's foreground-service
permission.

**Dependabot's patch updates merge themselves.** Each Monday Dependabot gathers
the patch updates that have been out for a week into one PR, and opens a PR each
for the larger ones. When the other CI jobs pass, the Merge Patch Updates job
merges the PR if `tool/check_patch_updates.sh` finds that every package in
`pubspec.lock`, including the ones Beacon doesn't name itself, moved by a patch
version at most. Everything else stays open for review, because CI can't see
what an update does on a device. The job also leaves the PR open if `main` moved
while the checks ran; comment `@dependabot rebase` to try again.

GitHub starts no workflows for that merge, since it is made with the workflow's
own `GITHUB_TOKEN`. It ships no build and cancels none, and the updates go out
with the next merge that isn't docs-only. To send them out sooner, run both
release workflows by hand. PR CI doesn't build iOS, so if the next TestFlight
build fails on a plugin, check the updates merged since the last one.

Required GitHub secrets:

| Secret | Used by |
|---|---|
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | both release workflows |
| `SENTRY_DSN`, `SENTRY_AUTH_TOKEN` | both (symbol upload is skipped when the token is absent) |
| `GOOGLE_WEB_CLIENT_ID` | both (Sign in with Google) |
| `GOOGLE_MAPS_API_KEY`, `GOOGLE_IOS_CLIENT_ID` | iOS |
| `GOOGLE_MAPS_API_KEY_ANDROID` | Android |
| `GOOGLE_MAPS_WEB_KEY` | Web preview |
| `APP_STORE_CONNECT_API_KEY_ID`, `..._ISSUER_ID`, `..._CONTENT` | iOS / TestFlight |
| `IOS_DISTRIBUTION_CERT_P12_BASE64`, `IOS_DISTRIBUTION_CERT_PASSWORD` | iOS signing (the one distribution certificate) |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | Android signing |
| `GCP_WORKLOAD_IDENTITY_PROVIDER`, `GCP_PLAY_PUBLISHER_SA` | Play upload (keyless) |

---

## Releasing

1. Bump `version` in `pubspec.yaml`.
2. Merge the release's PRs into a `release/<version>` branch (`git merge
   --no-ff`, one merge per PR), let CI run on the combination, and merge
   that PR into `main` with a **merge commit**, so each PR shows as merged.
   One push to `main` means one TestFlight and one Play build.
3. **Smoke-test the store-installed builds** before promoting them. Play
   re-signs with its own key and TestFlight builds use the release SDK, so
   these only show up there: sign in, check that map tiles load, open
   directions, and on Android press back from each tab.
4. Promote, then launch any new state with the `launched_states` insert under
   "Backend".

---

## Monitoring

Crashes and errors go to **Sentry**. Only release builds report; debug builds
log through `developer.log`, and a web build opened on `localhost` reports
nothing. Sentry starts before every other service in
`main.dart`, so a failure while the app is starting is reported too. A commit
message containing `Fixes BEACON-<n>` resolves that issue when the commit
reaches `main`.

---

## Troubleshooting

**The map renders as a uniform grey rectangle.** Almost always Google Maps
billing, not code — the SDK logs success and silently returns blank tiles. Check
Google Cloud → Billing, that "Maps SDK for iOS" / "Maps SDK for Android" is
enabled, and — on Android — that the key's package name and SHA-1 restriction
match the signing key of the build you're running.

**Startup throws about `SUPABASE_URL`.** You ran `flutter run` without the
`--dart-define` flags. See "Getting started".

**Android: the Google account picker closes instantly, or nothing happens.**
Credential Manager reports misconfiguration as a user cancel. Check the Android
OAuth client's package name and SHA-1 against the build, and that
`GOOGLE_WEB_CLIENT_ID` is the **Web** client ID, not the Android one.

**TestFlight build fails on the distribution certificate** — "maximum number
of certificates", or `IOS_DISTRIBUTION_CERT_P12_BASE64 is not set`. The
imported certificate is missing, expired, or revoked. Revoke the stale
"Created by API" certificates in the developer portal and replace the secrets
(see "CI/CD").

**iOS: tapping "Continue with Google" fails or closes the app.**
`GOOGLE_IOS_CLIENT_ID` is missing from `ios/Flutter/Secrets.xcconfig` (or from
the iOS workflow's secrets), so `Info.plist` has no client ID or URL scheme.
"Unacceptable audience" from Supabase means the iOS client ID isn't listed
under Client IDs on the Google provider.

**Android: Google sign-in works locally but fails on Play installs** with
`[16] Account reauth failed`. Play re-signs releases with the Play App Signing
key, and that key's SHA-1 isn't registered. Add it to an Android OAuth client
and the Android Maps key restriction (see "Key services").

**Ratings or requests fail to submit.** A required table, column, or unique
constraint hasn't been applied to the Supabase project. A 42501 specifically
means an RLS policy is missing its `with check` clause.

**No facilities appear anywhere.** Either the state you're searching isn't in
`launched_states`, or you're outside the fixed 5-mile radius. A ZIP in a
launched state (e.g. `60613`) is the reliable test case.

**A facility field is always empty in the map list but shows for favorites**,
or the other way round. Either the `facilities_near` RPC or the view isn't
returning that column, or the two return it in different shapes, which
`Facility.fromSupabase` must accept: `contact_phones` is a list from the RPC
and a bare number from the view.

**The web map says "The map couldn't load."** The build has no
`GOOGLE_MAPS_WEB_KEY`, the key doesn't allow the address you're on (the browser
console names the reason), or something blocks Google Maps.

**The Play upload step fails.** The message from Google says which piece is
missing:

- *"Google Play Android Developer API has not been used in project…"* — enable
  that API in the Cloud project.
- *"The caller does not have permission"* — the upload service account isn't a
  Play Console user with release access to the app.
- *"You must let us know whether your app uses any Foreground Service
  permissions"* (or a similar request for a declaration) — the bundle requests
  a permission Play wants declared. Usually a plugin added it; see "Plugins can
  add Android permissions" under CI/CD.

After fixing it, re-run the failed job; nothing needs rebuilding by hand.

**Android back leaves the app from a new screen.** That screen isn't a route.
See "Tabs and map overlays are not routes" under Architecture.

**Pod or build errors after pulling.** `cd ios && pod install`. If Xcode starts
converting plugins to Swift Package Manager, disable SPM (see Prerequisites).

**Every marker is a neutral grey pin and the Category filter matches nothing.**
The `fct_supabase_full` view and the `facilities_near` RPC aren't returning
`service_tags` / `category_broad` / `category_detail`. Both must expose those
columns.

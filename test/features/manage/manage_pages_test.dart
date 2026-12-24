import 'package:beacon_app/core/constants/app_routes.dart';
import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/features/manage/data/listing_drafts.dart';
import 'package:beacon_app/features/manage/data/listing_repository.dart';
import 'package:beacon_app/features/manage/domain/listing.dart';
import 'package:beacon_app/features/manage/presentation/pages/access_requests_page.dart';
import 'package:beacon_app/features/manage/presentation/pages/edit_listing_page.dart';
import 'package:beacon_app/features/manage/presentation/pages/edit_reviews_page.dart';
import 'package:beacon_app/features/manage/presentation/pages/facility_managers_page.dart';
import 'package:beacon_app/features/manage/presentation/pages/managed_facility_page.dart';
import 'package:beacon_app/features/manage/presentation/widgets/edit_status_chip.dart';
import 'package:beacon_app/features/manage/presentation/widgets/option_chip.dart';
import 'package:duo_kit/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_shell.dart';
import '../../helpers/fake_listings.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/test_facility.dart';

void main() {
  late FakeListings listings;

  setUp(() {
    listings = FakeListings();
  });

  Future<void> signIn(WidgetTester tester) async {
    await resetAppState(tester);
    GuestModeService().debugUser =
        testUser(email: 'ana@example.org', name: 'Ana Diaz');
  }

  /// Opens [location] in the real app, signed in.
  Future<FakeFacilityRepository> open(
    WidgetTester tester,
    String location, {
    Size size = const Size(1000, 2400),
  }) async {
    await signIn(tester);
    final facilities = FakeFacilityRepository([
      createTestFacility(id: 'clinic', name: 'Near North Health Service'),
    ]);
    await pumpAppShell(
      tester,
      repository: facilities,
      location: location,
      listings: listings,
      size: size,
    );
    return facilities;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  /// Saves the open form, then submits everything from the bottom of the page.
  Future<void> save(WidgetTester tester) =>
      tap(tester, find.text('Save changes'));
  Future<void> submit(WidgetTester tester) async {
    await tap(tester, find.text('Submit for review'));
    await tap(tester, find.text('Submit'));
  }

  /// A question of the open form.
  Finder question(String text) => find
      .ancestor(
        of: find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(text),
        ),
        matching: find.byType(Column),
      )
      .first;
  Finder answer(String text, String answer) =>
      find.descendant(of: question(text), matching: find.text(answer));

  void manage(ManagedListing listing) {
    listings.listings[listing.id] = listing;
    listings.accessNow = ListingAccess(
      facilities: [
        ManagedFacility(
          id: listing.id,
          name: listing.name,
          pending: listing.pending.length,
        ),
      ],
    );
  }

  group('Profile', () {
    testWidgets('shows nothing extra to an ordinary person', (tester) async {
      await open(tester, AppRoutes.profile);
      expect(find.text('Your facilities'), findsNothing);
      expect(find.text('Beacon team'), findsNothing);
    });

    testWidgets('a failed check says so, and can be tried again',
        (tester) async {
      listings.offline = true;
      await open(tester, AppRoutes.profile);
      expect(
        find.text("Couldn't check which facilities you manage"),
        findsOneWidget,
      );
      listings.offline = false;
      manage(testListing());
      await tap(tester, find.text('Retry'));
      expect(find.text('Near North Health Service'), findsWidgets);
    });

    testWidgets('leads a manager to their facility, and back returns',
        (tester) async {
      manage(testListing());
      await open(tester, AppRoutes.profile);
      await tap(tester, find.text('Near North Health Service').last);
      expect(find.byType(ManagedFacilityPage), findsOneWidget);
      await pressBack(tester);
      expect(find.byType(ManagedFacilityPage), findsNothing);
      expect(find.text('Your facilities'), findsOneWidget);
    });

    testWidgets('leads the Beacon team to each of its pages', (tester) async {
      listings.accessNow = const ListingAccess(
        isBeaconAdmin: true,
        waitingForReview: 3,
        waitingForAccess: 1,
      );
      await open(tester, AppRoutes.profile);
      expect(find.bySemanticsLabel(RegExp('3 waiting for review')),
          findsOneWidget);
      for (final (row, page) in [
        ('Edits to review', EditReviewsPage),
        ('Access requests', AccessRequestsPage),
        ('Facility managers', FacilityManagersPage),
      ]) {
        await tap(tester, find.text(row));
        expect(find.byType(page), findsOneWidget);
        await pressBack(tester);
      }
    });

    testWidgets('shows the number to read out once the call has started',
        (tester) async {
      AccessRequest request(String? number) => AccessRequest(
            id: 'r1',
            facilityId: 'clinic',
            facilityName: 'Near North Health Service',
            number: number,
          );
      listings.accessNow = ListingAccess(requests: [request(null)]);
      await open(tester, AppRoutes.profile);
      await tap(tester, find.text('Show number'));
      expect(find.textContaining('No number yet'), findsOneWidget);

      listings.accessNow = ListingAccess(requests: [request('482913')]);
      await tap(tester, find.text('Show number'));
      expect(find.text('Request number: 482 913'), findsOneWidget);

      await tap(tester, find.text('Withdraw'));
      await tap(tester, find.widgetWithText(FilledButton, 'Withdraw'));
      expect(listings.calls, ['withdraw request r1']);
    });
  });

  group('a guest', () {
    for (final route in [
      AppRoutes.managedFacility('clinic'),
      AppRoutes.editFacility('clinic'),
      AppRoutes.editReviews,
      AppRoutes.accessRequests,
      AppRoutes.facilityManagers,
    ]) {
      testWidgets('who opens $route lands on Profile', (tester) async {
        await resetAppState(tester);
        await pumpAppShell(
          tester,
          repository: FakeFacilityRepository(),
          location: route,
          listings: listings,
        );
        expect(selectedTab(tester), 2);
      });
    }
  });

  group("a facility's own page", () {
    testWidgets('offers access to whoever runs it', (tester) async {
      await open(tester, AppRoutes.place('clinic'));
      await tap(tester, find.textContaining('Are you a facility admin?'));

      await tap(tester, find.text('Send request'));
      expect(find.text('Please fill this in'), findsNWidgets(3));
      expect(listings.calls, isEmpty);

      for (final (label, text) in [
        ('Your name', ' Ana Diaz '),
        ('Your role there', 'Office manager'),
        ('Work phone or email', 'ana@example.org'),
      ]) {
        await tester.enterText(find.widgetWithText(TextFormField, label), text);
      }
      listings.accessNow = const ListingAccess(
        requests: [
          AccessRequest(
            id: 'r1',
            facilityId: 'clinic',
            facilityName: 'Near North Health Service',
          ),
        ],
      );
      await tap(tester, find.text('Send request'));
      expect(listings.calls, [
        'request clinic: Ana Diaz, Office manager, ana@example.org, null',
      ]);
      expect(find.textContaining('You asked to edit this page'), findsOne);
    });

    testWidgets('says how to reach the team, with a link', (tester) async {
      final log = await resetAppState(tester);
      GuestModeService().debugUser = testUser(name: 'Ana Diaz');
      await pumpAppShell(
        tester,
        repository: FakeFacilityRepository([createTestFacility(id: 'clinic')]),
        location: AppRoutes.place('clinic'),
        listings: listings,
      );
      await tap(tester, find.textContaining('Are you a facility admin?'));
      final intro = find.textContaining('may contact you to confirm your role');
      expect(intro, findsOneWidget);
      await tester.tapOnText(
        find.textRange.ofSubstring('support@beacon-health.com'),
      );
      await settle(tester);
      expect(log.launchedUrls, ['mailto:support@beacon-health.com']);
    });

    testWidgets('leads its manager to the dashboard', (tester) async {
      manage(testListing());
      await open(tester, AppRoutes.place('clinic'));
      await tap(tester, find.textContaining('You manage this facility'));
      expect(find.byType(ManagedFacilityPage), findsOneWidget);
    });

    testWidgets('asks a guest to sign in first', (tester) async {
      await resetAppState(tester);
      await pumpAppShell(
        tester,
        repository: FakeFacilityRepository([createTestFacility(id: 'clinic')]),
        location: AppRoutes.place('clinic'),
        listings: listings,
      );
      await tap(tester, find.textContaining('Are you a facility admin?'));
      expect(find.text('Request access'), findsNothing);
      expect(find.byType(Dialog), findsOneWidget);
    });

    testWidgets('says nothing while there is nothing behind it',
        (tester) async {
      await signIn(tester);
      await pumpAppShell(
        tester,
        repository: FakeFacilityRepository([createTestFacility(id: 'clinic')]),
        location: AppRoutes.place('clinic'),
      );
      expect(find.textContaining('Are you a facility admin?'), findsNothing);
    });
  });

  group('dashboard', () {
    final page = AppRoutes.managedFacility('clinic');

    testWidgets('asks what to check, and confirms', (tester) async {
      manage(testListing());
      await open(tester, page);
      expect(find.text('2 people manage this listing'), findsOneWidget);
      expect(find.text('Do visitors need proof of income?'), findsOneWidget);
      await tap(tester, find.text('Yes, still right'));
      expect(listings.calls, ['confirm clinic']);
    });

    testWidgets('answers a question from there', (tester) async {
      manage(testListing());
      await open(tester, page);
      await tap(tester, find.text('Answer'));
      await tap(tester, answer('Do visitors need proof of income?', 'No'));
      await save(tester);
      expect(find.text('Do visitors need proof of income?'), findsNothing);
      expect(listings.calls, isEmpty);
      await submit(tester);
      expect(listings.submitted, {ListingField.proofOfIncome: 'N'});
    });

    testWidgets('lists what waits, what was decided, and takes one back',
        (tester) async {
      manage(
        testListing(
          edits: [
            testEdit(ListingField.phone, '312-555-0199'),
            testEdit(ListingField.website, 'https://b.org', isMine: false),
            testEdit(
              ListingField.name,
              'Another name',
              status: EditStatus.declined,
              note: 'Please send proof',
            ),
          ],
        ),
      );
      await open(tester, page);
      expect(find.text('(312) 555-0199'), findsOneWidget);
      expect(find.text('Beacon: Please send proof'), findsOneWidget);
      // Only their own.
      await tap(tester, find.text('Take back'));
      expect(listings.calls, ['withdraw edit-phone']);
    });

    testWidgets('closes for a while, and sends nothing before "Submit"',
        (tester) async {
      manage(testListing());
      await open(tester, page);
      await tap(tester, find.byType(Switch));
      expect(find.text('Reopening date'), findsOneWidget);
      await tap(tester, find.text('Cancel'));
      expect(listings.calls, isEmpty);

      await tap(tester, find.byType(Switch));
      await save(tester);
      expect(find.text('Not submitted yet: Temporarily closed'), findsOne);
      expect(listings.calls, isEmpty);
      await submit(tester);
      expect(listings.submitted, {
        ListingField.closure: {'kind': 'temporary', 'reopens_on': null},
      });
    });

    testWidgets('switching the closure off again leaves nothing to submit',
        (tester) async {
      manage(testListing());
      await open(tester, page);
      await tap(tester, find.byType(Switch));
      await save(tester);
      await tap(tester, find.byType(Switch));
      await save(tester);
      expect(find.text('Submit for review'), findsNothing);
    });

    testWidgets('someone who does not manage it is told so', (tester) async {
      await open(tester, page);
      expect(find.text("You don't manage this facility"), findsOneWidget);
    });

    testWidgets('a failed load can be tried again', (tester) async {
      manage(testListing());
      listings.offline = true;
      await open(tester, page);
      expect(find.text("Couldn't load this facility"), findsOneWidget);
      listings.offline = false;
      await tap(tester, find.text('Retry'));
      expect(find.text('To check'), findsOneWidget);
    });
  });

  group('edit page', () {
    Future<void> openPart(WidgetTester tester, String part) async {
      await open(tester, AppRoutes.editFacility('clinic'));
      await tap(tester, find.byTooltip('Edit: $part'));
    }

    Finder field(String label) => find.widgetWithText(TextFormField, label);

    testWidgets('shows what waits under what is live', (tester) async {
      manage(
        testListing(edits: [testEdit(ListingField.phone, '312-555-0199')]),
      );
      await open(tester, AppRoutes.editFacility('clinic'));
      expect(find.byType(EditListingPage), findsOneWidget);
      expect(find.text('(312) 555-0100'), findsOneWidget);
      expect(find.text('Waiting for review: (312) 555-0199'), findsOneWidget);
    });

    testWidgets('sends only what changed, tidied up', (tester) async {
      manage(testListing());
      await openPart(tester, 'Phone and website');
      await tester.enterText(field('Phone'), '(312) 555-0199');
      await save(tester);
      await submit(tester);
      expect(listings.submitted, {ListingField.phone: '312-555-0199'});
      expect(find.textContaining('Sent to Beacon'), findsOneWidget);
    });

    testWidgets('an old value that breaks the rules may stay', (tester) async {
      manage(testListing(values: {ListingField.phone: '211'}));
      await openPart(tester, 'Phone and website');
      await tester.enterText(field('Website'), 'example.com');
      await save(tester);
      await submit(tester);
      expect(listings.submitted, {ListingField.website: 'https://example.com'});
    });

    testWidgets('stops a value the database would refuse', (tester) async {
      manage(testListing());
      await openPart(tester, 'Phone and website');
      await tester.enterText(field('Phone'), 'call me');
      await save(tester);
      expect(find.textContaining('10-digit phone number'), findsOneWidget);
      expect(listings.calls, isEmpty);
    });

    testWidgets('has nothing to submit when nothing changed', (tester) async {
      manage(testListing());
      await openPart(tester, 'Hours');
      await save(tester);
      expect(find.text('Submit for review'), findsNothing);
    });

    testWidgets('submits several parts at once, old beside new',
        (tester) async {
      manage(
        testListing(edits: [testEdit(ListingField.name, 'Waiting name')]),
      );
      await openPart(tester, 'Phone and website');
      await tester.enterText(field('Phone'), '312-555-0199');
      await tester.enterText(field('Website'), 'example.com');
      await save(tester);
      expect(find.text('Not submitted yet: (312) 555-0199'), findsOneWidget);
      await tap(tester, find.byTooltip('Edit: Cost'));
      await tap(tester, answer('Do you accept Medicaid?', 'No'));
      await save(tester);
      expect(find.text('3 changes ready to submit'), findsOneWidget);
      expect(listings.calls, isEmpty);

      await tap(tester, find.text('Submit for review'));
      expect(find.text('Now: (312) 555-0100'), findsOneWidget);
      expect(find.text('New: (312) 555-0199'), findsOneWidget);
      await tap(tester, find.byTooltip('Remove change: Website'));
      await tap(tester, find.text('Submit'));
      expect(listings.calls, ['submit clinic']);
      expect(listings.submitted, {
        ListingField.phone: '312-555-0199',
        ListingField.medicaid: 'N',
      });
      expect(find.text('Submit for review'), findsNothing);
      expect(find.text('Waiting for review: Waiting name'), findsOneWidget);
    });

    testWidgets('removing the last change closes the list', (tester) async {
      manage(testListing());
      await openPart(tester, 'Phone and website');
      await tester.enterText(field('Phone'), '312-555-0199');
      await save(tester);
      await tap(tester, find.text('Submit for review'));
      await tap(tester, find.byTooltip('Remove change: Phone'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Submit for review'), findsNothing);
      expect(listings.calls, isEmpty);
    });

    testWidgets('a failed submit keeps the changes', (tester) async {
      manage(testListing());
      await openPart(tester, 'Phone and website');
      await tester.enterText(field('Phone'), '312-555-0199');
      await save(tester);
      listings.offline = true;
      await submit(tester);
      expect(find.textContaining("That didn't work"), findsOneWidget);
      listings.offline = false;
      await tap(tester, find.text('Submit'));
      expect(listings.submitted, {ListingField.phone: '312-555-0199'});
    });

    testWidgets('keeps unsent changes through leaving and a restart',
        (tester) async {
      manage(testListing());
      await openPart(tester, 'Phone and website');
      await tester.enterText(field('Phone'), '312-555-0199');
      await save(tester);

      ListingDrafts().debugReset();
      await tester.pumpWidget(const SizedBox());
      await pumpAppShell(
        tester,
        repository: FakeFacilityRepository(),
        location: AppRoutes.managedFacility('clinic'),
        listings: listings,
      );
      expect(find.text('1 change ready to submit'), findsOneWidget);
    });

    testWidgets('an unanswered question has no answer chosen, and can go back',
        (tester) async {
      manage(testListing());
      await open(tester, AppRoutes.editFacility('clinic'));
      expect(find.text('Not answered yet'), findsOneWidget);
      await tap(tester, find.byTooltip('Edit: Before you go'));
      expect(find.text('Not sure'), findsNothing);
      const income = 'Do visitors need proof of income?';
      bool isChosen(String text) => tester
          .widget<OptionChip>(
            find.ancestor(
              of: answer(income, text),
              matching: find.byType(OptionChip),
            ),
          )
          .isSelected;
      expect(isChosen('Yes') || isChosen('No'), isFalse);
      await tap(tester, answer(income, 'Yes'));
      expect(isChosen('Yes'), isTrue);
      await tap(tester, answer(income, 'Yes'));
      expect(isChosen('Yes'), isFalse);
      // One that has an answer keeps it.
      const address = 'Do visitors need proof of address?';
      await tap(tester, answer(address, 'Yes'));
      await save(tester);
      expect(find.text('Submit for review'), findsNothing);
    });

    testWidgets('days nobody has answered stay as they are', (tester) async {
      manage(
        testListing(
          values: {
            ListingField.hours: 'M: U, T: U, W: 9:00AM-5:00PM, Th: U, F: U, '
                'Sa: U, Su: U',
          },
        ),
      );
      await openPart(tester, 'Hours');
      expect(find.text("Use Monday's hours through Friday"), findsNothing);
      await tap(tester, answer('Sunday', 'Closed'));
      await tap(tester, answer('Saturday', 'Closed'));
      await tap(tester, answer('Saturday', 'Closed'));
      await save(tester);
      await submit(tester);
      expect(
        listings.submitted![ListingField.hours],
        'M: U, T: U, W: 9:00AM-5:00PM, Th: U, F: U, Sa: U, Su: Closed',
      );
    });

    testWidgets('hours: a day, and Monday for the rest', (tester) async {
      manage(testListing());
      await openPart(tester, 'Hours');
      await tap(tester, find.text("Use Monday's hours through Friday"));
      await tap(tester, answer('Sunday', 'Open'));
      await save(tester);
      await submit(tester);
      expect(
        listings.submitted![ListingField.hours],
        'M: 9:00AM-5:00PM, T: 9:00AM-5:00PM, W: 9:00AM-5:00PM, '
        'Th: 9:00AM-5:00PM, F: 9:00AM-5:00PM, Sa: Closed, Su: 9:00AM-5:00PM',
      );
    });

    testWidgets('address: the state stays', (tester) async {
      manage(testListing());
      await openPart(tester, 'Address');
      await tester.enterText(field('Street address'), '9 New St');
      await save(tester);
      await submit(tester);
      expect(listings.submitted, {
        ListingField.address: {
          'street': '9 New St',
          'city': 'Chicago',
          'state': 'IL',
          'postal_code': '60601',
        },
      });
    });
  });

  group('review', () {
    setUp(() {
      listings.accessNow = const ListingAccess(isBeaconAdmin: true);
      listings.waiting = [
        testReview(ListingField.phone, '312-555-0199', live: '312-555-0100'),
        testReview(ListingField.medicaid, 'N', live: 'Y'),
        testReview(
          ListingField.name,
          'Lakeview',
          facilityId: 'pantry',
          facilityName: 'Lakeview Food Pantry',
        ),
      ];
    });

    testWidgets('is for the Beacon team only', (tester) async {
      listings.accessNow = ListingAccess.none;
      await open(tester, AppRoutes.editReviews);
      expect(find.text('This page is for the Beacon team'), findsOneWidget);
    });

    testWidgets('writes nothing before the old and new values are confirmed',
        (tester) async {
      await open(tester, AppRoutes.editReviews);
      expect(find.text('3 waiting, oldest first'), findsOneWidget);

      await tap(tester, find.text('Approve 2'));
      expect(find.text('Update the listing?'), findsOneWidget);
      expect(find.text('Now: (312) 555-0100'), findsOneWidget);
      expect(find.text('New: (312) 555-0199'), findsOneWidget);
      await tap(tester, find.text('Cancel'));
      expect(listings.calls, isEmpty);

      await tap(tester, find.text('Approve 2'));
      await tap(tester, find.text('Update listing'));
      expect(listings.calls, ['approve edit-phone', 'approve edit-medicaid']);
      expect(find.text('Approved. Visitors see it now.'), findsOneWidget);
    });

    testWidgets('leaves an unticked edit for later', (tester) async {
      await open(tester, AppRoutes.editReviews);
      await tap(tester, find.byType(Checkbox).first);
      await tap(tester, find.text('Approve').first);
      await tap(tester, find.text('Update listing'));
      expect(listings.calls, ['approve edit-medicaid']);
    });

    testWidgets('declines with a reason', (tester) async {
      await open(tester, AppRoutes.editReviews);
      await tap(tester, find.text('Decline').first);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        'No answer there',
      );
      await tap(tester, find.widgetWithText(FilledButton, 'Decline'));
      expect(listings.calls, ['decline edit-name: No answer there']);
    });

    testWidgets('says why an edit could not be approved', (tester) async {
      listings
        ..waiting = [listings.waiting.first]
        ..nextResult = ReviewResult.changed;
      await open(tester, AppRoutes.editReviews);
      await tap(tester, find.text('Approve'));
      await tap(tester, find.text('Update listing'));
      expect(find.textContaining('changed in the meantime'), findsOneWidget);
      expect(find.text('Approved. Visitors see it now.'), findsNothing);
    });

    testWidgets('an address needs its pin first', (tester) async {
      listings.waiting = [
        testReview(ListingField.address, const {
          'street': '9 New St',
          'city': 'Chicago',
          'state': 'IL',
          'postal_code': '60602',
        }),
      ];
      await open(tester, AppRoutes.editReviews);
      await tap(tester, find.text('Approve'));
      expect(find.text('Where is the new address?'), findsOneWidget);
      await tap(tester, find.text('Approve with this pin'));
      expect(listings.calls, isEmpty);
      await tap(tester, find.text('Update listing'));
      expect(listings.calls, ['approve edit-address at 41.88, -87.63']);
    });

    testWidgets('nobody reviews their own, and odd edits say so',
        (tester) async {
      listings.waiting = [
        testReview(ListingField.name, 'X', isOwn: true, isOdd: true),
      ];
      await open(tester, AppRoutes.editReviews);
      expect(find.text('Approve'), findsNothing);
      expect(find.textContaining('unusual characters'), findsOneWidget);
      expect(find.textContaining('phone number or link'), findsOneWidget);
      expect(find.textContaining('You sent this one'), findsOneWidget);
    });

    testWidgets('keeps a record, with nothing to undo', (tester) async {
      listings.reviewed = [
        testReview(
          ListingField.phone,
          '312-555-0199',
          live: '312-555-0100',
          status: EditStatus.approved,
        ),
      ];
      await open(tester, AppRoutes.editReviews);
      await tap(tester, find.text('Reviewed'));
      expect(find.text('(312) 555-0100'), findsOneWidget);
      expect(find.textContaining('by sam@example.org'), findsOneWidget);
      expect(find.textContaining('Undo'), findsNothing);
    });
  });

  testWidgets("cards stay clear of a closed iPhone Duo's camera and clock",
      (tester) async {
    listings
      ..accessNow = const ListingAccess(isBeaconAdmin: true)
      ..reviewed = [
        testReview(
          ListingField.phone,
          '312-555-0199',
          status: EditStatus.approved,
        ),
      ];
    final closed = FoldTestPose.duoCoverWithOcclusions.data;
    final insets = FakeViewPadding(right: closed.padding.right);
    await open(tester, AppRoutes.editReviews, size: closed.size);
    tester.view
      ..padding = insets
      ..viewPadding = insets
      ..displayFeatures = closed.displayFeatures;
    await settle(tester);
    await tap(tester, find.text('Reviewed'));

    final chip = tester.getRect(find.byType(EditStatusChip));
    expect(chip.right, lessThan(closed.size.width - closed.padding.right));
  });

  group('access requests', () {
    setUp(() {
      listings.accessNow = const ListingAccess(isBeaconAdmin: true);
      listings.requests = [testAccessRequest()];
    });

    testWidgets('need a call and the number the person reads out',
        (tester) async {
      await open(tester, AppRoutes.accessRequests);
      expect(find.text('(312) 555-0100'), findsOneWidget);
      expect(find.text('Give access'), findsNothing);

      await tap(tester, find.text('Start the call'));
      final number = find.byType(TextFormField);
      await tester.enterText(number, '111111');
      listings.nextResult = ReviewResult.wrongNumber;
      await tap(tester, find.text('Give access'));
      expect(find.text("That isn't the number they see"), findsOneWidget);

      await tester.enterText(number, '482 913');
      listings.nextResult = null;
      await tap(tester, find.text('Give access'));
      expect(listings.calls, [
        'start call request-1',
        'give access request-1: 111111',
        'give access request-1: 482 913',
      ]);
      expect(find.textContaining('Ana Diaz can now edit'), findsOneWidget);
    });

    testWidgets('warn when there is no number to call, and can be declined',
        (tester) async {
      listings.requests = [testAccessRequest(listingPhone: null)];
      await open(tester, AppRoutes.accessRequests);
      expect(find.textContaining('no number on the listing'), findsOneWidget);
      await tap(tester, find.text('Decline'));
      await tap(tester, find.widgetWithText(FilledButton, 'Decline'));
      expect(listings.calls, ['decline access request-1: null']);
    });

    testWidgets("one's own is for someone else", (tester) async {
      listings.requests = [testAccessRequest(isOwn: true)];
      await open(tester, AppRoutes.accessRequests);
      expect(find.text('Start the call'), findsNothing);
      expect(find.text('Decline'), findsNothing);
    });
  });

  testWidgets("ends a manager's access, once confirmed", (tester) async {
    listings
      ..accessNow = const ListingAccess(isBeaconAdmin: true)
      ..managerList = [
        FacilityManager(
          userId: 'u1',
          facilityId: 'clinic',
          facilityName: 'Near North Health Service',
          name: 'Ana Diaz',
          email: 'ana@example.org',
          addedAt: DateTime(2026, 12, 24),
        ),
      ];
    await open(tester, AppRoutes.facilityManagers);
    await tap(tester, find.byIcon(Icons.person_remove_outlined));
    expect(listings.calls, isEmpty);
    await tap(tester, find.text('Remove access'));
    expect(listings.calls, ['remove u1 from clinic']);
  });

  testWidgets('the whole feature stays hidden without a database behind it',
      (tester) async {
    await signIn(tester);
    await pumpAppShell(
      tester,
      repository: FakeFacilityRepository(),
      location: AppRoutes.profile,
      size: phoneSize,
    );
    expect(find.text('Your facilities'), findsNothing);
  });
}

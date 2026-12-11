# SuMeet data and logic layer

Owner: Kaan İspiroğlu (events on Firestore: Yeşim Tosun).

Accounts are created with Sign up (Firebase Auth). Tests use the demo
accounts in `test/support/test_accounts.dart` (`demo@sabanciuniv.edu` / `demo123`).

## Folder layout

```
lib/
  main.dart                 providers + MaterialApp
  routes.dart               AppRoutes (named routes)
  models/                   AppUser, Event, EventCategory, EventReport, ReportReason
  data/                     mock_data.dart (seed events for tests), campus_locations.dart
  services/                 AuthService, EventService (ChangeNotifier + Provider)
                            auth_repository.dart, event_repository.dart (Firebase + in memory)
  utils/                    validators.dart, date_format.dart
  theme/app_theme.dart      AppColors + AppTheme (one palette for every screen)
  screens/                  UI (see owners below)
  widgets/                  shared widgets
```

## Screen owners

| Screen | File | Owner |
|---|---|---|
| Login, Sign up | `screens/auth/` | Burak |
| Auth gate (session restore) | `screens/auth/auth_gate.dart` | Kaan |
| Home (event feed) | `screens/home/home_screen.dart` | Burak |
| Event Detail (+ Report sheet) | `screens/events/event_detail_screen.dart` | Yeşim |
| Create Event, Edit Event | `screens/events/` | Yeşim |
| My Events, Profile | `screens/my_events/`, `screens/profile/` | Burak |

## Using the services

```dart
import 'package:provider/provider.dart';

// Rebuild when data changes (inside build):
final auth = context.watch<AuthService>();
final events = context.watch<EventService>();
final me = auth.currentUser!;

// One-off calls (in onPressed etc.):
final error = context.read<EventService>().joinEvent(event.id, me.id);
if (error != null) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
}
```

Methods that can fail return `String?`: `null` means success, otherwise it is a
message you can show the user.

### AuthService

| Member | Notes |
|---|---|
| `currentUser`, `isLoggedIn` | `currentUser.id` is the Firebase uid |
| `isInitializing` | true while a saved session loads on app start (AuthGate shows a spinner) |
| `login(email, password)` | `Future<String?>` error |
| `signUp(fullName:, email:, department:, password:)` | `Future<String?>`; saves `users/{uid}` and logs in |
| `logout()` | then `pushNamedAndRemoveUntil(AppRoutes.login, (_) => false)` |
| `sendPasswordReset(email)` | `Future<String?>`; Forgot password on Login |
| `updateProfile(fullName:, department:)` | `Future<String?>`; for editing the profile (Burak) |
| `userById(id)`, `usersByIds(ids)` | organizer and attendee names, from the `users` collection |

### EventService

| Member | Used on |
|---|---|
| `filteredEvents(category:, date:)` | Home. `category: null` is "All"; `DateFilter.any / today / thisWeek` |
| `eventById(id)` | Event Detail, Edit Event |
| `joinedEvents(userId)`, `createdEvents(userId)` | My Events tabs |
| `joinedCount(userId)`, `createdCount(userId)` | Profile counters |
| `createEvent(...)` | Create Event. Returns the new `Event`. Validate the form first |
| `updateEvent(eventId:, userId:, ...)` | Edit Event, `String?` error |
| `joinEvent` / `leaveEvent(eventId, userId)` | Event Detail, My Events |
| `cancelEvent(eventId, userId)` | organizer only |
| `reportEvent(eventId, userId, ReportReason)` | Report sheet |

Useful `Event` getters: `capacityLabel` ("3 / 6 joined"), `isFull`,
`isOrganizer(userId)`, `isAttending(userId)`, `category.label`.

## Validators

Each returns `null` or the error text from the wireframes, so they go straight
into `TextFormField(validator: ...)`:

`fullName`, `universityEmail`, `department`, `password`,
`confirmPassword(value, password)`, `eventTitle`,
`requiredChoice(value, 'Category')`, `eventDateTime(dateTime)`,
`maxParticipantsField(value, currentAttendees: n)`, `description`.

## Dates

`DateFormatter.card(d)` gives "Tue 10 Nov 18:00", `detail(d)` gives
"Tue 10 Nov, 18:00", `date(d)` gives "10 Nov 2026", `time(d)` gives "18:00".

## Navigation

```dart
Navigator.pushNamed(context, AppRoutes.eventDetail, arguments: event.id);
// in the screen:
final id = ModalRoute.of(context)!.settings.arguments as String;
```

Routes: `login` (start), `signUp`, `home` (bottom bar shell), `eventDetail`,
`createEvent`, `editEvent`.

## Tests

`flutter test` runs the unit and widget tests without Firebase. Start the app
in a widget test with `testApp()` from `test/support/test_accounts.dart`.

## Events on Firestore (Step 3)

```
Firestore events/ ──snapshots()──> FirestoreEventRepository.watchEvents()
   ──Event.fromMap──> List<Event> ──> EventService (isLoading, loadError, list)
   ──context.watch──> Home, Event Detail, My Events, Profile

Create / Edit / Join / Leave / Cancel / Report:
screen ──> EventService (rules, Future<String?>) ──> repository ──> Firestore
      <── SnackBar with null/error            (screens redraw from the stream)
```

| Collection | Document id | Fields |
|---|---|---|
| `events` | auto id | `title`, `category` (enum name), `dateTime` (Timestamp), `location`, `maxParticipants`, `description`, `organizerId`, `attendeeIds` (list of user ids), `imageUrl`, `createdAt` |
| `users/{uid}/saved` | event id | `eventId`, `savedAt` (one document per bookmarked event, per user) |
| `reports` | `eventId_reporterId` | `eventId`, `reporterId`, `reason` (enum name), `createdAt` |

- Only `lib/services/event_repository.dart` imports `cloud_firestore` (plus the
  `Timestamp` conversion in the models). Screens use `EventService` only.
- `EventService` actions now return `Future<String?>`, so `await` them.
- `isLoading` / `loadError` / `retry()` back the shared `EventsLoadState`
  widget (spinner, error + Retry); each screen shows its own empty message.
- Joining and reporting run in Firestore transactions, so two people can't
  take the last spot and a user can't report twice.
- Slow requests stop after 10 seconds with a message instead of hanging.
- Tests use `InMemoryEventRepository` with the demo events in `mock_data.dart`.

## Authentication and users (Step 3)

```
Firebase Auth ──authStateChanges()──> FirebaseAuthRepository.uidChanges()
   ──> AuthService loads users/{uid} ──> currentUser
   ──context.watch──> AuthGate (spinner / Login / Home), every screen

Firestore users/ ──snapshots()──> watchProfiles() ──> AuthService.userById
   ──> organizer and attendee names on Event Detail

Login / Sign up / Reset / Edit profile:
screen ──> AuthService (validators, Future<String?>) ──> repository ──> Firebase
      <── SnackBar with null/error
```

| Collection | Document id | Fields |
|---|---|---|
| `users` | Firebase uid | `fullName`, `email`, `department`, `updatedAt` |

- `AppUser.id` is the Firebase uid, so `organizerId` and `attendeeIds` in
  events (and `users/{uid}/saved` bookmarks) all use uids.
- Firebase keeps the session on the phone. On start, `AuthGate` (the first
  route) shows Home if a session was restored, otherwise Login.
- Logout clears the back stack, so Back can't return to Home.
- Firebase error codes become messages in
  `FirebaseAuthRepository.messageForCode`: wrong password, email already in
  use, weak password, too many attempts, no connection.
- Only `lib/services/auth_repository.dart` imports `firebase_auth`.
- Rules: anyone signed in can read profiles; each user can only write their
  own `users/{uid}`, with the email of their account. Saved bookmarks under
  `users/{uid}/saved` have their own rule (see Saved events).
- Tests use `InMemoryAuthRepository` with the accounts in
  `test/support/test_accounts.dart`.

## Saved events (bookmarks)

Owner: Yeşim Tosun. `SavedEventsService` follows the logged-in user through a
`ChangeNotifierProxyProvider<AuthService, SavedEventsService>` in `main.dart`:
on login it starts listening to `users/{uid}/saved`, on logout it clears.
Event Detail shows a bookmark button; My Events has a Saved tab (with its own
loading and error state). Cancelled events drop out of the list
automatically because the tab only shows saved ids that are still in
`EventService.upcomingEvents`.

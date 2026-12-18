# SuMeet - Organize meetings at campus easily.
"SuMeet" is a mobile app that makes it possible for students to create and join social events on campus. Students will be able to organize basketball games, volleyball matches or study sessions for people who are taking the same course.  

For now, students who want to organize a spontaneous activity rely on group chats and word of mouth, which makes it hard to know who is coming, where to meet, and whether a game has enough players. "SuMeet" provides one shared place where any student can publish an event with a time and a location on campus.  

## Requirements

- Flutter 3.47.6 (stable), Dart 3.13.5
- An Android emulator (the UI is also tested with `flutter test`)

## Firebase setup (once per laptop)

The app stores events in Cloud Firestore.

1. Install the CLIs: `npm install -g firebase-tools` and `dart pub global activate flutterfire_cli`.
2. `firebase login` with an account that is a member of the SuMeet Firebase project.
3. In the project folder: `flutterfire configure` and pick the SuMeet project (Android + iOS).
   This writes `lib/firebase_options.dart` and `android/app/google-services.json`.
   Both are committed so the TAs can run the app; they contain no private keys.
   `ios/Runner/GoogleService-Info.plist` is not committed. The iOS settings are in
   `lib/firebase_options.dart`, but the app was not run on iOS, so use an Android
   emulator.
4. Firestore rules are in [`firestore.rules`](firestore.rules); paste them into
   Firebase console > Firestore Database > Rules.
5. Firebase console > Authentication > Sign-in method: enable **Email/Password**.

## Running

```
flutter pub get
flutter run
flutter test
```

There are no built-in accounts: create one with **Sign up** (any `@sabanciuniv.edu`
email). You stay signed in after restarting the app until you log out.
See [docs/BACKEND.md](docs/BACKEND.md) for the data and logic layer.

## Screens

Login, Sign up, Home (event feed with search and filters), Event Detail (with report sheet), Create Event, Edit Event, My Events (Joined / Created / Saved, with Leave, Cancel event and Remove) and Profile. Events are stored in Cloud Firestore (`events` and `reports` collections) and update live on every screen. `flutter test` uses an in-memory copy of the data, so tests run without Firebase.

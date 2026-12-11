import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/mock_data.dart';
import 'firebase_options.dart';
import 'routes.dart';
import 'services/auth_repository.dart';
import 'services/auth_service.dart';
import 'services/event_repository.dart';
import 'services/event_service.dart';
import 'services/saved_events_repository.dart';
import 'services/saved_events_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    SuMeetApp(
      authRepository: FirebaseAuthRepository(),
      eventRepository: FirestoreEventRepository(),
      savedEventsRepository: FirestoreSavedEventsRepository(),
    ),
  );
}

class SuMeetApp extends StatelessWidget {
  /// Accounts and profiles. The app passes Firebase (see [main]).
  /// Tests pass an in-memory one; null means in memory with no accounts.
  final AuthRepository? authRepository;

  /// Where events come from. The app passes Firestore (see [main]).
  /// Widget tests leave it null and get in-memory demo events instead,
  /// so they run without Firebase.
  final EventRepository? eventRepository;

  /// Same idea for each user's saved (bookmarked) events.
  final SavedEventsRepository? savedEventsRepository;

  const SuMeetApp({
    super.key,
    this.authRepository,
    this.eventRepository,
    this.savedEventsRepository,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthService(
            repository: authRepository ?? InMemoryAuthRepository(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => EventService(
            repository:
                eventRepository ??
                InMemoryEventRepository(initial: MockData.events()),
          ),
        ),
        // Follows the logged-in user: each user sees only their own saved list.
        ChangeNotifierProxyProvider<AuthService, SavedEventsService>(
          create: (_) => SavedEventsService(
            repository:
                savedEventsRepository ?? InMemorySavedEventsRepository(),
          ),
          update: (_, auth, saved) => saved!..setUser(auth.currentUser?.id),
        ),
      ],
      child: MaterialApp(
        title: 'SuMeet',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.login,
        routes: AppRoutes.table,
      ),
    );
  }
}

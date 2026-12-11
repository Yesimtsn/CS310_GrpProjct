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
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    SuMeetApp(
      authRepository: FirebaseAuthRepository(),
      eventRepository: FirestoreEventRepository(),
    ),
  );
}

class SuMeetApp extends StatelessWidget {
  /// Accounts and profiles. The app passes Firebase (see [main]).
  /// Widget tests leave it null and get in-memory demo accounts instead.
  final AuthRepository? authRepository;

  /// Where events come from. The app passes Firestore (see [main]).
  /// Widget tests leave it null and get in-memory demo events instead,
  /// so they run without Firebase.
  final EventRepository? eventRepository;

  const SuMeetApp({super.key, this.authRepository, this.eventRepository});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              AuthService(repository: authRepository ?? _demoAccounts()),
        ),
        ChangeNotifierProvider(
          create: (_) => EventService(
            repository:
                eventRepository ??
                InMemoryEventRepository(initial: MockData.events()),
          ),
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

  static InMemoryAuthRepository _demoAccounts() {
    final repo = InMemoryAuthRepository();
    for (final u in MockData.users) {
      repo.addAccount(u, MockData.passwords[u.email]!);
    }
    return repo;
  }
}

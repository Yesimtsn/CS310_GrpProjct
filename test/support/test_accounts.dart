import 'package:sumeet/main.dart';
import 'package:sumeet/models/app_user.dart';
import 'package:sumeet/services/auth_repository.dart';

/// Test-only accounts. The real app has no built-in users: accounts are
/// created with Sign up and stored in Firebase Auth.
const demoEmail = 'demo@sabanciuniv.edu';
const demoPassword = 'demo123';

const users = [
  AppUser(
    id: 'u1',
    fullName: 'Demo Student',
    email: demoEmail,
    department: 'Computer Science and Engineering',
  ),
  AppUser(
    id: 'u2',
    fullName: 'Ayşe Yılmaz',
    email: 'ayse.yilmaz@sabanciuniv.edu',
    department: 'Industrial Engineering',
  ),
  AppUser(
    id: 'u3',
    fullName: 'Mehmet Kaya',
    email: 'mehmet.kaya@sabanciuniv.edu',
    department: 'Economics',
  ),
  AppUser(
    id: 'u4',
    fullName: 'Zeynep Demir',
    email: 'zeynep.demir@sabanciuniv.edu',
    department: 'Molecular Biology',
  ),
  AppUser(
    id: 'u5',
    fullName: 'Can Öztürk',
    email: 'can.ozturk@sabanciuniv.edu',
    department: 'Computer Science and Engineering',
  ),
];

/// Passwords keyed by email.
const passwords = {
  demoEmail: demoPassword,
  'ayse.yilmaz@sabanciuniv.edu': 'ayse123',
  'mehmet.kaya@sabanciuniv.edu': 'mehmet123',
  'zeynep.demir@sabanciuniv.edu': 'zeynep123',
  'can.ozturk@sabanciuniv.edu': 'can123',
};

/// In-memory auth with the accounts above, nobody signed in.
InMemoryAuthRepository testAccounts() {
  final repo = InMemoryAuthRepository();
  for (final u in users) {
    repo.addAccount(u, passwords[u.email]!);
  }
  return repo;
}

/// The app on in-memory accounts and events (no Firebase).
SuMeetApp testApp({InMemoryAuthRepository? accounts}) =>
    SuMeetApp(authRepository: accounts ?? testAccounts());

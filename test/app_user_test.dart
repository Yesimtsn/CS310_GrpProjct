import 'package:flutter_test/flutter_test.dart';
import 'package:sumeet/models/app_user.dart';

void main() {
  test('toMap and fromMap round trip', () {
    const user = AppUser(
      id: 'uid123',
      fullName: 'Kaan İspiroğlu',
      email: 'kaan@sabanciuniv.edu',
      department: 'Computer Science',
    );
    final back = AppUser.fromMap(user.id, user.toMap());
    expect(back.id, 'uid123');
    expect(back.fullName, user.fullName);
    expect(back.email, user.email);
    expect(back.department, user.department);
    expect(user.toMap().containsKey('id'), isFalse);
  });

  test('fromMap tolerates missing fields', () {
    final user = AppUser.fromMap('x', {'fullName': 'Only Name'});
    expect(user.fullName, 'Only Name');
    expect(user.email, '');
    expect(user.department, '');
    expect(AppUser.fromMap('y', null).initial, '?');
  });
}

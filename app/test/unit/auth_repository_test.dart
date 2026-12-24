import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/features/auth/data/fake_auth_repository.dart';

void main() {
  test('fake auth repository supports password sign in and sign up', () async {
    final repository = FakeAuthRepository();

    await repository.signUpWithPassword(
      email: 'member@example.test',
      phone: '+251911000001',
      password: 'password123',
    );
    await repository.signInWithPassword(
      identifier: 'member@example.test',
      password: 'password123',
    );

    expect(repository.signUpCalls, 1);
    expect(repository.signInCalls, 1);
    expect(repository.lastPhone, '+251911000001');
    expect(repository.currentUser?.phone, 'member@example.test');
    await repository.dispose();
  });

  test(
    'fake auth repository requires the current password to change it',
    () async {
      final repository = FakeAuthRepository();
      await repository.changePassword(
        currentPassword: 'password123',
        newPassword: 'newpassword123',
      );
      expect(repository.changePasswordCalls, 1);

      repository.changePasswordError = const FormatException('wrong current');
      expect(
        repository.changePassword(
          currentPassword: 'badpassword',
          newPassword: 'newpassword123',
        ),
        throwsA(isA<FormatException>()),
      );
      await repository.dispose();
    },
  );
}

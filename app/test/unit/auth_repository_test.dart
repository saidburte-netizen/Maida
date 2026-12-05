import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/features/auth/data/fake_auth_repository.dart';

void main() {
  test('fake auth repository supports Google sign-in', () async {
    final repository = FakeAuthRepository();

    await repository.signInWithGoogle();

    expect(repository.googleSignInCalls, 1);
    expect(repository.currentUser?.id, 'fake-google-user');
    await repository.dispose();
  });

  test('fake auth repository surfaces Google sign-in failures', () async {
    final repository = FakeAuthRepository()
      ..googleSignInError = const FormatException('google login failed');

    expect(
      repository.signInWithGoogle(),
      throwsA(isA<FormatException>()),
    );
    expect(repository.googleSignInCalls, 1);
    await repository.dispose();
  });
}

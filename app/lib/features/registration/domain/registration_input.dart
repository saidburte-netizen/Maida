class RegistrationInput {
  const RegistrationInput({
    required this.fullName,
    required this.town,
    required this.occupation,
    this.email,
    this.referrerMemberNo,
  });

  final String fullName;
  final String? email;
  final String town;
  final String occupation;
  final String? referrerMemberNo;
}

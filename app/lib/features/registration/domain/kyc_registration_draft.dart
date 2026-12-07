class KycRegistrationDraft {
  const KycRegistrationDraft({
    required this.fullName,
    required this.town,
    required this.occupation,
    required this.dateOfBirth,
    required this.gender,
    required this.idType,
    required this.idNumber,
    required this.region,
    required this.zone,
    required this.woreda,
    this.email,
    this.kebele,
    this.referrerMemberNo,
  });

  final String fullName;
  final String town;
  final String occupation;
  final DateTime dateOfBirth;
  final String gender;
  final String idType;
  final String idNumber;
  final String region;
  final String zone;
  final String woreda;
  final String? email;
  final String? kebele;
  final String? referrerMemberNo;

  Map<String, dynamic> toRpcParams() => {
    'p_full_name': fullName,
    'p_email': email,
    'p_town': town,
    'p_occupation': occupation,
    'p_date_of_birth': dateOfBirth.toIso8601String().split('T').first,
    'p_gender': gender,
    'p_id_type': idType,
    'p_id_number': idNumber,
    'p_region': region,
    'p_zone': zone,
    'p_woreda': woreda,
    'p_kebele': kebele,
    'p_referrer_member_no': referrerMemberNo,
  };
}

enum KycDocumentType {
  idFront('id_front'),
  idBack('id_back'),
  livenessSelfie('liveness_selfie');

  const KycDocumentType(this.value);

  final String value;
}

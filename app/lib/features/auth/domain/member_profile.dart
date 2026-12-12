enum MemberStatus {
  draft,
  pendingReview,
  needsChanges,
  verified,
  rejected,
  suspended,
  unknown,
}

enum StaffRole {
  member,
  secretary,
  treasurer,
  boardChair,
  controlCommittee,
  admin,
}

class MemberProfile {
  const MemberProfile({
    required this.id,
    required this.memberNo,
    required this.fullName,
    required this.status,
    required this.roles,
    this.phone,
    this.email,
    this.town,
    this.occupation,
    this.idPhotoPath,
    this.createdAt,
  });

  factory MemberProfile.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String? ?? 'draft';
    final rawRoles =
        (json['roles'] as List?)?.whereType<String>() ?? const <String>[];
    final roles = <StaffRole>{
      StaffRole.member,
      ...rawRoles.map(_roleFromString),
    };
    return MemberProfile(
      id: json['id'] as String? ?? '',
      memberNo: json['member_no'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      status: _statusFromString(rawStatus),
      roles: roles,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      town: json['town'] as String?,
      occupation: json['occupation'] as String?,
      idPhotoPath: json['id_photo_path'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final String memberNo;
  final String fullName;
  final MemberStatus status;
  final Set<StaffRole> roles;
  final String? phone;
  final String? email;
  final String? town;
  final String? occupation;
  final String? idPhotoPath;
  final DateTime? createdAt;

  bool get isVerified => status == MemberStatus.verified;
  bool get isStaff => roles.any((role) => role != StaffRole.member);
  bool hasRole(StaffRole role) => roles.contains(role);
  bool get canTreasurer =>
      hasRole(StaffRole.treasurer) || hasRole(StaffRole.admin);
  bool get canBoardChair =>
      hasRole(StaffRole.boardChair) || hasRole(StaffRole.admin);
  bool get canSecretary =>
      hasRole(StaffRole.secretary) || hasRole(StaffRole.admin);
  bool get canControlCommittee =>
      hasRole(StaffRole.controlCommittee) || hasRole(StaffRole.admin);

  static MemberStatus _statusFromString(String value) {
    return switch (value) {
      'draft' => MemberStatus.draft,
      'pending_review' => MemberStatus.pendingReview,
      'needs_changes' => MemberStatus.needsChanges,
      'verified' => MemberStatus.verified,
      'rejected' => MemberStatus.rejected,
      'suspended' => MemberStatus.suspended,
      _ => MemberStatus.unknown,
    };
  }

  static StaffRole _roleFromString(String value) {
    return switch (value) {
      'secretary' => StaffRole.secretary,
      'treasurer' => StaffRole.treasurer,
      'board_chair' => StaffRole.boardChair,
      'control_committee' => StaffRole.controlCommittee,
      'admin' => StaffRole.admin,
      _ => StaffRole.member,
    };
  }
}

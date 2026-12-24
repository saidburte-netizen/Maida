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
  registrationReviewer,
  support,
  cashier,
  loanOfficer,
  accountant,
  financeManager,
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
    this.staffActive = true,
  });

  factory MemberProfile.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String? ?? 'draft';
    final rawRoles =
        (json['roles'] as List?)?.whereType<String>() ?? const <String>[];
    final roles = <StaffRole>{
      StaffRole.member,
      ...rawRoles.map(_roleFromString).whereType<StaffRole>(),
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
      staffActive: json['staff_active'] as bool? ?? true,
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
  final bool staffActive;

  bool get isVerified => status == MemberStatus.verified;
  bool get isStaff => roles.any((role) => role != StaffRole.member);
  bool get isAdmin => hasRole(StaffRole.admin);
  bool hasRole(StaffRole role) => roles.contains(role);

  bool get canTreasurer =>
      hasRole(StaffRole.treasurer) || hasRole(StaffRole.admin);
  bool get canBoardChair =>
      hasRole(StaffRole.boardChair) || hasRole(StaffRole.admin);
  bool get canSecretary =>
      hasRole(StaffRole.secretary) || hasRole(StaffRole.admin);
  bool get canControlCommittee =>
      hasRole(StaffRole.controlCommittee) || hasRole(StaffRole.admin);

  bool get canRegistrationReview =>
      hasRole(StaffRole.admin) ||
      hasRole(StaffRole.secretary) ||
      hasRole(StaffRole.registrationReviewer);
  bool get isRegistrationReviewerOnly =>
      hasRole(StaffRole.registrationReviewer) &&
      !isAdmin &&
      !hasRole(StaffRole.secretary);
  bool get canPurchaseDesk =>
      hasRole(StaffRole.admin) ||
      hasRole(StaffRole.secretary) ||
      hasRole(StaffRole.treasurer) ||
      hasRole(StaffRole.cashier);
  bool get canCashDesk =>
      hasRole(StaffRole.admin) || hasRole(StaffRole.treasurer);
  bool get canFinanceRead =>
      hasRole(StaffRole.admin) ||
      hasRole(StaffRole.treasurer) ||
      hasRole(StaffRole.boardChair) ||
      hasRole(StaffRole.controlCommittee) ||
      hasRole(StaffRole.accountant) ||
      hasRole(StaffRole.financeManager);
  bool get canSupportTasks =>
      hasRole(StaffRole.admin) ||
      hasRole(StaffRole.support) ||
      hasRole(StaffRole.loanOfficer);
  bool get canManageStaff => hasRole(StaffRole.admin);
  bool get canViewStaff =>
      isAdmin ||
      hasRole(StaffRole.boardChair) ||
      hasRole(StaffRole.controlCommittee);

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

  static StaffRole? _roleFromString(String value) {
    return switch (value) {
      'member' => StaffRole.member,
      'secretary' => StaffRole.secretary,
      'treasurer' => StaffRole.treasurer,
      'board_chair' => StaffRole.boardChair,
      'control_committee' => StaffRole.controlCommittee,
      'admin' => StaffRole.admin,
      'registration_reviewer' => StaffRole.registrationReviewer,
      'support' => StaffRole.support,
      'cashier' => StaffRole.cashier,
      'loan_officer' => StaffRole.loanOfficer,
      'accountant' => StaffRole.accountant,
      'finance_manager' => StaffRole.financeManager,
      _ => null,
    };
  }

  static String roleValue(StaffRole role) => switch (role) {
    StaffRole.member => 'member',
    StaffRole.secretary => 'secretary',
    StaffRole.treasurer => 'treasurer',
    StaffRole.boardChair => 'board_chair',
    StaffRole.controlCommittee => 'control_committee',
    StaffRole.admin => 'admin',
    StaffRole.registrationReviewer => 'registration_reviewer',
    StaffRole.support => 'support',
    StaffRole.cashier => 'cashier',
    StaffRole.loanOfficer => 'loan_officer',
    StaffRole.accountant => 'accountant',
    StaffRole.financeManager => 'finance_manager',
  };
}

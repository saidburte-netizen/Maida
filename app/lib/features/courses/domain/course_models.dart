class CourseOffering {
  const CourseOffering({
    required this.id,
    required this.title,
    this.startsOn,
    this.endsOn,
    this.capacity,
    this.seatsTaken = 0,
    this.myStatus,
  });

  factory CourseOffering.fromJson(Map<String, dynamic> json) {
    return CourseOffering(
      id: json['offering_id'] as String? ?? json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      startsOn: DateTime.tryParse(json['starts_on'] as String? ?? ''),
      endsOn: DateTime.tryParse(json['ends_on'] as String? ?? ''),
      capacity: (json['capacity'] as num?)?.toInt(),
      seatsTaken: (json['seats_taken'] as num?)?.toInt() ?? 0,
      myStatus: json['my_status'] as String?,
    );
  }

  final String id;
  final String title;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final int? capacity;
  final int seatsTaken;
  final String? myStatus;

  bool get isFull => capacity != null && seatsTaken >= capacity!;
  bool get canApply =>
      myStatus == null || (myStatus != 'applied' && myStatus != 'approved');
}

class Course {
  const Course({
    required this.id,
    required this.code,
    required this.title,
    required this.category,
    this.titleAm,
    this.titleOm,
    this.summary,
    this.description,
    this.status,
    this.offerings = const [],
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    final raw = json['offerings'];
    return Course(
      id: json['course_id'] as String? ?? json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      titleAm: json['title_am'] as String?,
      titleOm: json['title_om'] as String?,
      summary: json['summary'] as String?,
      description: json['description'] as String?,
      category: json['category'] as String? ?? 'general',
      status: json['status'] as String?,
      offerings: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (item) =>
                      CourseOffering.fromJson(item.cast<String, dynamic>()),
                )
                .toList()
          : const [],
    );
  }

  final String id;
  final String code;
  final String title;
  final String? titleAm;
  final String? titleOm;
  final String? summary;
  final String? description;
  final String category;
  final String? status;
  final List<CourseOffering> offerings;
}

class Enrollment {
  const Enrollment({
    required this.id,
    required this.offeringId,
    required this.courseId,
    required this.courseTitle,
    required this.offeringTitle,
    required this.status,
    this.startsOn,
    this.endsOn,
    this.decisionNote,
    this.certificateNo,
    this.completedAt,
  });

  factory Enrollment.fromJson(Map<String, dynamic> json) {
    return Enrollment(
      id: json['enrollment_id'] as String? ?? json['id'] as String? ?? '',
      offeringId: json['offering_id'] as String? ?? '',
      courseId: json['course_id'] as String? ?? '',
      courseTitle: json['course_title'] as String? ?? '',
      offeringTitle: json['offering_title'] as String? ?? '',
      status: json['status'] as String? ?? 'applied',
      startsOn: DateTime.tryParse(json['starts_on'] as String? ?? ''),
      endsOn: DateTime.tryParse(json['ends_on'] as String? ?? ''),
      decisionNote: json['decision_note'] as String?,
      certificateNo: json['certificate_no'] as String?,
      completedAt: DateTime.tryParse(json['completed_at'] as String? ?? ''),
    );
  }

  final String id;
  final String offeringId;
  final String courseId;
  final String courseTitle;
  final String offeringTitle;
  final String status;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final String? decisionNote;
  final String? certificateNo;
  final DateTime? completedAt;

  bool get canWithdraw => status == 'applied' || status == 'approved';
}

class AdminEnrollment {
  const AdminEnrollment({
    required this.id,
    required this.offeringId,
    required this.courseTitle,
    required this.offeringTitle,
    required this.memberId,
    required this.memberNo,
    required this.fullName,
    required this.status,
    this.phone,
    this.createdAt,
  });

  factory AdminEnrollment.fromJson(Map<String, dynamic> json) {
    return AdminEnrollment(
      id: json['enrollment_id'] as String? ?? '',
      offeringId: json['offering_id'] as String? ?? '',
      courseTitle: json['course_title'] as String? ?? '',
      offeringTitle: json['offering_title'] as String? ?? '',
      memberId: json['member_id'] as String? ?? '',
      memberNo: json['member_no'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      status: json['status'] as String? ?? '',
      phone: json['phone'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final String offeringId;
  final String courseTitle;
  final String offeringTitle;
  final String memberId;
  final String memberNo;
  final String fullName;
  final String status;
  final String? phone;
  final DateTime? createdAt;
}

class CourseMaterial {
  const CourseMaterial({
    required this.id,
    required this.courseId,
    required this.title,
    required this.filePath,
    this.mimeType,
    this.sizeBytes,
    this.createdAt,
  });
  factory CourseMaterial.fromJson(Map<String, dynamic> json) => CourseMaterial(
    id: json['id'] as String? ?? '',
    courseId: json['course_id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    filePath: json['file_path'] as String? ?? '',
    mimeType: json['mime_type'] as String?,
    sizeBytes: (json['size_bytes'] as num?)?.toInt(),
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
  );
  final String id;
  final String courseId;
  final String title;
  final String filePath;
  final String? mimeType;
  final int? sizeBytes;
  final DateTime? createdAt;
}

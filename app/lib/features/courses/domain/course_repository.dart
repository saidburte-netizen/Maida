import 'course_models.dart';

abstract class CourseRepository {
  Future<List<Course>> listCourses();

  Future<List<Course>> listAllCourses();

  Future<void> apply(String offeringId);

  Future<void> withdraw(String enrollmentId);

  Future<List<Enrollment>> myEnrollments();

  Future<Course> saveCourse({
    required String code,
    required String title,
    String? id,
    String? titleAm,
    String? titleOm,
    String? summary,
    String? description,
    String category = 'general',
  });

  Future<void> setCourseStatus(String id, String status);

  Future<void> saveOffering({
    required String courseId,
    required String title,
    String? id,
    DateTime? startsOn,
    DateTime? endsOn,
    int? capacity,
    String status = 'open',
  });

  Future<List<AdminEnrollment>> listEnrollments({
    String? offeringId,
    String? status,
  });

  Future<void> decideEnrollment({
    required String enrollmentId,
    required String decision,
    String? note,
  });

  Future<void> completeEnrollment({required String enrollmentId, String? note});

  Future<List<CourseMaterial>> listCourseMaterials(String courseId);
  Future<void> addCourseMaterial({
    required String courseId,
    required String title,
    required String filePath,
    String? mimeType,
    required int sizeBytes,
  });
  Future<void> removeCourseMaterial(String id);
  Future<String> uploadCourseFile({
    required String courseId,
    required String fileName,
    required List<int> bytes,
    String? mimeType,
  });

  Future<void> deleteCourseFile(String path);

  Future<String> createCourseFileSignedUrl(String path);
}

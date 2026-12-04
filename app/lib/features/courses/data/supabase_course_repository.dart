import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/courses/domain/course_models.dart';
import 'package:maida_sacco/features/courses/domain/course_repository.dart';

class SupabaseCourseRepository implements CourseRepository {
  SupabaseCourseRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Course>> listCourses() async {
    final response = await _client.rpc<dynamic>('list_courses');
    return _list(response, Course.fromJson);
  }

  @override
  Future<List<Course>> listAllCourses() async {
    final response = await _client.rpc<dynamic>('list_all_courses');
    return _list(response, Course.fromJson);
  }

  @override
  Future<void> apply(String offeringId) async {
    await _client.rpc<dynamic>(
      'apply_for_course',
      params: {'p_offering_id': offeringId},
    );
  }

  @override
  Future<void> withdraw(String enrollmentId) async {
    await _client.rpc<dynamic>(
      'withdraw_course_application',
      params: {'p_enrollment_id': enrollmentId},
    );
  }

  @override
  Future<List<Enrollment>> myEnrollments() async {
    final response = await _client.rpc<dynamic>('list_my_enrollments');
    return _list(response, Enrollment.fromJson);
  }

  @override
  Future<Course> saveCourse({
    String? id,
    required String code,
    required String title,
    String? titleAm,
    String? titleOm,
    String? summary,
    String? description,
    String category = 'general',
  }) async {
    final response = await _client.rpc<dynamic>(
      'save_course',
      params: {
        'p_id': id,
        'p_code': code,
        'p_title': title,
        'p_title_am': titleAm,
        'p_title_om': titleOm,
        'p_summary': summary,
        'p_description': description,
        'p_category': category,
      },
    );
    if (response is Map) {
      final json = response.cast<String, dynamic>();
      return Course.fromJson({
        'course_id': json['id'],
        'code': json['code'],
        'title': json['title'],
        'title_am': json['title_am'],
        'title_om': json['title_om'],
        'summary': json['summary'],
        'description': json['description'],
        'category': json['category'],
        'offerings': const <Object>[],
      });
    }
    throw const ServerFailure();
  }

  @override
  Future<void> setCourseStatus(String id, String status) async {
    await _client.rpc<dynamic>(
      'set_course_status',
      params: {'p_id': id, 'p_status': status},
    );
  }

  @override
  Future<void> saveOffering({
    String? id,
    required String courseId,
    required String title,
    DateTime? startsOn,
    DateTime? endsOn,
    int? capacity,
    String status = 'open',
  }) async {
    await _client.rpc<dynamic>(
      'save_offering',
      params: {
        'p_id': id,
        'p_course_id': courseId,
        'p_title': title,
        'p_starts_on': startsOn?.toIso8601String().split('T').first,
        'p_ends_on': endsOn?.toIso8601String().split('T').first,
        'p_capacity': capacity,
        'p_status': status,
      },
    );
  }

  @override
  Future<List<AdminEnrollment>> listEnrollments({
    String? offeringId,
    String? status,
  }) async {
    final response = await _client.rpc<dynamic>(
      'list_enrollments',
      params: {
        'p_offering_id': offeringId,
        'p_status': status,
        'p_limit': 200,
        'p_offset': 0,
      },
    );
    return _list(response, AdminEnrollment.fromJson);
  }

  @override
  Future<void> decideEnrollment({
    required String enrollmentId,
    required String decision,
    String? note,
  }) async {
    await _client.rpc<dynamic>(
      'decide_enrollment',
      params: {
        'p_enrollment_id': enrollmentId,
        'p_decision': decision,
        'p_note': note,
      },
    );
  }

  @override
  Future<void> completeEnrollment({
    required String enrollmentId,
    String? note,
  }) async {
    await _client.rpc<dynamic>(
      'complete_enrollment',
      params: {'p_enrollment_id': enrollmentId, 'p_note': note},
    );
  }

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) => parse(item.cast<String, dynamic>()))
          .toList();
    }
    if (value is Map) return [parse(value.cast<String, dynamic>())];
    throw const ServerFailure();
  }
}

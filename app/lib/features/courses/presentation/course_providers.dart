import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/courses/data/supabase_course_repository.dart';
import 'package:maida_sacco/features/courses/domain/course_models.dart';
import 'package:maida_sacco/features/courses/domain/course_repository.dart';

final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  return SupabaseCourseRepository(ref.watch(supabaseClientProvider));
});

final coursesProvider = FutureProvider.autoDispose<List<Course>>((ref) {
  return ref.watch(courseRepositoryProvider).listCourses();
});

final allCoursesProvider = FutureProvider.autoDispose<List<Course>>((ref) {
  return ref.watch(courseRepositoryProvider).listAllCourses();
});

final myEnrollmentsProvider = FutureProvider.autoDispose<List<Enrollment>>((
  ref,
) {
  return ref.watch(courseRepositoryProvider).myEnrollments();
});

final adminEnrollmentsProvider = FutureProvider.autoDispose
    .family<List<AdminEnrollment>, String?>((ref, status) {
      return ref
          .watch(courseRepositoryProvider)
          .listEnrollments(status: status);
    });

final courseMaterialsProvider = FutureProvider.autoDispose
    .family<List<CourseMaterial>, String>((ref, courseId) {
      return ref.watch(courseRepositoryProvider).listCourseMaterials(courseId);
    });

import '../support/fake_api.dart';
import '../support/layout_checks.dart';

void main() {
  testScreensFit(
    [
      '/teacher/home',
      '/teacher/home/attendance/g-1',
      '/teacher/groups',
      '/teacher/groups/g-1',
      '/teacher/homework',
      '/teacher/homework/new',
      '/teacher/homework/a-1',
      '/teacher/homework/a-1/grade/s-1',
      '/teacher/profile',
      '/teacher/profile/schedule',
      '/teacher/profile/salary',
    ],
    role: 'teacher',
    api: teacherApi,
  );
}

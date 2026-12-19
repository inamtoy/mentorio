import '../support/fake_api.dart';
import '../support/layout_checks.dart';

void main() {
  testScreensFit(['/login', '/forgot-password'], role: null, api: studentApi);
  testScreensFit(
    [
      '/student/home',
      '/student/schedule',
      '/student/homework',
      '/student/homework/a-new',
      '/student/homework/a-graded',
      '/student/homework/a-closed',
      '/student/homework/a-new/submit',
      '/student/homework/a-sent/submit',
      '/student/profile',
      '/student/profile/groups',
      '/student/profile/attendance',
      '/student/profile/grades',
      '/student/profile/payments',
    ],
    role: 'student',
    api: studentApi,
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/session.dart';
import 'package:mentorio/core/router/app_router.dart';

import '../support/fake_adapter.dart';

SessionUser user(String role, {bool mustChange = false}) =>
    SessionUser.fromJson({...userJson(role: role), 'must_change_password': mustChange});

void main() {
  test('restoring holds on the startup screen', () {
    expect(authRedirect(const AuthRestoring(), '/student/home'), Routes.startup);
    expect(authRedirect(const AuthRestoring(), Routes.startup), isNull);
  });

  test('signed out may only see login and password reset', () {
    expect(authRedirect(const SignedOut(), '/student/home'), Routes.login);
    expect(authRedirect(const SignedOut(), Routes.startup), Routes.login);
    expect(authRedirect(const SignedOut(), Routes.login), isNull);
    expect(authRedirect(const SignedOut(), Routes.forgotPassword), isNull);
  });

  test('a student lands in the student portal and cannot open the teacher one', () {
    final s = SignedIn(user('student'));
    expect(authRedirect(s, Routes.login), Routes.studentHome);
    expect(authRedirect(s, '/teacher/home'), Routes.studentHome);
    expect(authRedirect(s, '/student/schedule'), isNull);
  });

  test('a teacher lands in the teacher portal and cannot open the student one', () {
    final t = SignedIn(user('teacher'));
    expect(authRedirect(t, Routes.startup), Routes.teacherHome);
    expect(authRedirect(t, '/student/home'), Routes.teacherHome);
    expect(authRedirect(t, '/teacher/groups'), isNull);
  });

  test('an admin-set password must be changed before anything else', () {
    final s = SignedIn(user('student', mustChange: true));
    expect(authRedirect(s, '/student/home'), Routes.changePassword);
    expect(authRedirect(s, Routes.changePassword), isNull);
  });

  test('other roles only see the "use the website" screen', () {
    expect(authRedirect(const UnsupportedRole('center_admin'), Routes.login), Routes.unsupported);
    expect(authRedirect(const UnsupportedRole('parent'), Routes.unsupported), isNull);
  });
}

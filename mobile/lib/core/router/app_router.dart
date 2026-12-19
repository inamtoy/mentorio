import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/change_password_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/unsupported_role_screen.dart';
import '../../features/homework/presentation/homework_detail_screen.dart';
import '../../features/homework/presentation/homework_screen.dart';
import '../../features/homework/presentation/submission_editor_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/schedule/presentation/schedule_screen.dart';
import '../../features/shell/role_shell.dart';
import '../../features/shell/startup_screen.dart';
import '../../features/student/presentation/student_home_screen.dart';
import '../../features/student/presentation/student_records_screens.dart';
import '../../features/teacher/presentation/roll_call_screen.dart';
import '../../features/teacher/presentation/teacher_groups_screens.dart';
import '../../features/teacher/presentation/teacher_home_screen.dart';
import '../../features/teacher/presentation/teacher_homework_screens.dart';
import '../../features/teacher/presentation/teacher_profile_screens.dart';
import '../auth/auth_controller.dart';
import '../auth/session.dart';

abstract final class Routes {
  static const startup = '/startup';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const unsupported = '/unsupported';
  static const changePassword = '/change-password';
  static const studentHome = '/student/home';
  static const teacherHome = '/teacher/home';
}

/// Where the app must be for [auth], given the current [location]; null to
/// stay. Pure, so the role routing is unit-tested without widgets.
String? authRedirect(AuthState auth, String location) {
  switch (auth) {
    case AuthRestoring():
      return location == Routes.startup ? null : Routes.startup;
    case SignedOut():
      return (location == Routes.login || location == Routes.forgotPassword) ? null : Routes.login;
    case UnsupportedRole():
      return location == Routes.unsupported ? null : Routes.unsupported;
    case SignedIn(:final user):
      if (user.mustChangePassword) {
        return location == Routes.changePassword ? null : Routes.changePassword;
      }
      return switch (user.role) {
        AppRole.student => location.startsWith('/student/') ? null : Routes.studentHome,
        AppRole.teacher => location.startsWith('/teacher/') ? null : Routes.teacherHome,
        // Never stored as SignedIn (see AuthController), but stay safe.
        AppRole.other => Routes.unsupported,
      };
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<AuthState>(ref.read(authControllerProvider));
  ref.listen(authControllerProvider, (_, next) => refresh.value = next);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: Routes.startup,
    refreshListenable: refresh,
    redirect: (context, state) => authRedirect(refresh.value, state.matchedLocation),
    routes: [
      GoRoute(path: Routes.startup, builder: (_, _) => const StartupScreen()),
      GoRoute(
        path: Routes.login,
        // A short fade: RoleShell is already blank by the time this runs.
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          transitionDuration: const Duration(milliseconds: 200),
          reverseTransitionDuration: const Duration(milliseconds: 200),
          transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
          child: LoginScreen(notice: state.extra is String ? state.extra! as String : null),
        ),
      ),
      GoRoute(path: Routes.forgotPassword, builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: Routes.unsupported, builder: (_, _) => const UnsupportedRoleScreen()),
      GoRoute(path: Routes.changePassword, builder: (_, _) => const ChangePasswordScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => RoleShell(role: AppRole.student, shell: shell),
        branches: [
          _branch('/student/home', const StudentHomeScreen()),
          _branch('/student/schedule', const ScheduleScreen.student()),
          _branch(
            '/student/homework',
            const HomeworkScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => HomeworkDetailScreen(assignmentId: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'submit',
                    builder: (_, state) => SubmissionEditorScreen(assignmentId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          _branch(
            '/student/profile',
            const ProfileScreen(),
            routes: [
              GoRoute(path: 'groups', builder: (_, _) => const MyGroupsScreen()),
              GoRoute(path: 'attendance', builder: (_, _) => const AttendanceHistoryScreen()),
              GoRoute(path: 'grades', builder: (_, _) => const GradesScreen()),
              GoRoute(path: 'payments', builder: (_, _) => const PaymentsScreen()),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => RoleShell(role: AppRole.teacher, shell: shell),
        branches: [
          _branch(
            '/teacher/home',
            const TeacherHomeScreen(),
            routes: [
              GoRoute(
                path: 'attendance/:groupId',
                builder: (_, state) => RollCallScreen(groupId: state.pathParameters['groupId']!),
              ),
            ],
          ),
          _branch(
            '/teacher/groups',
            const TeacherGroupsScreen(),
            routes: [
              GoRoute(
                path: ':groupId',
                builder: (_, state) => TeacherGroupScreen(groupId: state.pathParameters['groupId']!),
                routes: [
                  GoRoute(
                    path: 'attendance',
                    builder: (_, state) => RollCallScreen(groupId: state.pathParameters['groupId']!),
                  ),
                ],
              ),
            ],
          ),
          _branch(
            '/teacher/homework',
            const TeacherHomeworkScreen(),
            routes: [
              // Before ':id', so "new" isn't read as an assignment id.
              GoRoute(path: 'new', builder: (_, _) => const AssignmentCreateScreen()),
              GoRoute(
                path: ':id',
                builder: (_, state) => TeacherAssignmentScreen(assignmentId: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'grade/:submissionId',
                    builder: (_, state) => GradeScreen(
                      assignmentId: state.pathParameters['id']!,
                      submissionId: state.pathParameters['submissionId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          _branch(
            '/teacher/profile',
            const ProfileScreen(),
            routes: [
              GoRoute(path: 'schedule', builder: (_, _) => const TeacherWeekScreen()),
              GoRoute(path: 'salary', builder: (_, _) => const SalaryScreen()),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String path, Widget screen, {List<RouteBase> routes = const []}) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => screen, routes: routes)],
);

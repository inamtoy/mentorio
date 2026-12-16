import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/session.dart';
import '../../../core/data/cached_fetch.dart';
import '../../../core/data/paged_list.dart';
import '../../../core/format/formats.dart';
import '../../attendance/domain/attendance_record.dart';
import '../../finance/domain/invoice.dart';
import '../../grades/domain/grade_row.dart';
import '../../groups/domain/group_membership.dart';
import '../../homework/domain/homework.dart';
import '../../schedule/domain/lesson.dart';
import '../domain/student_profile.dart';

/// Everything the student tabs read. Each provider loads from the API and
/// saves a copy; offline, it opens the saved copy marked stale (see
/// [cachedFetch]). Scoping to the student's own rows is the backend's job
/// (row-level filters + RLS); the app only narrows lists for display.

SessionUser _user(Ref ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null || user.studentProfileId == null) throw StateError('No signed-in student');
  return user;
}

final myMembershipsProvider = FutureProvider<Snapshot<List<GroupMembership>>>((ref) async {
  final user = _user(ref);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.memberships',
    fetchJson: () => ref.read(apiClientProvider).getAll('groups/members/'),
    parse: (json) => parseList(json, GroupMembership.fromJson),
  );
});

/// Lessons of one week (Monday's date), narrowed to the student's active
/// groups.
final weekLessonsProvider = FutureProvider.family<Snapshot<List<Lesson>>, String>((ref, mondayIso) async {
  final user = _user(ref);
  final memberships = await ref.watch(myMembershipsProvider.future);
  final groups = activeGroupIds(memberships.data);
  final sunday = isoDate(DateTime.parse(mondayIso).add(const Duration(days: 6)));
  final lessons = await cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.lessons.$mondayIso',
    fetchJson: () =>
        ref.read(apiClientProvider).getAll('schedule/lessons/', query: {'date_from': mondayIso, 'date_to': sunday}),
    parse: (json) => parseList(json, Lesson.fromJson).where((l) => groups.contains(l.group)).toList(),
  );
  return lessons;
});

/// The next two weeks, for Home's "next lesson".
final upcomingLessonsProvider = FutureProvider<Snapshot<List<Lesson>>>((ref) async {
  final user = _user(ref);
  final memberships = await ref.watch(myMembershipsProvider.future);
  final groups = activeGroupIds(memberships.data);
  final today = tashkentTodayIso();
  final until = isoDate(DateTime.parse(today).add(const Duration(days: 14)));
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.upcoming',
    fetchJson: () =>
        ref.read(apiClientProvider).getAll('schedule/lessons/', query: {'date_from': today, 'date_to': until}),
    parse: (json) => parseList(json, Lesson.fromJson).where((l) => groups.contains(l.group)).toList(),
  );
});

/// Assignments joined with the student's own submissions.
final studentHomeworkProvider = FutureProvider<Snapshot<List<HomeworkItem>>>((ref) async {
  final user = _user(ref);
  final memberships = await ref.watch(myMembershipsProvider.future);
  final groups = activeGroupIds(memberships.data);
  final api = ref.read(apiClientProvider);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.homework',
    fetchJson: () async {
      final results = await Future.wait([
        api.getAll('homework/assignments/'),
        api.getAll('homework/submissions/', query: {'student_profile': user.studentProfileId}),
      ]);
      return {'assignments': results[0], 'submissions': results[1]};
    },
    parse: (json) {
      final map = json! as Map<String, dynamic>;
      return buildHomework(
        assignments: parseList(map['assignments'], Assignment.fromJson),
        submissions: parseList(map['submissions'], Submission.fromJson),
        groupIds: groups,
      );
    },
  );
});

/// Present days / all marked days, from two one-row count queries — exact
/// at any history length without downloading it.
final attendanceSummaryProvider = FutureProvider<Snapshot<int?>>((ref) async {
  final user = _user(ref);
  final api = ref.read(apiClientProvider);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.attendanceSummary',
    fetchJson: () async {
      final pages = await Future.wait([
        api.getPage('attendance/', query: {'status': 'present'}, pageSize: 1),
        api.getPage('attendance/', pageSize: 1),
      ]);
      return {'present': pages[0].count, 'total': pages[1].count};
    },
    parse: (json) {
      final map = json! as Map<String, dynamic>;
      return presentPercent(present: map['present'] as int, total: map['total'] as int);
    },
  );
});

final gradeSummaryProvider = FutureProvider<Snapshot<List<GradeRow>>>((ref) async {
  final user = _user(ref);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.grades',
    fetchJson: () => ref.read(apiClientProvider).get('grades/student-summary/'),
    parse: (json) => parseList(json, GradeRow.fromJson),
  );
});

final myInvoicesProvider = FutureProvider<Snapshot<List<Invoice>>>((ref) async {
  final user = _user(ref);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.invoices',
    fetchJson: () => ref.read(apiClientProvider).getAll('finance/invoices/'),
    parse: (json) => parseList(json, Invoice.fromJson)..sort((a, b) => b.dueDate.compareTo(a.dueDate)),
  );
});

final myStudentProfileProvider = FutureProvider<Snapshot<StudentProfile>>((ref) async {
  final user = _user(ref);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.profile',
    fetchJson: () => ref.read(apiClientProvider).get('students/${user.studentProfileId}/'),
    parse: (json) => StudentProfile.fromJson(json! as Map<String, dynamic>),
  );
});

/// Attendance history, newest first, one page at a time.
class AttendanceHistory extends Notifier<PagedState<AttendanceRecord>> {
  late PagedLoader<AttendanceRecord> _loader;

  @override
  PagedState<AttendanceRecord> build() {
    _user(ref);
    _loader = PagedLoader(api: ref.read(apiClientProvider), path: 'attendance/', fromJson: AttendanceRecord.fromJson);
    Future.microtask(loadMore);
    return const PagedState(loading: true);
  }

  Future<void> loadMore() async {
    if (!state.hasMore || (state.loading && state.items.isNotEmpty)) return;
    state = state.copyWith(loading: true, clearError: true);
    state = await _loader.loadMore(state);
  }

  Future<void> refresh() async {
    state = const PagedState(loading: true);
    state = await _loader.loadMore(state);
  }
}

final attendanceHistoryProvider = NotifierProvider.autoDispose<AttendanceHistory, PagedState<AttendanceRecord>>(
  AttendanceHistory.new,
);

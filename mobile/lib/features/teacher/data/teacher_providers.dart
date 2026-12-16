import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/session.dart';
import '../../../core/data/cached_fetch.dart';
import '../../../core/format/formats.dart';
import '../../attendance/domain/attendance_record.dart';
import '../../homework/domain/homework.dart';
import '../../schedule/domain/lesson.dart';
import '../domain/roster.dart';
import '../domain/teaching_group.dart';

/// Everything the teacher tabs read, cached like the student side (see
/// [cachedFetch]). Which groups, rosters, marks and submissions a teacher
/// may see is decided by the backend (row filters + RLS); the app narrows
/// lists to the teacher's own groups only for display.

SessionUser teacherUser(Ref ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null || user.teacherProfileId == null) throw StateError('No signed-in teacher');
  return user;
}

final myTeachingGroupsProvider = FutureProvider<Snapshot<List<TeachingGroup>>>((ref) async {
  final user = teacherUser(ref);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.teachingGroups',
    fetchJson: () => ref.read(apiClientProvider).getAll('groups/', query: {'teacher': user.teacherProfileId}),
    parse: (json) {
      final groups = parseList(json, TeachingGroup.fromJson);
      // Running groups first, then by name.
      return groups..sort((a, b) {
        final byState = (a.isRunning ? 0 : 1).compareTo(b.isRunning ? 0 : 1);
        return byState != 0 ? byState : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    },
  );
});

/// The teacher's classes for one week (Monday's date): dated lessons of
/// their groups plus each group's regular weekly class (see
/// [teachingSessions]).
final teacherWeekProvider = FutureProvider.family<Snapshot<List<Lesson>>, String>((ref, mondayIso) async {
  final user = teacherUser(ref);
  final groups = await ref.watch(myTeachingGroupsProvider.future);
  final dates = [for (var i = 0; i < 7; i++) isoDate(DateTime.parse(mondayIso).add(Duration(days: i)))];
  final lessons = await cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.teacherLessons.$mondayIso',
    fetchJson: () => ref
        .read(apiClientProvider)
        .getAll('schedule/lessons/', query: {'date_from': dates.first, 'date_to': dates.last}),
    parse: (json) => parseList(json, Lesson.fromJson),
  );
  return Snapshot(
    teachingSessions(dates: dates, lessons: lessons.data, groups: groups.data),
    savedAt: lessons.savedAt ?? groups.savedAt,
    error: lessons.error ?? groups.error,
  );
});

/// Today's marks in the teacher's groups: group id → students marked.
final todayMarksProvider = FutureProvider<Snapshot<Map<String, int>>>((ref) async {
  final user = teacherUser(ref);
  final today = tashkentTodayIso();
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.todayMarks.$today',
    fetchJson: () => ref.read(apiClientProvider).getAll('attendance/', query: {'date': today}),
    parse: (json) {
      final out = <String, int>{};
      for (final r in parseList(json, AttendanceRecord.fromJson)) {
        out[r.group] = (out[r.group] ?? 0) + 1;
      }
      return out;
    },
  );
});

/// One assignment with everything handed in for it.
class TeacherAssignment {
  const TeacherAssignment(this.assignment, this.submissions);
  final Assignment assignment;
  final List<Submission> submissions;

  int get ungraded => submissions.where((s) => !s.isGraded).length;
}

/// The teacher's assignments (own groups only), newest due date first,
/// each with its submissions.
final teacherHomeworkProvider = FutureProvider<Snapshot<List<TeacherAssignment>>>((ref) async {
  final user = teacherUser(ref);
  final groups = await ref.watch(myTeachingGroupsProvider.future);
  final groupIds = {for (final g in groups.data) g.id};
  final api = ref.read(apiClientProvider);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.teacherHomework',
    fetchJson: () async {
      final results = await Future.wait([api.getAll('homework/assignments/'), api.getAll('homework/submissions/')]);
      return {'assignments': results[0], 'submissions': results[1]};
    },
    parse: (json) {
      final map = json! as Map<String, dynamic>;
      final byAssignment = <String, List<Submission>>{};
      for (final s in parseList(map['submissions'], Submission.fromJson)) {
        byAssignment.putIfAbsent(s.assignment, () => []).add(s);
      }
      return [
        for (final a in parseList(map['assignments'], Assignment.fromJson))
          if (groupIds.contains(a.group)) TeacherAssignment(a, byAssignment[a.id] ?? const []),
      ]..sort((a, b) => b.assignment.dueDate.compareTo(a.assignment.dueDate));
    },
  );
});

/// Active students of one group, by name.
final rosterProvider = FutureProvider.family<Snapshot<List<RosterMember>>, String>((ref, groupId) async {
  final user = teacherUser(ref);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.roster.$groupId',
    fetchJson: () =>
        ref.read(apiClientProvider).getAll('groups/members/', query: {'group': groupId, 'status': 'active'}),
    parse: (json) => activeRoster(parseList(json, RosterMember.fromJson)),
  );
});

/// Marks already saved for one group today (re-opening the sheet edits them).
final groupDayMarksProvider = FutureProvider.family<Snapshot<List<AttendanceRecord>>, String>((ref, groupId) async {
  final user = teacherUser(ref);
  final today = tashkentTodayIso();
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.marks.$groupId.$today',
    fetchJson: () => ref.read(apiClientProvider).getAll('attendance/', query: {'group': groupId, 'date': today}),
    parse: (json) => parseList(json, AttendanceRecord.fromJson),
  );
});

/// The status values the backend accepts, in its order.
final attendanceStatusesProvider = FutureProvider<Snapshot<List<AttendanceStatusOption>>>((ref) async {
  final user = teacherUser(ref);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.attendanceStatuses',
    fetchJson: () => ref.read(apiClientProvider).get('attendance/statuses/'),
    parse: (json) => parseList(json, AttendanceStatusOption.fromJson),
  );
});

/// Salary terms, current first. View only.
final mySalaryProvider = FutureProvider<Snapshot<List<SalaryRate>>>((ref) async {
  final user = teacherUser(ref);
  return cachedFetch(
    cache: ref.read(cacheStoreProvider),
    key: '${user.id}.salary',
    fetchJson: () =>
        ref.read(apiClientProvider).getAll('teachers/salaries/', query: {'teacher_profile': user.teacherProfileId}),
    parse: (json) => parseList(json, SalaryRate.fromJson)
      ..sort((a, b) {
        final byActive = (a.isActive ? 0 : 1).compareTo(b.isActive ? 0 : 1);
        return byActive != 0 ? byActive : b.effectiveFrom.compareTo(a.effectiveFrom);
      }),
  );
});

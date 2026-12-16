import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/api/api_client.dart';
import 'package:mentorio/core/auth/session.dart';
import 'package:mentorio/core/auth/token_store.dart';
import 'package:mentorio/core/cache/cache_store.dart';
import 'package:mentorio/features/attendance/domain/attendance_record.dart';
import 'package:mentorio/features/homework/data/homework_repository.dart';
import 'package:mentorio/features/homework/presentation/draft_files.dart';
import 'package:mentorio/features/schedule/domain/lesson.dart';
import 'package:mentorio/features/teacher/data/teacher_repository.dart';
import 'package:mentorio/features/teacher/domain/roll_call.dart';
import 'package:mentorio/features/teacher/domain/roster.dart';
import 'package:mentorio/features/teacher/domain/teaching_group.dart';
import 'package:mentorio/features/teacher/presentation/assignment_draft.dart';
import 'package:mentorio/features/teacher/presentation/roll_call_controller.dart';

import '../support/fake_adapter.dart';

TeachingGroup teachingGroup(
  String id, {
  List<String> days = const ['Mon', 'Wed'],
  String status = 'active',
  String? end,
}) => TeachingGroup.fromJson({
  'id': id,
  'organization': 'org-1',
  'name': 'Group $id',
  'course_name': 'English',
  'status': status,
  'days_of_week': days,
  'start_time': '14:00:00',
  'end_time': '15:30:00',
  'room': '5',
  'enrolled_count': 3,
  'end_date': end,
});

Lesson lesson(String id, String group, String date, {String status = 'scheduled'}) => Lesson.fromJson({
  'id': id,
  'group': group,
  'group_name': 'G',
  'date': date,
  'start_time': '10:00:00',
  'end_time': '11:00:00',
  'status': status,
});

RosterMember member(String id, String name) => RosterMember.fromJson({
  'student_profile': id,
  'student_name': name,
  'student_login_id': 'EDU$id',
  'status': 'active',
});

AttendanceRecord record(String student, String status, {String date = '2026-12-17', String group = 'g1'}) =>
    AttendanceRecord.fromJson({
      'id': 'a-$student',
      'student_profile': student,
      'group': group,
      'date': date,
      'status': status,
    });

ApiClient api(FakeAdapter adapter) => ApiClient(
  tokens: MemoryTokenStore(
    tokens: const AuthTokens(access: 'a', refresh: 'r'),
  ),
  onSessionExpired: () {},
  baseUrl: 'https://test/api/v1/',
  adapter: adapter,
);

void main() {
  group('teaching sessions', () {
    // 2026-12-14 is a Monday, 12-16 a Wednesday.
    test('weekly timetable fills days without a dated lesson', () {
      final s = teachingSessions(dates: ['2026-12-14', '2026-12-15'], lessons: const [], groups: [teachingGroup('g1')]);
      expect(s.map((x) => '${x.group} ${x.date}'), ['g1 2026-12-14']);
      expect(s.single.startTime, '14:00:00');
    });

    test('a dated lesson replaces that day\'s regular class, cancelled included', () {
      final s = teachingSessions(
        dates: ['2026-12-14', '2026-12-16'],
        lessons: [
          lesson('L1', 'g1', '2026-12-14'),
          lesson('L2', 'g1', '2026-12-16', status: 'cancelled'),
        ],
        groups: [teachingGroup('g1')],
      );
      expect(s.map((x) => x.id), ['L1', 'L2']);
      expect(s[1].status, LessonStatus.cancelled);
    });

    test('other teachers\' lessons, finished groups and past end dates are left out', () {
      final s = teachingSessions(
        dates: ['2026-12-14'],
        lessons: [lesson('X', 'someone-else', '2026-12-14')],
        groups: [
          teachingGroup('done', status: 'completed'),
          teachingGroup('ended', end: '2026-12-01'),
        ],
      );
      expect(s, isEmpty);
    });
  });

  group('roll-call', () {
    final roster = [member('s1', 'Ali'), member('s2', 'Bona'), member('s3', 'Vali')];

    test('everyone starts present; one tap marks absent, another undoes it', () {
      final call = RollCall(group: 'g1', date: '2026-12-17', roster: roster);
      expect(call.marks.values.toSet(), {'present'});
      expect(call.hasUnsavedChanges, isTrue, reason: 'a new sheet still needs one save');
      call.toggle('s2');
      expect(call.exceptions, {'s2': 'absent'});
      call.toggle('s2');
      expect(call.exceptions, isEmpty);
    });

    test('today\'s saved marks prefill the sheet; a draft goes on top', () {
      final call = RollCall(
        group: 'g1',
        date: '2026-12-17',
        roster: roster,
        saved: [
          record('s1', 'late'),
          record('s2', 'absent', date: '2026-12-16'),
        ],
        draft: {'s3': 'excused'},
      );
      expect(call.marks, {'s1': 'late', 's2': 'present', 's3': 'excused'});
      expect(call.wasSaved, isTrue);
      expect(call.hasUnsavedChanges, isTrue);
    });

    test('bulk body lists every student once', () {
      final call = RollCall(group: 'g1', date: '2026-12-17', roster: roster)..set('s3', 'late');
      expect(call.toBulkJson(), {
        'group': 'g1',
        'date': '2026-12-17',
        'records': [
          {'student_profile': 's1', 'status': 'present'},
          {'student_profile': 's2', 'status': 'present'},
          {'student_profile': 's3', 'status': 'late'},
        ],
      });
    });
  });

  group('roll-call save', () {
    late MemoryCacheStore cache;
    late bool online;
    late List<Map<String, dynamic>> posted;
    late FakeAdapter adapter;
    final roster = [member('s1', 'Ali'), member('s2', 'Bona')];

    setUp(() {
      cache = MemoryCacheStore();
      online = true;
      posted = [];
      adapter = FakeAdapter({
        'POST attendance/bulk/': (r) {
          if (!online) throw DioException(requestOptions: r, type: DioExceptionType.connectionError);
          final body = r.data as Map<String, dynamic>;
          posted.add(body);
          return FakeResponse(
            200,
            envelope([
              for (final rec in body['records'] as List)
                {
                  'id': 'a-${rec['student_profile']}',
                  'student_profile': rec['student_profile'],
                  'group': body['group'],
                  'date': body['date'],
                  'status': rec['status'],
                },
            ]),
          );
        },
      });
    });

    RollCallController controller() =>
        RollCallController(TeacherRepository(api(adapter), cache, 'u-1'), group: 'g1', date: '2026-12-17');

    test('a failed save keeps the marks, on screen and on the phone', () async {
      final c = controller();
      await c.open(roster: roster, saved: const []);
      c.toggle('s2');
      online = false;

      expect(await c.save(), isFalse);
      expect(c.error, isNotNull);
      expect(c.call!.statusOf('s2'), 'absent');

      // The app is closed and opened again: the marks come back.
      final reopened = controller();
      await reopened.open(roster: roster, saved: const []);
      expect(reopened.call!.statusOf('s2'), 'absent');

      online = true;
      expect(await reopened.save(), isTrue);
      expect(posted.single['records'], [
        {'student_profile': 's1', 'status': 'present'},
        {'student_profile': 's2', 'status': 'absent'},
      ]);
    });

    test('a successful save clears the phone copy and marks the sheet saved', () async {
      final c = controller();
      await c.open(roster: roster, saved: const []);
      c.set('s1', 'late');
      expect(await c.save(), isTrue);
      expect(c.justSaved, isTrue);
      expect(c.call!.hasUnsavedChanges, isFalse);

      final reopened = controller();
      await reopened.open(roster: roster, saved: [record('s1', 'late'), record('s2', 'present')]);
      expect(reopened.call!.marks, {'s1': 'late', 's2': 'present'});
      expect(reopened.call!.hasUnsavedChanges, isFalse);
    });

    test('20 students with 2 absentees: one request, two taps', () async {
      final big = [for (var i = 0; i < 20; i++) member('s$i', 'Student $i')];
      final c = controller();
      await c.open(roster: big, saved: const []);
      c
        ..toggle('s3')
        ..toggle('s11');
      expect(await c.save(), isTrue);
      expect(adapter.count('POST attendance/bulk/'), 1);
      final statuses = (posted.single['records'] as List).map((r) => r['status']).toList();
      expect(statuses.where((s) => s == 'absent'), hasLength(2));
      expect(statuses, hasLength(20));
    });
  });

  group('assignments and grades', () {
    test('a new assignment needs group, title, due date and a sane max score', () {
      final d = AssignmentDraft(
        teacher: TeacherRepository(api(FakeAdapter({})), MemoryCacheStore(), 'u-1'),
        files: HomeworkRepository(api(FakeAdapter({}))),
      )..update((d) => d.maxScore = '0');
      expect(d.validate(), {
        AssignmentProblem.noGroup,
        AssignmentProblem.noTitle,
        AssignmentProblem.noDueDate,
        AssignmentProblem.badMaxScore,
      });
    });

    test('creates with uploaded file ids; a failed create does not re-upload', () async {
      var uploads = 0;
      var fail = true;
      Map<String, dynamic>? body;
      final adapter = FakeAdapter({
        'POST homework/attachments/': (r) {
          uploads++;
          return FakeResponse(
            201,
            envelope({'id': 'f$uploads', 'original_name': 'task.pdf', 'mime_type': 'application/pdf', 'size_bytes': 3}),
          );
        },
        'POST homework/assignments/': (r) {
          if (fail) return FakeResponse(500, envelope(null, success: false, message: 'boom'));
          body = r.data as Map<String, dynamic>;
          return FakeResponse(201, envelope({...body!, 'id': 'as-1', 'group_name': 'G', 'attachments': <Object>[]}));
        },
      });
      final d =
          AssignmentDraft(
            teacher: TeacherRepository(api(adapter), MemoryCacheStore(), 'u-1'),
            files: HomeworkRepository(api(adapter)),
          )..update((d) {
            d
              ..group = 'g1'
              ..title = ' Essay '
              ..dueDate = '2026-12-24'
              ..maxScore = '50';
          });
      d.addFiles([
        DraftFile.local(name: 'task.pdf', size: 3, read: () async => [1, 2, 3]),
      ]);

      expect(await d.send(organization: 'org-1'), isNull);
      expect(uploads, 1);
      fail = false;
      expect(await d.send(organization: 'org-1'), isNotNull);
      expect(uploads, 1);
      expect(body, {
        'organization': 'org-1',
        'group': 'g1',
        'title': 'Essay',
        'description': '',
        'due_date': '2026-12-24',
        'max_score': 50,
        'status': 'active',
        'attachment_ids': ['f1'],
      });
    });

    test('grading sends score and trimmed feedback only', () async {
      Map<String, dynamic>? body;
      final adapter = FakeAdapter({
        'PATCH homework/submissions/sub-1/': (r) {
          body = r.data as Map<String, dynamic>;
          return FakeResponse(
            200,
            envelope({'id': 'sub-1', 'assignment': 'a-1', 'score': 45, 'feedback': 'Good', 'attachments': <Object>[]}),
          );
        },
      });
      final saved = await TeacherRepository(
        api(adapter),
        MemoryCacheStore(),
        'u-1',
      ).grade('sub-1', score: 45, feedback: '  Good  ');
      expect(body, {'score': 45, 'feedback': 'Good'});
      expect(saved.isGraded, isTrue);
    });
  });

  test('salary amounts parse from strings and numbers', () {
    final r = SalaryRate.fromJson({
      'id': 's',
      'salary_type': 'fixed',
      'amount': '4500000.00',
      'percentage_value': null,
      'effective_from': '2026-09-01',
      'is_active': true,
    });
    expect(r.amount, 4500000);
    expect(r.percentage, isNull);
  });
}

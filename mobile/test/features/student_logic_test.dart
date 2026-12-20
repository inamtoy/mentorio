import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/api/api_client.dart';
import 'package:mentorio/core/api/api_exception.dart';
import 'package:mentorio/core/auth/session.dart';
import 'package:mentorio/core/auth/token_store.dart';
import 'package:mentorio/core/cache/cache_store.dart';
import 'package:mentorio/core/data/cached_fetch.dart';
import 'package:mentorio/core/format/formats.dart';
import 'package:mentorio/features/attendance/domain/attendance_record.dart';
import 'package:mentorio/features/finance/domain/invoice.dart';
import 'package:mentorio/features/groups/domain/group_membership.dart';
import 'package:mentorio/features/homework/domain/homework.dart';
import 'package:mentorio/features/schedule/domain/lesson.dart';
import 'package:mentorio/features/schedule/presentation/week_strip.dart';

import '../support/fake_adapter.dart';

Map<String, dynamic> assignmentJson(
  String id, {
  String group = 'g1',
  String due = '2026-12-20',
  String status = 'active',
}) => {
  'id': id,
  'organization': 'org-1',
  'group': group,
  'group_name': 'Ingliz tili A1',
  'title': 'Task $id',
  'description': '',
  'due_date': due,
  'max_score': 100,
  'status': status,
  'attachments': <Object>[],
  'created_at': '2026-12-01T10:00:00+05:00',
};

Map<String, dynamic> submissionJson(String assignment, {int? score}) => {
  'id': 'sub-$assignment',
  'assignment': assignment,
  'content': 'answer',
  'submitted_at': '2026-12-10T10:00:00+05:00',
  'score': score,
  'feedback': score == null ? null : 'Good',
  'graded_at': score == null ? null : '2026-12-11T10:00:00+05:00',
  'is_late': false,
  'attachments': <Object>[],
};

Lesson lesson(String id, String date, String start, String end, {String status = 'scheduled'}) => Lesson.fromJson({
  'id': id,
  'group': 'g1',
  'group_name': 'A1',
  'course_name': 'English',
  'teacher_name': 'T',
  'date': date,
  'start_time': start,
  'end_time': end,
  'room': '  ',
  'topic': null,
  'status': status,
});

void main() {
  group('homework', () {
    final assignments = [
      assignmentJson('a-new', due: '2026-12-20'),
      assignmentJson('a-overdue', due: '2026-12-10'),
      assignmentJson('a-submitted', due: '2026-12-15'),
      assignmentJson('a-graded', due: '2026-12-01', status: 'closed'),
      assignmentJson('a-other-group', group: 'g2'),
    ].map(Assignment.fromJson);
    final submissions = [submissionJson('a-submitted'), submissionJson('a-graded', score: 85)].map(Submission.fromJson);
    final items = buildHomework(assignments: assignments, submissions: submissions, groupIds: {'g1'});
    HomeworkItem byId(String id) => items.singleWhere((i) => i.assignment.id == id);

    test('only the student\'s active groups (plus anything they handed in)', () {
      expect(items.map((i) => i.assignment.id), isNot(contains('a-other-group')));
      expect(items, hasLength(4));
    });

    test('New / Submitted / Graded comes from the submission and its score', () {
      expect(byId('a-new').status, HomeworkStatus.fresh);
      expect(byId('a-submitted').status, HomeworkStatus.submitted);
      expect(byId('a-graded').status, HomeworkStatus.graded);
      expect(byId('a-graded').submission!.score, 85);
    });

    test('overdue only when not handed in and past due', () {
      expect(byId('a-overdue').isOverdue('2026-12-17'), isTrue);
      expect(byId('a-new').isOverdue('2026-12-17'), isFalse);
      expect(byId('a-submitted').isOverdue('2026-12-17'), isFalse);
    });

    test('graded or closed work cannot be edited', () {
      expect(byId('a-new').canEdit, isTrue);
      expect(byId('a-submitted').canEdit, isTrue);
      expect(byId('a-graded').canEdit, isFalse);
    });

    test('due soon: unsubmitted active work up to the cut-off, overdue first', () {
      final soon = dueSoon(items, '2026-12-24');
      expect(soon.map((i) => i.assignment.id), ['a-overdue', 'a-new']);
    });
  });

  group('schedule', () {
    test('next lesson skips ended and cancelled lessons', () {
      final lessons = [
        lesson('ended', '2026-12-17', '09:00:00', '10:00:00'),
        lesson('cancelled', '2026-12-17', '11:00:00', '12:00:00', status: 'cancelled'),
        lesson('later', '2026-12-18', '09:00:00', '10:00:00'),
        lesson('now', '2026-12-17', '13:00:00', '14:30:00'),
      ];
      expect(nextLesson(lessons, '2026-12-17 13:30:00')!.id, 'now');
      expect(nextLesson(lessons, '2026-12-17 15:00:00')!.id, 'later');
      expect(nextLesson(lessons, '2026-12-19 00:00:00'), isNull);
    });

    test('blank room is treated as no room', () {
      expect(lesson('x', '2026-12-17', '09:00:00', '10:00:00').room, isNull);
    });

    test('week starts on Monday', () {
      expect(mondayOf('2026-12-17'), '2026-12-14'); // Thursday
      expect(mondayOf('2026-12-14'), '2026-12-14');
      expect(mondayOf('2026-12-20'), '2026-12-14'); // Sunday
      expect(shiftDays('2026-12-28', 7), '2027-01-04');
    });

    test('Tashkent now key is UTC+5 whatever the phone zone', () {
      expect(tashkentNowKey(DateTime.utc(2026, 12, 16, 20, 30)), '2026-12-17 01:30:00');
    });
  });

  test('attendance percent counts present only, null without records', () {
    expect(presentPercent(present: 17, total: 20), 85);
    expect(presentPercent(present: 0, total: 0), isNull);
  });

  test('invoice amounts parse from decimal strings and numbers alike', () {
    // Real local API payload: total is a string, paid and balance are numbers.
    final i = Invoice.fromJson({
      'id': 'i1',
      'invoice_number': 'INV-2026-0007',
      'status': 'partially_paid',
      'total_amount': '2500000.00',
      'paid_amount': 1000000.0,
      'balance': 1500000,
      'due_date': '2026-10-18',
    });
    expect([i.total, i.paid, i.balance], [2500000, 1000000, 1500000]);
    expect(i.isOpen, isTrue);
  });

  test('only active memberships count as current groups', () {
    final ids = activeGroupIds([
      GroupMembership.fromJson({'id': '1', 'group': 'g1', 'status': 'active'}),
      GroupMembership.fromJson({'id': '2', 'group': 'g2', 'status': 'dropped'}),
    ]);
    expect(ids, {'g1'});
  });

  group('cachedFetch', () {
    late MemoryCacheStore cache;
    late bool online;
    late ApiClient api;

    setUp(() {
      cache = MemoryCacheStore();
      online = true;
      final adapter = FakeAdapter({
        'GET schedule/lessons/': (r) {
          if (!online) throw DioException(requestOptions: r, type: DioExceptionType.connectionError);
          return FakeResponse(200, envelope([1, 2, 3]));
        },
        'GET forbidden/': (r) => FakeResponse(403, envelope(null, success: false, message: 'No')),
      });
      api = ApiClient(
        tokens: MemoryTokenStore(
          tokens: const AuthTokens(access: 'a', refresh: 'r'),
        ),
        onSessionExpired: () {},
        baseUrl: 'https://test/api/v1/',
        adapter: adapter,
      );
    });

    Future<Snapshot<List<int>>> load(String path) => cachedFetch(
      cache: cache,
      key: 'k',
      fetchJson: () => api.get(path),
      parse: (json) => (json! as List).cast<int>(),
    );

    test('fresh data is saved and not marked stale', () async {
      final s = await load('schedule/lessons/');
      expect(s.data, [1, 2, 3]);
      expect(s.isStale, isFalse);
      expect(cache.entries.containsKey('k'), isTrue);
    });

    test('offline: opens the saved copy, marked stale', () async {
      await load('schedule/lessons/');
      online = false;
      final s = await load('schedule/lessons/');
      expect(s.data, [1, 2, 3]);
      expect(s.isStale, isTrue);
      expect((s.error! as ApiException).kind, ApiErrorKind.offline);
    });

    test('offline with nothing saved: the error surfaces', () async {
      online = false;
      await expectLater(
        load('schedule/lessons/'),
        throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.offline)),
      );
    });

    test('a real refusal is never hidden behind a cached copy', () async {
      cache.entries['k'] = Cached<dynamic>([9], DateTime.now());
      await expectLater(
        load('forbidden/'),
        throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.forbidden)),
      );
    });
  });
}

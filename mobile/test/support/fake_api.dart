import 'package:mentorio/core/format/formats.dart';

import 'fake_adapter.dart';

/// A small but awkward center: long names, long titles, every status. Field
/// names follow the backend serializers; dates are relative to today.

String day(int offset) => isoDate(DateTime.parse(tashkentTodayIso()).add(Duration(days: offset)));

Map<String, dynamic> page(List<Map<String, dynamic>> rows) => envelope({
  'results': rows,
  'pagination': {'count': rows.length, 'page': 1, 'next': null},
});

FakeHandler rows(List<Map<String, dynamic>> r) =>
    (_) => FakeResponse(200, page(r));

const longGroup = 'Ingliz tili — IELTS intensiv tayyorlov, ertalabki guruh B2';
const longName = 'Abdurahmonxon Muhammadsodiqov Bahodirjon o‘g‘li';

const _file = {
  'id': 'f-1',
  'original_name': 'Uyga vazifa — mustaqil ish uchun topshiriqlar (yakuniy variant).pdf',
  'mime_type': 'application/pdf',
  'size_bytes': 2400000,
};

Map<String, dynamic> _lesson(String id, int offset, String status) => {
  'id': id,
  'group': 'g-1',
  'group_name': longGroup,
  'course_name': 'English for Academic Purposes',
  'teacher_name': longName,
  'date': day(offset),
  'start_time': '09:00:00',
  'end_time': '10:30:00',
  'room': '204-xona, 2-qavat',
  'topic': 'Reading: skimming and scanning long academic texts',
  'status': status,
};

Map<String, dynamic> _assignment(String id, int due, {String status = 'active'}) => {
  'id': id,
  'organization': 'org-1',
  'group': 'g-1',
  'group_name': longGroup,
  'title': 'Writing Task 2: advantages and disadvantages of studying abroad',
  'description': 'Kamida 250 so‘z. Kirish, ikki asosiy qism va xulosa bo‘lsin.',
  'due_date': day(due),
  'max_score': 100,
  'status': status,
  'attachments': [_file],
  'created_at': '2026-12-01T08:00:00Z',
};

Map<String, dynamic> submissionJson(String id, String assignment, {int? score}) => {
  'id': id,
  'assignment': assignment,
  'student_profile': 'sp-1',
  'student_name': longName,
  'content': 'Studying abroad has become increasingly common.',
  'submitted_at': '2026-12-10T08:00:00Z',
  'score': score,
  'feedback': score == null ? null : 'Yaxshi ish, lekin xulosa qismini kengaytiring.',
  'graded_at': score == null ? null : '2026-12-11T08:00:00Z',
  'is_late': true,
  'attachments': [_file],
};

Map<String, dynamic> _mark(String id, int offset, String status) => {
  'id': id,
  'student_profile': 'sp-1',
  'group': 'g-1',
  'group_name': longGroup,
  'course_name': 'English',
  'date': day(offset),
  'status': status,
  'notes': 'Ota-onasi oldindan ogohlantirgan',
};

Map<String, dynamic> _invoice(String id, String status, num paid) => {
  'id': id,
  'invoice_number': 'INV-2026-000$id',
  'group_name': longGroup,
  'status': status,
  'total_amount': '12450000.00',
  'paid_amount': paid,
  'balance': 12450000 - paid,
  'due_date': day(-3),
  'billing_period': '2026-12-01',
};

Map<String, dynamic> _member(String id, String name) => {
  'id': 'm-$id',
  'group': 'g-1',
  'group_name': longGroup,
  'course_name': 'English for Academic Purposes',
  'student_profile': id,
  'student_name': name,
  'student_login_id': 'EDU100038',
  'student_phone': '+998901234567',
  'status': 'active',
  'created_at': '2026-09-01T08:00:00Z',
};

Map<String, FakeHandler> studentApi() => {
  'GET groups/members/': rows([_member('sp-1', longName)]),
  'GET schedule/lessons/': rows([_lesson('l-1', 0, 'cancelled'), _lesson('l-2', 1, 'scheduled')]),
  'GET homework/assignments/': rows([
    _assignment('a-new', 2),
    _assignment('a-late', -2),
    _assignment('a-sent', 3),
    _assignment('a-graded', 1),
    _assignment('a-closed', -9, status: 'closed'),
  ]),
  'GET homework/submissions/': rows([submissionJson('s-1', 'a-sent'), submissionJson('s-2', 'a-graded', score: 92)]),
  'GET attendance/': rows([
    for (final (i, s) in ['present', 'absent', 'late', 'excused', 'early_leave', 'sick'].indexed) _mark('at-$i', -i, s),
  ]),
  'GET grades/student-summary/': (_) => FakeResponse(
    200,
    envelope([
      {
        'group': 'g-1',
        'group_name': longGroup,
        'subject': 'English for Academic Purposes',
        'teacher_name': longName,
        'assignment_avg': 92.5,
        'exam_avg': 88,
        'attendance_pct': 100,
        'final_grade': 91.4,
        'trend': 'up',
      },
      {'group': 'g-2', 'group_name': 'Matematika', 'subject': 'Algebra', 'teacher_name': longName},
    ]),
  ),
  'GET finance/invoices/': rows([
    for (final (i, s) in ['pending', 'partially_paid', 'paid', 'overdue', 'cancelled', 'refunded'].indexed)
      _invoice('$i', s, s == 'paid' ? 12450000 : 450000),
  ]),
  'GET students/sp-1/': (_) => FakeResponse(
    200,
    envelope({
      'user_full_name': longName,
      'user_login_id': 'EDU100038',
      'user_phone': '+998901234567',
      'student_code': 'ST-2026-00017',
      'branch_name': 'Toshkent shahri, Chilonzor tumani bosh filiali',
      'enrollment_date': '2026-09-01',
    }),
  ),
};

Map<String, dynamic> _group(String id, String status) => {
  'id': id,
  'organization': 'org-1',
  'name': longGroup,
  'course_name': 'English for Academic Purposes',
  'teacher_name': longName,
  'status': status,
  'days_of_week': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  'start_time': '14:00:00',
  'end_time': '15:30:00',
  'room': '204-xona, 2-qavat',
  'enrolled_count': 18,
  'start_date': '2026-09-01',
  'end_date': null,
};

Map<String, FakeHandler> teacherApi() => {
  'GET groups/': rows([_group('g-1', 'active'), _group('g-2', 'forming'), _group('g-3', 'completed')]),
  'GET groups/members/': rows([
    _member('sp-1', longName),
    _member('sp-2', 'Sardor Aliyev'),
    _member('sp-3', 'Malika Yusupova'),
  ]),
  'GET schedule/lessons/': rows([_lesson('l-1', 0, 'scheduled'), _lesson('l-2', 1, 'cancelled')]),
  'GET attendance/': rows([]),
  'GET attendance/statuses/': (_) => FakeResponse(
    200,
    envelope([
      for (final s in ['present', 'absent', 'late', 'excused', 'early_leave', 'sick']) {'value': s, 'label': s},
    ]),
  ),
  'GET homework/assignments/': rows([_assignment('a-1', -1), _assignment('a-2', -9, status: 'closed')]),
  'GET homework/submissions/': rows([submissionJson('s-1', 'a-1'), submissionJson('s-2', 'a-2', score: 92)]),
  'GET teachers/salaries/': rows([
    for (final (i, t) in ['fixed', 'hourly', 'per_lesson', 'per_student', 'percentage'].indexed)
      {
        'id': 'sal-$i',
        'salary_type': t,
        'amount': '14500000.00',
        'percentage_value': t == 'percentage' ? '35.00' : null,
        'effective_from': '2026-0${i + 1}-01',
        'effective_to': i == 0 ? null : '2026-0${i + 2}-01',
        'is_active': i == 0,
        'notes': 'Sinov muddatidan keyin qayta ko‘rib chiqiladi',
      },
  ]),
};

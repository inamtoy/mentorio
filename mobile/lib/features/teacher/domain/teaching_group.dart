import '../../schedule/domain/lesson.dart';

/// A group the teacher teaches (backend groups/serializers.py::GroupSerializer).
class TeachingGroup {
  const TeachingGroup({
    required this.id,
    required this.organization,
    required this.name,
    required this.courseName,
    required this.teacherName,
    required this.status,
    required this.daysOfWeek,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.enrolledCount,
    required this.startDate,
    required this.endDate,
  });

  factory TeachingGroup.fromJson(Map<String, dynamic> j) => TeachingGroup(
    id: j['id'] as String,
    organization: j['organization'] as String? ?? '',
    name: j['name'] as String? ?? '',
    courseName: j['course_name'] as String? ?? '',
    teacherName: j['teacher_name'] as String? ?? '',
    status: j['status'] as String? ?? '',
    daysOfWeek: [for (final d in j['days_of_week'] as List? ?? const []) d.toString()],
    startTime: j['start_time'] as String?,
    endTime: j['end_time'] as String?,
    room: (j['room'] as String?)?.trim().isEmpty ?? true ? null : (j['room'] as String).trim(),
    enrolledCount: (j['enrolled_count'] as num?)?.toInt() ?? 0,
    startDate: j['start_date'] as String?,
    endDate: j['end_date'] as String?,
  );

  final String id;
  final String organization;
  final String name;
  final String courseName;
  final String teacherName;

  /// forming | active | completed | cancelled | archived
  final String status;

  /// "Mon" … "Sun", the group's regular weekly days.
  final List<String> daysOfWeek;

  /// `HH:mm:ss`, null when the group has no regular time yet.
  final String? startTime;
  final String? endTime;
  final String? room;
  final int enrolledCount;
  final String? startDate;
  final String? endDate;

  /// Groups that still hold classes.
  bool get isRunning => status == 'active' || status == 'forming';

  /// Whether the regular weekly timetable puts a class on [dateIso].
  bool meetsOn(String dateIso) {
    if (!isRunning || startTime == null || endTime == null) return false;
    if (startDate != null && dateIso.compareTo(startDate!) < 0) return false;
    if (endDate != null && dateIso.compareTo(endDate!) > 0) return false;
    return daysOfWeek.contains(dayCode(dateIso));
  }
}

const _dayCodes = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// `yyyy-MM-dd` → "Mon" … "Sun" (the backend's DAY_CHOICES).
String dayCode(String dateIso) => _dayCodes[DateTime.parse(dateIso).weekday - 1];

/// The teacher's classes on the days in [dates]: every dated lesson of
/// their groups, plus each group's regular weekly class on days with no
/// lesson row for it. Centers that keep only a weekly timetable (no dated
/// lessons) still get a schedule this way — the web Teacher home reads the
/// same `days_of_week`. A cancelled lesson row hides that day's regular
/// class, so a cancellation is never papered over.
List<Lesson> teachingSessions({
  required Iterable<String> dates,
  required List<Lesson> lessons,
  required List<TeachingGroup> groups,
}) {
  final groupIds = {for (final g in groups) g.id};
  final dateSet = dates.toSet();
  final dated = lessons.where((l) => groupIds.contains(l.group) && dateSet.contains(l.date)).toList();
  final covered = {for (final l in dated) '${l.group} ${l.date}'};
  final regular = [
    for (final date in dateSet)
      for (final g in groups)
        if (g.meetsOn(date) && !covered.contains('${g.id} $date'))
          Lesson(
            id: 'regular:${g.id}:$date',
            group: g.id,
            groupName: g.name,
            courseName: g.courseName,
            teacherName: g.teacherName,
            date: date,
            startTime: g.startTime!,
            endTime: g.endTime!,
            room: g.room,
            topic: null,
            status: LessonStatus.scheduled,
          ),
  ];
  return [...dated, ...regular]..sort((a, b) => a.startKey.compareTo(b.startKey));
}

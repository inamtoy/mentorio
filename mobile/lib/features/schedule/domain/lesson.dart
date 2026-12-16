/// One scheduled class (backend schedule/serializers.py::LessonSerializer).
/// [date] is `yyyy-MM-dd`, times `HH:mm:ss`, both Tashkent wall time.
class Lesson {
  const Lesson({
    required this.id,
    required this.group,
    required this.groupName,
    required this.courseName,
    required this.teacherName,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.topic,
    required this.status,
  });

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
    id: j['id'] as String,
    group: j['group'] as String,
    groupName: j['group_name'] as String? ?? '',
    courseName: j['course_name'] as String?,
    teacherName: j['teacher_name'] as String? ?? '',
    date: j['date'] as String,
    startTime: j['start_time'] as String,
    endTime: j['end_time'] as String,
    room: (j['room'] as String?)?.trim().isEmpty ?? true ? null : (j['room'] as String).trim(),
    topic: (j['topic'] as String?)?.trim().isEmpty ?? true ? null : (j['topic'] as String).trim(),
    status: LessonStatus.fromApi(j['status'] as String?),
  );

  final String id;
  final String group;
  final String groupName;
  final String? courseName;
  final String teacherName;
  final String date;
  final String startTime;
  final String endTime;
  final String? room;
  final String? topic;
  final LessonStatus status;

  /// Course name when the group has one, else the group name.
  String get title => (courseName?.isNotEmpty ?? false) ? courseName! : groupName;

  /// `date startTime` — sorts chronologically as a string.
  String get startKey => '$date $startTime';
}

enum LessonStatus {
  scheduled,
  completed,
  cancelled;

  static LessonStatus fromApi(String? value) => switch (value) {
    'completed' => completed,
    'cancelled' => cancelled,
    _ => scheduled,
  };
}

/// The first lesson that hasn't ended yet, at [nowIso] = `yyyy-MM-dd HH:mm:ss`
/// Tashkent time. Cancelled lessons are skipped.
Lesson? nextLesson(Iterable<Lesson> lessons, String nowIso) {
  final upcoming =
      lessons
          .where((l) => l.status != LessonStatus.cancelled && '${l.date} ${l.endTime}'.compareTo(nowIso) > 0)
          .toList()
        ..sort((a, b) => a.startKey.compareTo(b.startKey));
  return upcoming.isEmpty ? null : upcoming.first;
}

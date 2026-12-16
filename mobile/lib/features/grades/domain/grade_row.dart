/// The student's standing in one group, computed live by the backend
/// (grades/views.py::StudentGradeSummaryView). Percentages, or null when
/// there is nothing graded yet.
class GradeRow {
  const GradeRow({
    required this.group,
    required this.groupName,
    required this.subject,
    required this.teacherName,
    required this.assignmentAvg,
    required this.examAvg,
    required this.attendancePct,
    required this.finalGrade,
    required this.trend,
  });

  factory GradeRow.fromJson(Map<String, dynamic> j) => GradeRow(
    group: j['group'] as String,
    groupName: j['group_name'] as String? ?? '',
    subject: j['subject'] as String? ?? '',
    teacherName: j['teacher_name'] as String? ?? '',
    assignmentAvg: (j['assignment_avg'] as num?)?.toDouble(),
    examAvg: (j['exam_avg'] as num?)?.toDouble(),
    attendancePct: (j['attendance_pct'] as num?)?.toDouble(),
    finalGrade: (j['final_grade'] as num?)?.toDouble(),
    trend: j['trend'] as String?,
  );

  final String group;
  final String groupName;
  final String subject;
  final String teacherName;
  final double? assignmentAvg;
  final double? examAvg;
  final double? attendancePct;
  final double? finalGrade;

  /// up | down | stable, or null until two graded events exist.
  final String? trend;
}

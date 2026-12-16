/// One day's mark for one student (backend attendance/serializers.py).
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.group,
    required this.groupName,
    required this.courseName,
    required this.date,
    required this.status,
    required this.notes,
    this.studentProfile = '',
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> j) => AttendanceRecord(
    id: j['id'] as String,
    studentProfile: j['student_profile'] as String? ?? '',
    group: j['group'] as String,
    groupName: j['group_name'] as String? ?? '',
    courseName: j['course_name'] as String? ?? '',
    date: j['date'] as String,
    status: j['status'] as String? ?? '',
    notes: (j['notes'] as String?)?.trim().isEmpty ?? true ? null : (j['notes'] as String).trim(),
  );

  final String id;
  final String studentProfile;
  final String group;
  final String groupName;
  final String courseName;

  /// `yyyy-MM-dd`
  final String date;

  /// present | absent | late | excused | early_leave | sick
  final String status;
  final String? notes;
}

/// Share of days marked "present", as a whole percent; null with no records.
/// Same rule as the web portal and backend grades: every other status
/// counts as not present.
int? presentPercent({required int present, required int total}) => total == 0 ? null : (present * 100 / total).round();

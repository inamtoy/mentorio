/// The student's own record (backend student/serializers.py::
/// StudentProfileSerializer) — only the fields the app shows.
class StudentProfile {
  const StudentProfile({
    required this.fullName,
    required this.loginId,
    required this.phone,
    required this.studentCode,
    required this.branchName,
    required this.enrollmentDate,
  });

  factory StudentProfile.fromJson(Map<String, dynamic> j) {
    String? text(String key) {
      final v = (j[key] as String?)?.trim();
      return (v == null || v.isEmpty) ? null : v;
    }

    return StudentProfile(
      fullName: text('user_full_name') ?? '',
      loginId: text('user_login_id') ?? '',
      phone: text('user_phone'),
      studentCode: text('student_code'),
      branchName: text('branch_name'),
      enrollmentDate: text('enrollment_date'),
    );
  }

  final String fullName;
  final String loginId;
  final String? phone;
  final String? studentCode;
  final String? branchName;

  /// `yyyy-MM-dd`
  final String? enrollmentDate;
}

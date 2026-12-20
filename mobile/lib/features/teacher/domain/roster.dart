/// A student in one of the teacher's groups
/// (backend groups/serializers.py::GroupMemberSerializer).
class RosterMember {
  const RosterMember({
    required this.studentProfile,
    required this.name,
    required this.loginId,
    required this.phone,
    required this.status,
  });

  factory RosterMember.fromJson(Map<String, dynamic> j) => RosterMember(
    studentProfile: j['student_profile'] as String,
    name: (j['student_name'] as String?)?.trim().isNotEmpty ?? false
        ? (j['student_name'] as String).trim()
        : (j['student_login_id'] as String? ?? ''),
    loginId: j['student_login_id'] as String? ?? '',
    phone: (j['student_phone'] as String?)?.trim().isEmpty ?? true ? null : j['student_phone'] as String,
    status: j['status'] as String? ?? '',
  );

  final String studentProfile;
  final String name;
  final String loginId;
  final String? phone;

  /// active | completed | dropped | transferred | suspended
  final String status;

  bool get isActive => status == 'active';
}

/// Active members, by name, each student once.
List<RosterMember> activeRoster(Iterable<RosterMember> members) {
  final seen = <String>{};
  return [
    for (final m in members)
      if (m.isActive && seen.add(m.studentProfile)) m,
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

/// One value of the attendance status list (`attendance/statuses/`):
/// the app shows its own uz/ru word for known values and the server's
/// label for anything new.
class AttendanceStatusOption {
  const AttendanceStatusOption(this.value, this.label);

  factory AttendanceStatusOption.fromJson(Map<String, dynamic> j) =>
      AttendanceStatusOption(j['value'] as String, j['label'] as String? ?? j['value'] as String);

  final String value;
  final String label;
}

/// A teacher's salary terms (backend teacher/serializers.py::TeacherSalarySerializer).
/// View only — a teacher can never change these.
class SalaryRate {
  const SalaryRate({
    required this.id,
    required this.type,
    required this.amount,
    required this.percentage,
    required this.effectiveFrom,
    required this.effectiveTo,
    required this.isActive,
    required this.notes,
  });

  factory SalaryRate.fromJson(Map<String, dynamic> j) => SalaryRate(
    id: j['id'] as String,
    type: j['salary_type'] as String? ?? '',
    amount: _num(j['amount']),
    percentage: j['percentage_value'] == null ? null : _num(j['percentage_value']),
    effectiveFrom: j['effective_from'] as String? ?? '',
    effectiveTo: j['effective_to'] as String?,
    isActive: j['is_active'] as bool? ?? false,
    notes: (j['notes'] as String?)?.trim().isEmpty ?? true ? null : (j['notes'] as String).trim(),
  );

  final String id;

  /// fixed | hourly | per_lesson | per_student | percentage
  final String type;
  final num amount;
  final num? percentage;
  final String effectiveFrom;
  final String? effectiveTo;
  final bool isActive;
  final String? notes;
}

num _num(Object? v) => switch (v) {
  num n => n,
  String s => num.tryParse(s) ?? 0,
  _ => 0,
};

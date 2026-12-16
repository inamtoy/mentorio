/// Roles this app serves. Everyone else gets the "use the website" screen.
enum AppRole {
  student,
  teacher,
  other;

  static AppRole fromSlug(String? slug) => switch (slug) {
        'student' => AppRole.student,
        'teacher' => AppRole.teacher,
        _ => AppRole.other,
      };
}

class AuthTokens {
  const AuthTokens({required this.access, required this.refresh});

  final String access;
  final String refresh;

  factory AuthTokens.fromJson(Map<String, dynamic> json) =>
      AuthTokens(access: json['access'] as String, refresh: json['refresh'] as String);

  Map<String, dynamic> toJson() => {'access': access, 'refresh': refresh};
}

/// The signed-in user as `auth/mobile/login/` returns it.
class SessionUser {
  const SessionUser({
    required this.id,
    required this.loginId,
    required this.fullName,
    required this.organizationId,
    required this.roleSlug,
    required this.language,
    required this.mustChangePassword,
    this.studentProfileId,
    this.teacherProfileId,
  });

  final String id;
  final String loginId;
  final String fullName;
  final String organizationId;
  final String? roleSlug;
  final String language;
  final bool mustChangePassword;
  final String? studentProfileId;
  final String? teacherProfileId;

  AppRole get role => AppRole.fromSlug(roleSlug);

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  SessionUser copyWith({bool? mustChangePassword, String? language, String? roleSlug}) => SessionUser(
        id: id,
        loginId: loginId,
        fullName: fullName,
        organizationId: organizationId,
        roleSlug: roleSlug ?? this.roleSlug,
        language: language ?? this.language,
        mustChangePassword: mustChangePassword ?? this.mustChangePassword,
        studentProfileId: studentProfileId,
        teacherProfileId: teacherProfileId,
      );

  factory SessionUser.fromJson(Map<String, dynamic> json) => SessionUser(
        id: json['id'] as String,
        loginId: json['login_id'] as String? ?? '',
        fullName: json['full_name'] as String? ?? '',
        organizationId: json['organization_id'] as String? ?? '',
        roleSlug: json['role'] as String?,
        language: json['language'] as String? ?? 'uz',
        mustChangePassword: json['must_change_password'] as bool? ?? false,
        studentProfileId: json['student_profile_id'] as String?,
        teacherProfileId: json['teacher_profile_id'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'login_id': loginId,
        'full_name': fullName,
        'organization_id': organizationId,
        'role': roleSlug,
        'language': language,
        'must_change_password': mustChangePassword,
        'student_profile_id': studentProfileId,
        'teacher_profile_id': teacherProfileId,
      };
}

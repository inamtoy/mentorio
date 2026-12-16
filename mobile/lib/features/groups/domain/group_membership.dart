/// The caller's place in a group (backend groups/serializers.py::
/// GroupMemberSerializer). A student sees only their own memberships.
class GroupMembership {
  const GroupMembership({
    required this.id,
    required this.group,
    required this.groupName,
    required this.courseName,
    required this.status,
    required this.joinedAt,
  });

  factory GroupMembership.fromJson(Map<String, dynamic> j) => GroupMembership(
    id: j['id'] as String,
    group: j['group'] as String,
    groupName: j['group_name'] as String? ?? '',
    courseName: j['course_name'] as String? ?? '',
    status: j['status'] as String? ?? 'active',
    joinedAt: DateTime.tryParse(j['created_at'] as String? ?? ''),
  );

  final String id;
  final String group;
  final String groupName;
  final String courseName;

  /// active | completed | dropped | transferred | suspended
  final String status;
  final DateTime? joinedAt;

  bool get isActive => status == 'active';
}

/// Groups the student currently studies in.
Set<String> activeGroupIds(Iterable<GroupMembership> memberships) => {
  for (final m in memberships)
    if (m.isActive) m.group,
};

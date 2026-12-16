/// A file on an assignment or a submission (backend homework/attachments.py).
class Attachment {
  const Attachment({required this.id, required this.name, required this.mimeType, required this.sizeBytes});

  factory Attachment.fromJson(Map<String, dynamic> j) => Attachment(
    id: j['id'] as String,
    name: j['original_name'] as String? ?? 'file',
    mimeType: j['mime_type'] as String? ?? '',
    sizeBytes: j['size_bytes'] as int? ?? 0,
  );

  final String id;
  final String name;
  final String mimeType;
  final int sizeBytes;
}

/// Upload limits — mirror backend foundation/file_storage.py (the server
/// re-checks every one of them).
abstract final class AttachmentRules {
  static const extensions = ['jpg', 'jpeg', 'png', 'heic', 'heif', 'pdf', 'doc', 'docx'];
  static const maxBytes = 10 * 1024 * 1024;
  static const maxCount = 5;
}

List<Attachment> _attachments(Object? json) =>
    (json as List? ?? const []).map((e) => Attachment.fromJson(e as Map<String, dynamic>)).toList();

String? _text(Object? v) {
  final s = (v as String?)?.trim();
  return (s == null || s.isEmpty) ? null : s;
}

class Assignment {
  const Assignment({
    required this.id,
    required this.organization,
    required this.group,
    required this.groupName,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.maxScore,
    required this.isActive,
    required this.attachments,
    required this.createdAt,
  });

  factory Assignment.fromJson(Map<String, dynamic> j) => Assignment(
    id: j['id'] as String,
    organization: j['organization'] as String? ?? '',
    group: j['group'] as String,
    groupName: j['group_name'] as String? ?? '',
    title: j['title'] as String? ?? '',
    description: _text(j['description']),
    dueDate: j['due_date'] as String,
    maxScore: j['max_score'] as int? ?? 100,
    isActive: (j['status'] as String? ?? 'active') == 'active',
    attachments: _attachments(j['attachments']),
    createdAt: DateTime.tryParse(j['created_at'] as String? ?? ''),
  );

  final String id;
  final String organization;
  final String group;
  final String groupName;
  final String title;
  final String? description;

  /// `yyyy-MM-dd`
  final String dueDate;
  final int maxScore;

  /// false once the teacher closed it.
  final bool isActive;
  final List<Attachment> attachments;
  final DateTime? createdAt;
}

class Submission {
  const Submission({
    required this.id,
    required this.assignment,
    required this.content,
    required this.submittedAt,
    required this.score,
    required this.feedback,
    required this.gradedAt,
    required this.isLate,
    required this.attachments,
    this.studentProfile = '',
    this.studentName = '',
  });

  factory Submission.fromJson(Map<String, dynamic> j) => Submission(
    id: j['id'] as String,
    assignment: j['assignment'] as String,
    studentProfile: j['student_profile'] as String? ?? '',
    studentName: j['student_name'] as String? ?? '',
    content: _text(j['content']),
    submittedAt: DateTime.tryParse(j['submitted_at'] as String? ?? ''),
    score: j['score'] as int?,
    feedback: _text(j['feedback']),
    gradedAt: DateTime.tryParse(j['graded_at'] as String? ?? ''),
    isLate: j['is_late'] as bool? ?? false,
    attachments: _attachments(j['attachments']),
  );

  final String id;
  final String assignment;
  final String? content;
  final DateTime? submittedAt;
  final int? score;
  final String? feedback;
  final DateTime? gradedAt;
  final bool isLate;
  final List<Attachment> attachments;

  /// Who handed it in — what a teacher's list shows.
  final String studentProfile;
  final String studentName;

  bool get isGraded => score != null;
}

/// The three tabs of the student's homework list.
enum HomeworkStatus { fresh, submitted, graded }

/// An assignment with the student's own submission, if any.
class HomeworkItem {
  const HomeworkItem(this.assignment, this.submission);
  final Assignment assignment;
  final Submission? submission;

  HomeworkStatus get status => switch (submission) {
    null => HomeworkStatus.fresh,
    final s when s.isGraded => HomeworkStatus.graded,
    _ => HomeworkStatus.submitted,
  };

  /// Not handed in and past its due date (same rule as the web portal).
  bool isOverdue(String todayIso) => submission == null && assignment.dueDate.compareTo(todayIso) < 0;

  /// The student may still hand in or change their work: never once graded
  /// (the API refuses), and not on a closed assignment.
  bool get canEdit => assignment.isActive && !(submission?.isGraded ?? false);
}

/// Assignments of the student's active groups joined with their own
/// submissions. New work first by due date; handed-in work newest first.
List<HomeworkItem> buildHomework({
  required Iterable<Assignment> assignments,
  required Iterable<Submission> submissions,
  required Set<String> groupIds,
}) {
  final byAssignment = {for (final s in submissions) s.assignment: s};
  final items = [
    for (final a in assignments)
      if (groupIds.contains(a.group) || byAssignment.containsKey(a.id)) HomeworkItem(a, byAssignment[a.id]),
  ];
  items.sort((a, b) {
    if (a.status == HomeworkStatus.fresh && b.status == HomeworkStatus.fresh) {
      return a.assignment.dueDate.compareTo(b.assignment.dueDate);
    }
    return b.assignment.dueDate.compareTo(a.assignment.dueDate);
  });
  return items;
}

/// Not-yet-submitted active work due by [untilIso] (overdue included),
/// soonest first — the Home screen's "due soon" list.
List<HomeworkItem> dueSoon(List<HomeworkItem> items, String untilIso) =>
    items
        .where(
          (i) =>
              i.status == HomeworkStatus.fresh &&
              i.assignment.isActive &&
              i.assignment.dueDate.compareTo(untilIso) <= 0,
        )
        .toList()
      ..sort((a, b) => a.assignment.dueDate.compareTo(b.assignment.dueDate));

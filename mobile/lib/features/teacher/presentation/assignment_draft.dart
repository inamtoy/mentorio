import 'package:flutter/foundation.dart';

import '../../homework/domain/homework.dart';
import '../../homework/presentation/draft_files.dart';
import '../data/teacher_repository.dart';
import '../../homework/data/homework_repository.dart';

enum AssignmentProblem { noGroup, noTitle, noDueDate, badMaxScore }

/// A new assignment being written. Like the student's answer: a failed
/// send keeps everything, and files already uploaded aren't sent twice.
class AssignmentDraft extends ChangeNotifier with DraftFiles {
  AssignmentDraft({required TeacherRepository teacher, required HomeworkRepository files, this.group})
    : _teacher = teacher,
      _files = files;

  final TeacherRepository _teacher;
  final HomeworkRepository _files;

  static const maxScoreLimit = 1000;

  String? group;
  String title = '';
  String description = '';

  /// `yyyy-MM-dd`
  String? dueDate;
  String maxScore = '100';

  bool sending = false;
  Object? error;

  bool get isDirty => title.trim().isNotEmpty || description.trim().isNotEmpty || files.isNotEmpty;

  void update(void Function(AssignmentDraft d) edit) {
    edit(this);
    notifyListeners();
  }

  int? get maxScoreValue {
    final v = int.tryParse(maxScore.trim());
    return v == null || v < 1 || v > maxScoreLimit ? null : v;
  }

  Set<AssignmentProblem> validate() => {
    if (group == null) AssignmentProblem.noGroup,
    if (title.trim().isEmpty) AssignmentProblem.noTitle,
    if (dueDate == null) AssignmentProblem.noDueDate,
    if (maxScoreValue == null) AssignmentProblem.badMaxScore,
  };

  /// Uploads pending files, then creates the assignment. Returns it, or
  /// null on failure ([error] says why).
  Future<Assignment?> send({required String organization}) async {
    if (sending || validate().isNotEmpty) return null;
    sending = true;
    error = null;
    notifyListeners();
    try {
      await uploadPending(_files);
      return await _teacher.createAssignment(
        organization: organization,
        group: group!,
        title: title,
        description: description,
        dueDate: dueDate!,
        maxScore: maxScoreValue!,
        attachmentIds: uploadedIds(),
      );
    } on Object catch (e) {
      error = e;
      return null;
    } finally {
      sending = false;
      notifyListeners();
    }
  }
}

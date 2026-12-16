import 'package:flutter/foundation.dart';

import '../data/homework_repository.dart';
import '../domain/homework.dart';
import 'draft_files.dart';

export 'draft_files.dart' show DraftFile, FileRejection, RejectedFile;

enum DraftProblem { empty }

/// The student's answer being written: text plus files. Nothing typed or
/// attached is lost on a failed send, and files already uploaded are not
/// sent twice (see [DraftFiles]).
class SubmissionDraft extends ChangeNotifier with DraftFiles {
  SubmissionDraft({
    required HomeworkRepository repository,
    required this.organization,
    required this.assignmentId,
    this.existing,
  }) : _repo = repository,
       text = existing?.content ?? '',
       _initialText = existing?.content ?? '',
       _initialIds = [for (final a in existing?.attachments ?? const <Attachment>[]) a.id] {
    files.addAll([for (final a in existing?.attachments ?? const <Attachment>[]) DraftFile.uploaded(a)]);
  }

  final HomeworkRepository _repo;
  final String organization;
  final String assignmentId;
  final Submission? existing;
  final String _initialText;
  final List<String> _initialIds;

  String text;
  bool sending = false;
  Object? error;

  bool get isDirty =>
      text.trim() != _initialText.trim() || !listEquals(uploadedIds(), _initialIds) || files.any((f) => !f.isUploaded);

  void setText(String value) {
    text = value;
    notifyListeners();
  }

  DraftProblem? validate() => (text.trim().isEmpty && files.isEmpty) ? DraftProblem.empty : null;

  /// Uploads pending files, then creates or updates the submission.
  /// Returns the saved submission, or null on failure ([error] says why).
  Future<Submission?> send() async {
    if (sending || validate() != null) return null;
    sending = true;
    error = null;
    notifyListeners();
    try {
      await uploadPending(_repo);
      final ids = uploadedIds();
      return existing == null
          ? await _repo.submit(organization: organization, assignment: assignmentId, content: text, attachmentIds: ids)
          : await _repo.updateSubmission(existing!.id, content: text, attachmentIds: ids);
    } on Object catch (e) {
      error = e;
      return null;
    } finally {
      sending = false;
      notifyListeners();
    }
  }
}

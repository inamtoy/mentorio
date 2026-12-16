import 'package:flutter/foundation.dart';

import '../data/homework_repository.dart';
import '../domain/homework.dart';

/// A file in the draft: already on the server ([uploaded]), or picked on the
/// phone and still to upload ([read] gives its bytes).
class DraftFile {
  DraftFile.uploaded(Attachment this.uploaded) : name = uploaded.name, size = uploaded.sizeBytes, read = null;

  DraftFile.local({required this.name, required this.size, required Future<List<int>> Function() this.read})
    : uploaded = null;

  final String name;
  final int size;
  final Future<List<int>> Function()? read;
  Attachment? uploaded;

  /// 0..1 while uploading, null otherwise.
  double? progress;
  Object? error;

  bool get isUploaded => uploaded != null;
}

enum FileRejection { badType, tooBig, tooMany }

class RejectedFile {
  const RejectedFile(this.name, this.reason);
  final String name;
  final FileRejection reason;
}

enum DraftProblem { empty }

/// The student's answer being written: text plus files. Uploads each file
/// once — after a failure, sending again skips files already uploaded, so
/// nothing typed or attached is lost.
class SubmissionDraft extends ChangeNotifier {
  SubmissionDraft({
    required HomeworkRepository repository,
    required this.organization,
    required this.assignmentId,
    this.existing,
  }) : _repo = repository,
       text = existing?.content ?? '',
       files = [for (final a in existing?.attachments ?? const <Attachment>[]) DraftFile.uploaded(a)],
       _initialText = existing?.content ?? '',
       _initialIds = [for (final a in existing?.attachments ?? const <Attachment>[]) a.id];

  final HomeworkRepository _repo;
  final String organization;
  final String assignmentId;
  final Submission? existing;
  final String _initialText;
  final List<String> _initialIds;

  String text;
  final List<DraftFile> files;
  bool sending = false;
  Object? error;

  bool get isDirty => text.trim() != _initialText.trim() || !listEquals(_ids(), _initialIds);

  List<String> _ids() => [
    for (final f in files)
      if (f.uploaded != null) f.uploaded!.id,
  ];

  void setText(String value) {
    text = value;
    notifyListeners();
  }

  /// Adds picked files that pass the server's rules; returns the rest.
  List<RejectedFile> addFiles(Iterable<DraftFile> picked) {
    final rejected = <RejectedFile>[];
    for (final f in picked) {
      final ext = f.name.contains('.') ? f.name.split('.').last.toLowerCase() : '';
      if (!AttachmentRules.extensions.contains(ext)) {
        rejected.add(RejectedFile(f.name, FileRejection.badType));
      } else if (f.size > AttachmentRules.maxBytes) {
        rejected.add(RejectedFile(f.name, FileRejection.tooBig));
      } else if (files.length >= AttachmentRules.maxCount) {
        rejected.add(RejectedFile(f.name, FileRejection.tooMany));
      } else {
        files.add(f);
      }
    }
    notifyListeners();
    return rejected;
  }

  void removeFile(DraftFile file) {
    files.remove(file);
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
      for (final f in files.where((f) => !f.isUploaded).toList()) {
        f
          ..error = null
          ..progress = 0;
        notifyListeners();
        try {
          final bytes = await f.read!();
          f.uploaded = await _repo.uploadAttachment(
            bytes,
            f.name,
            onProgress: (p) {
              f.progress = p;
              notifyListeners();
            },
          );
        } on Object catch (e) {
          f.error = e;
          rethrow;
        } finally {
          f.progress = null;
        }
      }
      final ids = _ids();
      final saved = existing == null
          ? await _repo.submit(organization: organization, assignment: assignmentId, content: text, attachmentIds: ids)
          : await _repo.updateSubmission(existing!.id, content: text, attachmentIds: ids);
      return saved;
    } on Object catch (e) {
      error = e;
      return null;
    } finally {
      sending = false;
      notifyListeners();
    }
  }
}

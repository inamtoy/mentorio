import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../data/homework_repository.dart';
import '../domain/homework.dart';
import 'attachment_tile.dart';

/// A file in a draft: already on the server ([uploaded]), or picked on the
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

/// Files attached to something being written (a student's answer, a
/// teacher's new assignment). Checks picks against the server's rules and
/// uploads each file once: after a failure, uploading again skips files
/// already on the server.
mixin DraftFiles on ChangeNotifier {
  final List<DraftFile> files = [];

  List<String> uploadedIds() => [
    for (final f in files)
      if (f.uploaded != null) f.uploaded!.id,
  ];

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

  /// Uploads every file not yet on the server; throws on the first failure
  /// (that file keeps its error, the others keep their upload).
  @protected
  Future<void> uploadPending(HomeworkRepository repo) async {
    for (final f in files.where((f) => !f.isUploaded).toList()) {
      f
        ..error = null
        ..progress = 0;
      notifyListeners();
      try {
        final bytes = await f.read!();
        f.uploaded = await repo.uploadAttachment(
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
  }
}

/// "Files (n/5)" header, the rules line, the picked files with upload
/// progress, and the add button that opens the system picker.
class DraftFilesSection extends StatelessWidget {
  const DraftFilesSection({super.key, required this.draft, required this.busy});
  final DraftFiles draft;
  final bool busy;

  Future<void> _pick(BuildContext context) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: AttachmentRules.extensions);
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l.filePickFailed)));
      return;
    }
    if (picked.isEmpty) return;
    final candidates = <DraftFile>[
      for (final f in picked) DraftFile.local(name: f.name, size: await f.xFile.length(), read: f.xFile.readAsBytes),
    ];
    final rejected = draft.addFiles(candidates);
    if (rejected.isNotEmpty) {
      final r = rejected.first;
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (r.reason) {
            FileRejection.badType => l.fileBadType(r.name),
            FileRejection.tooBig => l.fileTooBig(r.name),
            FileRejection.tooMany => l.fileTooMany(AttachmentRules.maxCount),
          }),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(l.hwFiles(draft.files.length, AttachmentRules.maxCount), style: context.text.titleSmall),
            ),
            TextButton.icon(
              onPressed: busy || draft.files.length >= AttachmentRules.maxCount ? null : () => _pick(context),
              icon: const Icon(Icons.attach_file_rounded),
              label: Text(l.fileAdd),
            ),
          ],
        ),
        Text(l.fileRules, style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
        const SizedBox(height: Space.sm),
        for (final f in draft.files)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: _DraftFileRow(file: f, onRemove: busy ? null : () => draft.removeFile(f)),
          ),
      ],
    );
  }
}

class _DraftFileRow extends StatelessWidget {
  const _DraftFileRow({required this.file, required this.onRemove});
  final DraftFile file;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (file.uploaded != null) return AttachmentTile(attachment: file.uploaded!, onRemove: onRemove);
    final progress = file.progress;
    return FileRow(
      icon: attachmentIcon(file.name),
      name: file.name,
      error: file.error != null,
      detail: file.error != null
          ? l.fileUploadFailed
          : progress != null
          ? l.fileUploading((progress * 100).round())
          : '${formatBytes(file.size)} · ${l.fileNotUploaded}',
      trailing: progress != null
          ? SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5, value: progress == 0 ? null : progress),
            )
          : IconButton(tooltip: l.fileRemove, icon: const Icon(Icons.close_rounded), onPressed: onRemove),
    );
  }
}

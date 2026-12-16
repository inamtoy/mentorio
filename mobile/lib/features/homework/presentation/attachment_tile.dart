import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';

import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../data/homework_repository.dart';
import '../domain/homework.dart';

IconData attachmentIcon(String name) {
  final ext = name.split('.').last.toLowerCase();
  return switch (ext) {
    'jpg' || 'jpeg' || 'png' || 'heic' || 'heif' => Icons.image_outlined,
    'pdf' => Icons.picture_as_pdf_outlined,
    'doc' || 'docx' => Icons.description_outlined,
    _ => Icons.insert_drive_file_outlined,
  };
}

/// 1.2 MB / 340 KB
String formatBytes(int bytes) {
  if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  return '${(bytes / 1024).ceil()} KB';
}

/// A server file: tap downloads (once) and opens it in a viewer app.
class AttachmentTile extends ConsumerStatefulWidget {
  const AttachmentTile({super.key, required this.attachment, this.onRemove});
  final Attachment attachment;

  /// Shown as an × button while editing a submission.
  final VoidCallback? onRemove;

  @override
  ConsumerState<AttachmentTile> createState() => _AttachmentTileState();
}

class _AttachmentTileState extends ConsumerState<AttachmentTile> {
  bool _busy = false;

  Future<void> _open() async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final path = await ref.read(homeworkRepositoryProvider).download(widget.attachment);
      final result = await OpenFilex.open(path);
      if (result.type == ResultType.noAppToOpen) {
        messenger.showSnackBar(SnackBar(content: Text(l.fileNoApp)));
      } else if (result.type != ResultType.done) {
        messenger.showSnackBar(SnackBar(content: Text(l.fileOpenFailed)));
      }
    } on Object catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(l, e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final a = widget.attachment;
    return FileRow(
      icon: attachmentIcon(a.name),
      name: a.name,
      detail: formatBytes(a.sizeBytes),
      onTap: _busy ? null : _open,
      semanticsHint: l.fileOpenHint,
      trailing: _busy
          ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
          : widget.onRemove != null
          ? IconButton(tooltip: l.fileRemove, icon: const Icon(Icons.close_rounded), onPressed: widget.onRemove)
          : Icon(Icons.download_rounded, color: context.colors.onSurfaceVariant),
    );
  }
}

/// Layout shared by server files and files picked but not yet uploaded.
class FileRow extends StatelessWidget {
  const FileRow({
    super.key,
    required this.icon,
    required this.name,
    required this.detail,
    this.trailing,
    this.onTap,
    this.semanticsHint,
    this.error = false,
  });

  final IconData icon;
  final String name;
  final String detail;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? semanticsHint;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(Radii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: onTap,
        child: Semantics(
          hint: semanticsHint,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kMinTouchTarget + 8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
              child: Row(
                children: [
                  Icon(icon, color: error ? context.status.danger : colors.primary),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodyLarge),
                        Text(
                          detail,
                          style: context.text.bodySmall?.copyWith(
                            color: error ? context.status.danger : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

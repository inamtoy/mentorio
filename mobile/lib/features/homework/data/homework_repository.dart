import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/api/api_client.dart';
import '../../../core/auth/auth_controller.dart';
import '../domain/homework.dart';

/// Homework writes and file transfer. Reads live in the role's providers.
class HomeworkRepository {
  HomeworkRepository(this._api);
  final ApiClient _api;

  /// Step one of attaching: stores the file unlinked and returns it; its id
  /// then goes into `attachment_ids` when the submission is saved.
  /// Takes bytes, not a path: Android pickers often hand back content URIs
  /// with no file path. Files are capped at 10 MB, so memory is fine.
  Future<Attachment> uploadAttachment(List<int> bytes, String name, {void Function(double)? onProgress}) async {
    final form = FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: name)});
    final data = await _api.upload(
      'homework/attachments/',
      form,
      onProgress: onProgress == null ? null : (sent, total) => total > 0 ? onProgress(sent / total) : null,
    );
    return Attachment.fromJson(data as Map<String, dynamic>);
  }

  /// First hand-in. `student_profile` is set by the server from the token.
  Future<Submission> submit({
    required String organization,
    required String assignment,
    String? content,
    required List<String> attachmentIds,
  }) async {
    final data = await _api.post(
      'homework/submissions/',
      body: {
        'organization': organization,
        'assignment': assignment,
        'content': (content?.trim().isEmpty ?? true) ? null : content!.trim(),
        'attachment_ids': attachmentIds,
      },
    );
    return Submission.fromJson(data as Map<String, dynamic>);
  }

  /// Changes ungraded work (the server refuses once it's graded).
  Future<Submission> updateSubmission(String id, {String? content, required List<String> attachmentIds}) async {
    final data = await _api.patch(
      'homework/submissions/$id/',
      body: {'content': (content?.trim().isEmpty ?? true) ? null : content!.trim(), 'attachment_ids': attachmentIds},
    );
    return Submission.fromJson(data as Map<String, dynamic>);
  }

  /// Downloads into the app's private cache (reused if already there) and
  /// returns the local path, ready to open.
  Future<String> download(Attachment attachment) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/attachments/${attachment.id}');
    final safeName = attachment.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final file = File('${dir.path}/$safeName');
    if (await file.exists() && await file.length() > 0) return file.path;
    await dir.create(recursive: true);
    final partial = File('${file.path}.part');
    await _api.download('homework/attachments/${attachment.id}/download/', partial.path);
    await partial.rename(file.path);
    return file.path;
  }
}

final homeworkRepositoryProvider = Provider<HomeworkRepository>(
  (ref) => HomeworkRepository(ref.watch(apiClientProvider)),
);

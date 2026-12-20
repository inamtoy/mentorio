import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/api/api_client.dart';
import 'package:mentorio/core/auth/session.dart';
import 'package:mentorio/core/auth/token_store.dart';
import 'package:mentorio/features/homework/data/homework_repository.dart';
import 'package:mentorio/features/homework/domain/homework.dart';
import 'package:mentorio/features/homework/presentation/submission_draft.dart';

import '../support/fake_adapter.dart';

Map<String, dynamic> attachmentJson(String id, String name) => {
  'id': id,
  'original_name': name,
  'mime_type': 'application/pdf',
  'size_bytes': 10,
  'created_at': '2026-12-17T10:00:00+05:00',
};

Map<String, dynamic> savedSubmission(List<String> attachmentIds, {String? content}) => {
  'id': 'sub-1',
  'assignment': 'a-1',
  'content': content,
  'submitted_at': '2026-12-17T10:00:00+05:00',
  'score': null,
  'feedback': null,
  'graded_at': null,
  'is_late': false,
  'attachments': [for (final id in attachmentIds) attachmentJson(id, '$id.pdf')],
};

DraftFile local(String name, {int size = 10}) =>
    DraftFile.local(name: name, size: size, read: () async => utf8.encode('bytes of $name'));

void main() {
  late FakeAdapter adapter;
  late int uploads;
  late bool uploadFails;
  late bool submitFails;
  late Map<String, dynamic>? postedBody;

  setUp(() {
    uploads = 0;
    uploadFails = false;
    submitFails = false;
    postedBody = null;
    adapter = FakeAdapter({
      'POST homework/attachments/': (r) {
        if (uploadFails) throw DioException(requestOptions: r, type: DioExceptionType.connectionError);
        uploads++;
        return FakeResponse(201, envelope(attachmentJson('f$uploads', 'file$uploads.pdf')));
      },
      'POST homework/submissions/': (r) {
        if (submitFails) return FakeResponse(500, envelope(null, success: false, message: 'boom'));
        postedBody = r.data as Map<String, dynamic>;
        return FakeResponse(
          201,
          envelope(savedSubmission((postedBody!['attachment_ids'] as List).cast<String>(), content: 'hi')),
        );
      },
      'PATCH homework/submissions/sub-1/': (r) {
        postedBody = r.data as Map<String, dynamic>;
        return FakeResponse(200, envelope(savedSubmission((postedBody!['attachment_ids'] as List).cast<String>())));
      },
    });
  });

  HomeworkRepository repo() => HomeworkRepository(
    ApiClient(
      tokens: MemoryTokenStore(
        tokens: const AuthTokens(access: 'a', refresh: 'r'),
      ),
      onSessionExpired: () {},
      baseUrl: 'https://test/api/v1/',
      adapter: adapter,
    ),
  );

  SubmissionDraft draft({Submission? existing}) =>
      SubmissionDraft(repository: repo(), organization: 'org-1', assignmentId: 'a-1', existing: existing);

  test('empty answer is refused before any request', () async {
    final d = draft();
    expect(d.validate(), DraftProblem.empty);
    expect(await d.send(), isNull);
    expect(adapter.requests, isEmpty);
  });

  test('uploads each file, then submits text with the attachment ids', () async {
    final d = draft()
      ..setText('  hi  ')
      ..addFiles([local('a.pdf'), local('b.jpg')]);

    final saved = await d.send();

    expect(saved, isNotNull);
    expect(uploads, 2);
    expect(postedBody, {
      'organization': 'org-1',
      'assignment': 'a-1',
      'content': 'hi',
      'attachment_ids': ['f1', 'f2'],
    });
    expect(d.error, isNull);
  });

  test('files the server would refuse are rejected when picked', () {
    final d = draft();
    final rejected = d.addFiles([
      local('virus.exe'),
      local('huge.pdf', size: AttachmentRules.maxBytes + 1),
      for (var i = 0; i < 6; i++) local('p$i.png'),
    ]);
    expect(d.files, hasLength(AttachmentRules.maxCount));
    expect(rejected.map((r) => r.reason), [FileRejection.badType, FileRejection.tooBig, FileRejection.tooMany]);
  });

  test('a failed upload keeps the draft; retry skips files already uploaded', () async {
    final d = draft()..addFiles([local('a.pdf')]);
    // First file uploads, then the network drops before the second.
    final first = await d.send();
    expect(first, isNotNull);

    final d2 = draft()
      ..setText('answer')
      ..addFiles([local('a.pdf'), local('b.pdf')]);
    uploadFails = true;
    expect(await d2.send(), isNull);
    expect(d2.error, isNotNull);
    expect(d2.text, 'answer');
    expect(d2.files, hasLength(2));
    expect(d2.files.first.error, isNotNull);

    uploadFails = false;
    final before = uploads;
    expect(await d2.send(), isNotNull);
    expect(uploads - before, 2);
  });

  test('a failed submit keeps uploaded files and does not upload them again', () async {
    final d = draft()
      ..setText('answer')
      ..addFiles([local('a.pdf')]);
    submitFails = true;
    expect(await d.send(), isNull);
    expect(uploads, 1);
    expect(d.files.single.isUploaded, isTrue);

    submitFails = false;
    expect(await d.send(), isNotNull);
    expect(uploads, 1, reason: 'already-uploaded file must not be sent twice');
    expect(postedBody!['attachment_ids'], ['f1']);
  });

  test('editing an ungraded submission PATCHes it, keeping and removing files', () async {
    final existing = Submission.fromJson(savedSubmission(['old1', 'old2'], content: 'v1'));
    final d = draft(existing: existing);
    expect(d.isDirty, isFalse);
    d.removeFile(d.files.first);
    expect(d.isDirty, isTrue);

    expect(await d.send(), isNotNull);
    expect(adapter.count('PATCH homework/submissions/sub-1/'), 1);
    expect(postedBody, {
      'content': 'v1',
      'attachment_ids': ['old2'],
    });
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/cache/cache_store.dart';
import '../../attendance/domain/attendance_record.dart';
import '../../homework/domain/homework.dart';
import '../domain/roll_call.dart';

/// Teacher writes: roll-calls, new assignments, grades. The backend checks
/// that the teacher teaches the group, that attendance is for today, and
/// that a score fits the assignment — the app never relies on its own
/// checks for that.
class TeacherRepository {
  TeacherRepository(this._api, this._cache, this._userId);
  final ApiClient _api;
  final CacheStore _cache;
  final String _userId;

  /// Saves the whole sheet in one transaction (`attendance/bulk/`).
  Future<List<AttendanceRecord>> saveRollCall(RollCall call) async {
    final data = await _api.post('attendance/bulk/', body: call.toBulkJson());
    return [for (final r in data as List) AttendanceRecord.fromJson(r as Map<String, dynamic>)];
  }

  String _draftKey(String group, String date) => '$_userId.rollCallDraft.$group.$date';

  /// Unsaved marks, kept on the phone so a failed save, a crash or a
  /// closed app never loses them.
  Future<Map<String, String>> readRollCallDraft(String group, String date) async {
    final cached = await _cache.read(_draftKey(group, date));
    final value = cached?.value;
    if (value is! Map) return const {};
    return {for (final e in value.entries) e.key.toString(): e.value.toString()};
  }

  Future<void> writeRollCallDraft(String group, String date, Map<String, String>? marks) =>
      _cache.write(_draftKey(group, date), marks);

  Future<Assignment> createAssignment({
    required String organization,
    required String group,
    required String title,
    String? description,
    required String dueDate,
    required int maxScore,
    required List<String> attachmentIds,
  }) async {
    final data = await _api.post(
      'homework/assignments/',
      body: {
        'organization': organization,
        'group': group,
        'title': title.trim(),
        'description': (description?.trim().isEmpty ?? true) ? '' : description!.trim(),
        'due_date': dueDate,
        'max_score': maxScore,
        'status': 'active',
        'attachment_ids': attachmentIds,
      },
    );
    return Assignment.fromJson(data as Map<String, dynamic>);
  }

  /// Sets or changes a grade. The server stamps who graded and when.
  Future<Submission> grade(String submissionId, {required int score, String? feedback}) async {
    final data = await _api.patch(
      'homework/submissions/$submissionId/',
      body: {'score': score, 'feedback': (feedback?.trim().isEmpty ?? true) ? null : feedback!.trim()},
    );
    return Submission.fromJson(data as Map<String, dynamic>);
  }
}

final teacherRepositoryProvider = Provider<TeacherRepository>((ref) {
  final user = ref.watch(currentUserProvider);
  return TeacherRepository(ref.watch(apiClientProvider), ref.watch(cacheStoreProvider), user?.id ?? 'anonymous');
});

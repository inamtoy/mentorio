import 'package:flutter/foundation.dart';

import '../../attendance/domain/attendance_record.dart';
import '../data/teacher_repository.dart';
import '../domain/roll_call.dart';
import '../domain/roster.dart';

/// Holds one roll-call while the teacher marks it. Every change is written
/// to the phone at once, so the marks survive a failed save, a crash or
/// a closed app; a successful save clears that copy.
class RollCallController extends ChangeNotifier {
  RollCallController(this._repo, {required this.group, required this.date});

  final TeacherRepository _repo;
  final String group;
  final String date;

  RollCall? call;
  bool saving = false;
  Object? error;

  /// True after a save in this visit, until the next change.
  bool justSaved = false;

  /// Builds the sheet from the roster and today's saved marks, then lays
  /// any unsaved draft from the phone on top.
  Future<void> open({required List<RosterMember> roster, required List<AttendanceRecord> saved}) async {
    final draft = await _repo.readRollCallDraft(group, date);
    call = RollCall(group: group, date: date, roster: roster, saved: saved, draft: draft);
    notifyListeners();
  }

  void toggle(String student) => _change(() => call!.toggle(student));

  void set(String student, String status) => _change(() => call!.set(student, status));

  void _change(void Function() edit) {
    if (call == null || saving) return;
    edit();
    justSaved = false;
    error = null;
    notifyListeners();
    _repo.writeRollCallDraft(group, date, Map.of(call!.marks));
  }

  /// Saves the sheet. On failure the marks stay (on screen and on the
  /// phone) and [error] says why.
  Future<bool> save() async {
    if (call == null || saving) return false;
    saving = true;
    error = null;
    notifyListeners();
    try {
      final records = await _repo.saveRollCall(call!);
      call = RollCall(group: group, date: date, roster: call!.roster, saved: records);
      await _repo.writeRollCallDraft(group, date, null);
      justSaved = true;
      return true;
    } on Object catch (e) {
      error = e;
      return false;
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}

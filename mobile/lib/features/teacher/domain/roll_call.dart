import '../../attendance/domain/attendance_record.dart';
import 'roster.dart';

/// One group's roll-call for one day. Everyone starts "present" (or keeps
/// what was already saved today); the teacher changes only the exceptions.
/// Pure state — saving and keeping a copy on the phone live in the
/// controller.
class RollCall {
  RollCall({
    required this.group,
    required this.date,
    required List<RosterMember> roster,
    Iterable<AttendanceRecord> saved = const [],
    Map<String, String> draft = const {},
  }) : roster = List.unmodifiable(roster),
       _saved = {
         for (final r in saved)
           if (r.date == date && r.group == group) r.studentProfile: r.status,
       } {
    for (final m in this.roster) {
      marks[m.studentProfile] = draft[m.studentProfile] ?? _saved[m.studentProfile] ?? present;
    }
  }

  static const present = 'present';
  static const absent = 'absent';

  final String group;
  final String date;
  final List<RosterMember> roster;
  final Map<String, String> _saved;

  /// student_profile → status value.
  final Map<String, String> marks = {};

  String statusOf(String student) => marks[student] ?? present;

  /// Whether today's sheet was saved before (opening it again edits it).
  bool get wasSaved => _saved.isNotEmpty;

  /// Differs from what the server holds (or, never saved, from all-present
  /// — an untouched new sheet still needs one Save to record it).
  bool get hasUnsavedChanges => !wasSaved || roster.any((m) => marks[m.studentProfile] != _saved[m.studentProfile]);

  /// Marks that are not "present" — what the teacher actually changed.
  Map<String, String> get exceptions => {
    for (final e in marks.entries)
      if (e.value != present) e.key: e.value,
  };

  /// One tap: present ↔ absent (any other status goes back to present).
  void toggle(String student) => marks[student] = statusOf(student) == present ? absent : present;

  void set(String student, String status) => marks[student] = status;

  /// Count per status value, for the summary line.
  Map<String, int> counts() {
    final out = <String, int>{};
    for (final s in marks.values) {
      out[s] = (out[s] ?? 0) + 1;
    }
    return out;
  }

  /// Body for `POST attendance/bulk/`.
  Map<String, dynamic> toBulkJson() => {
    'group': group,
    'date': date,
    'records': [
      for (final m in roster) {'student_profile': m.studentProfile, 'status': statusOf(m.studentProfile)},
    ],
  };
}

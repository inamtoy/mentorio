import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';

/// The app's word for an attendance status value. Values the app doesn't
/// know yet show [fallback] (the server's label) or the raw value.
String attendanceLabel(AppLocalizations l, String status, {String? fallback}) => switch (status) {
  'present' => l.attPresent,
  'absent' => l.attAbsent,
  'late' => l.attLate,
  'excused' => l.attExcused,
  'early_leave' => l.attEarlyLeave,
  'sick' => l.attSick,
  _ => fallback ?? status,
};

Color attendanceColor(BuildContext context, String status) => switch (status) {
  'present' => context.status.success,
  'absent' => context.status.danger,
  'late' || 'early_leave' => context.status.warning,
  _ => context.status.neutral,
};

IconData attendanceIcon(String status) => switch (status) {
  'present' => Icons.check_circle_rounded,
  'absent' => Icons.cancel_rounded,
  'late' => Icons.schedule_rounded,
  'early_leave' => Icons.directions_walk_rounded,
  'sick' => Icons.healing_rounded,
  'excused' => Icons.verified_outlined,
  _ => Icons.help_outline_rounded,
};

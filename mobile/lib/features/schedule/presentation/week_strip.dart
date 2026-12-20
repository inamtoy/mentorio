import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/formats.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';

/// Monday of the week containing [isoDay] (`yyyy-MM-dd`).
String mondayOf(String isoDay) {
  final d = DateTime.parse(isoDay);
  return isoDate(d.subtract(Duration(days: d.weekday - DateTime.monday)));
}

String shiftDays(String isoDay, int days) => isoDate(DateTime.parse(isoDay).add(Duration(days: days)));

/// Short weekday name, Monday = 1.
String weekdayShort(AppLocalizations l, int weekday) => switch (weekday) {
  DateTime.monday => l.weekdayShortMon,
  DateTime.tuesday => l.weekdayShortTue,
  DateTime.wednesday => l.weekdayShortWed,
  DateTime.thursday => l.weekdayShortThu,
  DateTime.friday => l.weekdayShortFri,
  DateTime.saturday => l.weekdayShortSat,
  _ => l.weekdayShortSun,
};

String weekdayLong(AppLocalizations l, int weekday) => switch (weekday) {
  DateTime.monday => l.weekdayMon,
  DateTime.tuesday => l.weekdayTue,
  DateTime.wednesday => l.weekdayWed,
  DateTime.thursday => l.weekdayThu,
  DateTime.friday => l.weekdayFri,
  DateTime.saturday => l.weekdaySat,
  _ => l.weekdaySun,
};

/// "Bugun", "Ertaga", or "Payshanba, 18.12.2026".
String relativeDay(AppLocalizations l, String isoDay, String todayIso) {
  if (isoDay == todayIso) return l.today;
  if (isoDay == shiftDays(todayIso, 1)) return l.tomorrow;
  final d = DateTime.parse(isoDay);
  return '${weekdayLong(l, d.weekday)}, ${formatDate(d)}';
}

/// Seven days with arrows to the previous/next week. Days with lessons get
/// a dot; today is outlined; the selected day is filled.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.monday,
    required this.selected,
    required this.today,
    required this.busyDays,
    required this.onSelect,
    required this.onWeek,
  });

  final String monday;
  final String selected;
  final String today;
  final Set<String> busyDays;
  final ValueChanged<String> onSelect;

  /// -1 previous week, +1 next week.
  final ValueChanged<int> onWeek;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final days = [for (var i = 0; i < 7; i++) shiftDays(monday, i)];
    final sunday = days.last;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.sm),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: l.previousWeek,
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => onWeek(-1),
              ),
              Expanded(
                child: Text(
                  '${formatIsoDate(monday)} – ${formatIsoDate(sunday)}',
                  textAlign: TextAlign.center,
                  style: context.text.titleSmall,
                ),
              ),
              IconButton(
                tooltip: l.nextWeek,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => onWeek(1),
              ),
            ],
          ),
          Row(
            children: [
              for (final day in days)
                Expanded(
                  child: _DayCell(
                    day: day,
                    selected: day == selected,
                    isToday: day == today,
                    busy: busyDays.contains(day),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onSelect(day);
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.busy,
    required this.onTap,
  });

  final String day;
  final bool selected;
  final bool isToday;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = DateTime.parse(day);
    final colors = context.colors;
    final fg = selected ? colors.onPrimary : colors.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: '${weekdayLong(l, d.weekday)}, ${formatDate(d)}${busy ? ', ${l.hasLessons}' : ''}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2, vertical: Space.xs),
            decoration: BoxDecoration(
              color: selected ? colors.primary : null,
              borderRadius: BorderRadius.circular(Radii.md),
              border: isToday && !selected ? Border.all(color: colors.primary, width: 1.5) : null,
            ),
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  weekdayShort(l, d.weekday),
                  style: context.text.labelMedium?.copyWith(
                    color: selected ? fg : colors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: Space.xs),
                Text('${d.day}', style: context.text.titleMedium?.copyWith(color: fg)),
                const SizedBox(height: 4),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: busy ? (selected ? fg : colors.primary) : Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

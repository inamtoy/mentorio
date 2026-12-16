/// Formatting rules shared by every screen: Tashkent time, 16.12.2026
/// dates, "450 000" amounts. Pure functions — no locale lookups needed,
/// since the formats are the same in Uzbek and Russian.
library;

/// Uzbekistan is UTC+5 all year (no daylight saving).
const Duration tashkentOffset = Duration(hours: 5);

/// The current Tashkent wall-clock time, whatever the phone's own zone.
/// Returned as a UTC-flagged DateTime whose fields read as Tashkent time.
DateTime tashkentNow([DateTime? now]) => (now ?? DateTime.now()).toUtc().add(tashkentOffset);

/// Today's date in Tashkent as `yyyy-MM-dd` (the API's date format).
String tashkentTodayIso([DateTime? now]) => isoDate(tashkentNow(now));

/// Converts a server timestamp (ISO 8601 with offset) to Tashkent wall time.
DateTime toTashkent(DateTime instant) => instant.toUtc().add(tashkentOffset);

String _two(int n) => n.toString().padLeft(2, '0');

String isoDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// Now in Tashkent as `yyyy-MM-dd HH:mm:ss`, comparable as a string with a
/// lesson's `date startTime`.
String tashkentNowKey([DateTime? now]) {
  final t = tashkentNow(now);
  return '${isoDate(t)} ${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';
}

/// 16.12.2026
String formatDate(DateTime d) => '${_two(d.day)}.${_two(d.month)}.${d.year}';

/// `2026-12-16` → 16.12.2026; returns the input unchanged if unparsable.
String formatIsoDate(String iso) {
  final d = DateTime.tryParse(iso);
  return d == null ? iso : formatDate(d);
}

/// 16.12.2026 14:05
String formatDateTime(DateTime tashkentWallTime) =>
    '${formatDate(tashkentWallTime)} ${_two(tashkentWallTime.hour)}:${_two(tashkentWallTime.minute)}';

/// `09:00:00` → 09:00 (lesson times are already Tashkent wall times).
String formatTime(String hhmmss) => hhmmss.length >= 5 ? hhmmss.substring(0, 5) : hhmmss;

/// 450000 → "450 000", grouped with a no-break space so it never
/// wraps mid-number. Decimals are dropped: so'm has no minor unit in use.
String formatAmount(num amount) {
  final digits = amount.round().abs().toString();
  final buffer = StringBuffer(amount < 0 ? '−' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('\u00A0');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Amounts arrive from the API as decimal strings ("450000.00").
String formatAmountString(String? value) => formatAmount(num.tryParse(value ?? '') ?? 0);

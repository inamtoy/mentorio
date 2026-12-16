import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/format/formats.dart';
import 'package:mentorio/core/glass/glass_mode.dart';
import 'package:mentorio/core/settings/app_settings.dart';

void main() {
  group('formats', () {
    test('dates are dd.MM.yyyy', () {
      expect(formatDate(DateTime(2026, 12, 16)), '16.12.2026');
      expect(formatIsoDate('2026-01-05'), '05.01.2026');
    });

    test('amounts group thousands with a no-break space', () {
      expect(formatAmount(450000), '450\u00A0000');
      expect(formatAmount(1250000), '1\u00A0250\u00A0000');
      expect(formatAmount(999), '999');
      expect(formatAmountString('450000.00'), '450\u00A0000');
    });

    test('Tashkent day is UTC+5 regardless of the phone zone', () {
      // 20:30 UTC on Dec 16 is already Dec 17 in Tashkent.
      expect(tashkentTodayIso(DateTime.utc(2026, 12, 16, 20, 30)), '2026-12-17');
      expect(tashkentTodayIso(DateTime.utc(2026, 12, 16, 18, 59)), '2026-12-16');
    });

    test('lesson times drop seconds', () => expect(formatTime('09:00:00'), '09:00'));
  });

  group('glass mode', () {
    test('high contrast always turns glass off', () {
      for (final p in GlassPreference.values) {
        expect(resolveGlassMode(preference: p, capability: GlassMode.full, highContrast: true), GlassMode.off);
      }
    });

    test('auto follows the device capability; explicit choices win', () {
      expect(
        resolveGlassMode(preference: GlassPreference.auto, capability: GlassMode.simple, highContrast: false),
        GlassMode.simple,
      );
      expect(
        resolveGlassMode(preference: GlassPreference.full, capability: GlassMode.simple, highContrast: false),
        GlassMode.full,
      );
      expect(
        resolveGlassMode(preference: GlassPreference.off, capability: GlassMode.full, highContrast: false),
        GlassMode.off,
      );
    });
  });
  group('frame budget monitor', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    testWidgets('stop during warm-up, then restart, does not throw', (tester) async {
      final monitor = FrameBudgetMonitor(onSlow: () {});
      monitor.start();
      monitor.stop(); // before the 3 s warm-up: nothing registered yet
      expect(monitor.isActive, isFalse);
      await tester.pump(const Duration(seconds: 4));

      monitor.start();
      monitor.start(); // idempotent
      await tester.pump(const Duration(seconds: 4));
      expect(monitor.isActive, isTrue);
      monitor.stop();
      monitor.stop(); // idempotent
      expect(monitor.isActive, isFalse);
    });
  });
}

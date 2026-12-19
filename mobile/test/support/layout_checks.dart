import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/widgets/async_states.dart';

import 'app_harness.dart';
import 'fake_adapter.dart';

const devices = [
  (name: '360x800', size: Size(360, 800), scale: 1.0, dark: false),
  (name: '360x800 dark, text 1.3', size: Size(360, 800), scale: 1.3, dark: true),
  (name: '412x915 dark', size: Size(412, 915), scale: 1.0, dark: true),
  (name: '412x915, text 1.3', size: Size(412, 915), scale: 1.3, dark: false),
  (name: '320x568', size: Size(320, 568), scale: 1.0, dark: false),
  (name: '360x780, text 1.5', size: Size(360, 780), scale: 1.5, dark: false),
  (name: 'landscape', size: Size(800, 360), scale: 1.0, dark: false),
];

/// Every screen in [screens], in both languages, on each of [devices]. A
/// layout overflow is an exception in tests, so opening and scrolling a
/// screen is the check.
void testScreensFit(List<String> screens, {required String? role, required Map<String, FakeHandler> Function() api}) {
  for (final locale in ['uz', 'ru']) {
    for (final device in devices) {
      for (final screen in screens) {
        testWidgets('$screen fits: $locale, ${device.name}', (tester) async {
          final app = await AppHarness.pump(
            tester,
            api: api(),
            role: role,
            locale: locale,
            size: device.size,
            textScale: device.scale,
            dark: device.dark,
            padding: const FakeViewPadding(top: 32, bottom: 24),
          );
          await app.open(tester, screen);

          expect(app.router.state.matchedLocation, screen);
          expect(tester.takeException(), isNull);
          // The fake API has data for every screen: an error or a missing
          // endpoint here means the test looked at the wrong thing.
          expect(find.byType(ErrorState), findsNothing);
          expect(find.byType(SkeletonBox), findsNothing);

          for (var i = 0; i < 4; i++) {
            await tester.dragFrom(Offset(device.size.width / 2, device.size.height / 2), const Offset(0, -300));
            await tester.pump(const Duration(milliseconds: 300));
          }
          expect(tester.takeException(), isNull);
          await app.settle(tester);
        });
      }
    }
  }
}

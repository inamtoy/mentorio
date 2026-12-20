import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentorio/core/widgets/async_states.dart';
import 'package:mentorio/core/widgets/form_widgets.dart';
import 'package:mentorio/features/teacher/data/teacher_providers.dart';

import '../support/app_harness.dart';
import '../support/fake_adapter.dart';
import '../support/fake_api.dart';

/// Found on a real phone: the keyboard covered the button that sends a form,
/// came back by itself after picking a date, and "offline" stayed on screen
/// after the connection had returned.
void main() {
  const insets = FakeViewPadding(top: 32, bottom: 24);
  const keyboard = 320.0;

  Future<AppHarness> open(
    WidgetTester tester,
    String path, {
    Size size = const Size(360, 800),
    double scale = 1,
  }) async {
    final teacher = path.startsWith('/teacher');
    final app = await AppHarness.pump(
      tester,
      api: teacher ? teacherApi() : studentApi(),
      role: teacher ? 'teacher' : 'student',
      size: size,
      textScale: scale,
      padding: insets,
    );
    await app.open(tester, path);
    return app;
  }

  Future<void> showKeyboard(WidgetTester tester, AppHarness app, double height) async {
    tester.view
      ..viewInsets = FakeViewPadding(bottom: height)
      ..padding = const FakeViewPadding(top: 32);
    await app.settle(tester);
  }

  for (final path in ['/student/homework/a-new/submit', '/teacher/homework/new', '/teacher/homework/a-1/grade/s-1']) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('$path: button and typed text stay above the keyboard, text $scale', (tester) async {
        final app = await open(tester, path, scale: scale);
        final button = find.byType(BusyButton);
        final fields = find.byType(TextField);
        expect(fields, findsWidgets);
        for (var i = 0; i < fields.evaluate().length; i++) {
          await tester.ensureVisible(fields.at(i));
          await tester.pump();
          await tester.tap(fields.at(i));
          await showKeyboard(tester, app, keyboard);

          expect(button.hitTestable(), findsOneWidget);
          expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(800 - keyboard));
          final editable = tester.state<EditableTextState>(
            find.descendant(of: fields.at(i), matching: find.byType(EditableText)),
          );
          final render = editable.renderEditable;
          final caret = render.getLocalRectForCaret(editable.textEditingValue.selection.extent);
          expect(
            render.localToGlobal(caret.bottomLeft).dy,
            lessThanOrEqualTo(tester.getTopLeft(button).dy),
            reason: 'field $i',
          );
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('$path: in landscape the button follows the content and can be reached', (tester) async {
      final app = await open(tester, path, size: const Size(800, 360));
      final page = find.byType(Scrollable).hitTestable().first;
      // Built only once it scrolls near the screen.
      await tester.scrollUntilVisible(find.byType(TextField), 60, scrollable: page);
      await tester.ensureVisible(find.byType(TextField).first);
      await tester.pump();
      await tester.tap(find.byType(TextField).first);
      await showKeyboard(tester, app, 180);
      final button = find.byType(BusyButton, skipOffstage: false);
      await tester.scrollUntilVisible(button, 60, scrollable: find.byType(Scrollable).hitTestable().first);
      await app.settle(tester);
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('picking a date does not bring the keyboard back', (tester) async {
    final app = await open(tester, '/teacher/homework/new');
    await tester.enterText(find.byType(TextField).first, 'Essay');
    expect(tester.testTextInput.isVisible, isTrue);
    final date = find.byIcon(Icons.event_rounded);
    await tester.ensureVisible(date);
    await tester.pump();
    await tester.tap(date);
    await app.settle(tester);
    await tester.tap(find.descendant(of: find.byType(DatePickerDialog), matching: find.byType(TextButton)).last);
    await app.settle(tester);
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('Essay'), findsOneWidget);
  });

  group('when the server is back', () {
    const probe = 'GET settings/platform/branding/';
    const groups = 'GET groups/';

    Future<(AppHarness, void Function(bool))> goOffline(WidgetTester tester) async {
      var down = false;
      final api = teacherApi();
      final app = await AppHarness.pump(
        tester,
        role: 'teacher',
        padding: insets,
        api: {
          for (final MapEntry(:key, :value) in api.entries)
            key: (r) => down ? FakeResponse(503, envelope(null, success: false)) : value(r),
          probe: (_) => down ? FakeResponse(503, envelope(null, success: false)) : FakeResponse(200, envelope(null)),
        },
      );
      expect(find.byType(StaleNotice), findsNothing);
      down = true;
      app.container.invalidate(myTeachingGroupsProvider);
      await app.settle(tester);
      expect(find.byType(StaleNotice), findsOneWidget);
      return (app, (bool v) => down = v);
    }

    Future<void> wait(WidgetTester tester, int seconds) async {
      for (var i = 0; i < seconds * 2; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    testWidgets('the saved copy is replaced without a pull; nothing is asked after that', (tester) async {
      final (app, setDown) = await goOffline(tester);
      await wait(tester, 6);
      expect(app.adapter.count(probe), greaterThan(0));
      expect(find.byType(StaleNotice), findsOneWidget);

      setDown(false);
      await wait(tester, 12);
      expect(find.byType(StaleNotice), findsNothing);
      final probes = app.adapter.count(probe);
      final loads = app.adapter.count(groups);
      await wait(tester, 120);
      expect(app.adapter.count(probe), probes);
      expect(app.adapter.count(groups), loads);
    });

    testWidgets('a long outage is asked about less and less often', (tester) async {
      final (app, setDown) = await goOffline(tester);
      await wait(tester, 300);
      expect(app.adapter.count(probe), inInclusiveRange(5, 12));
      setDown(false);
      await wait(tester, 80);
      expect(find.byType(StaleNotice), findsNothing);
    });

    testWidgets('silent in the background, asks at once on return', (tester) async {
      final (app, setDown) = await goOffline(tester);
      final binding = tester.binding;
      binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final before = app.adapter.count(probe);
      await wait(tester, 120);
      expect(app.adapter.count(probe), before);

      setDown(false);
      binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await wait(tester, 2);
      expect(find.byType(StaleNotice), findsNothing);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/l10n/generated/app_localizations_uz.dart';

import '../support/app_harness.dart';
import '../support/fake_adapter.dart';
import '../support/fake_api.dart';

/// The journeys the app exists for, tapped through on the real screens.
void main() {
  final l = AppLocalizationsUz();

  Future<void> tap(WidgetTester tester, AppHarness app, Finder finder) async {
    if (finder.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(finder);
      await tester.pump(); // Lay out at the new offset before tapping.
    }
    await tester.tap(finder);
    await app.settle(tester);
  }

  testWidgets('sign-in: a wrong password is explained, the right one opens Home', (tester) async {
    final app = await AppHarness.pump(
      tester,
      api: {
        ...studentApi(),
        'POST auth/mobile/login/': (r) => (r.data as Map)['password'] == 'right'
            ? FakeResponse(200, envelope({'user': userJson(), 'tokens': tokensJson('1')}))
            : FakeResponse(401, envelope(null, success: false, message: 'Invalid credentials')),
      },
    );
    expect(app.router.state.matchedLocation, '/login');

    bool canSubmit() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, l.signIn)).enabled;
    expect(canSubmit(), isFalse);
    await tester.enterText(find.byType(TextField).first, 'EDU100038');
    await app.settle(tester);
    expect(canSubmit(), isFalse);
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await app.settle(tester);
    expect(canSubmit(), isTrue);
    await tap(tester, app, find.widgetWithText(FilledButton, l.signIn));
    expect(find.text(l.errorInvalidCredentials), findsOneWidget);

    // This time with the keyboard's "done" key, on a slow connection.
    app.adapter.delays['POST auth/mobile/login/'] = const Duration(seconds: 1);
    await tester.enterText(find.byType(TextField).last, 'right');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.descendant(of: find.byType(FilledButton), matching: find.byType(CircularProgressIndicator)), findsOne);
    expect(tester.widgetList<TextField>(find.byType(TextField)).every((f) => f.enabled == false), isTrue);
    await app.settle(tester);
    expect(app.router.state.matchedLocation, '/student/home');
    expect(find.text(l.greeting('Ali')), findsOneWidget);
  });

  testWidgets('a student submits homework; a failed send keeps the text', (tester) async {
    var online = false;
    final app = await AppHarness.pump(
      tester,
      role: 'student',
      api: {
        ...studentApi(),
        'POST homework/submissions/': (_) => online
            ? FakeResponse(201, envelope(submissionJson('s-9', 'a-new')))
            : FakeResponse(503, envelope(null, success: false)),
      },
    );
    await app.open(tester, '/student/homework/a-new');
    await tap(tester, app, find.widgetWithText(FilledButton, l.hwSubmitAction));

    await tap(tester, app, find.widgetWithText(FilledButton, l.hwSendButton));
    expect(find.text(l.hwAnswerEmpty), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Mening javobim');
    await tap(tester, app, find.widgetWithText(FilledButton, l.hwSendButton));
    expect(find.textContaining(l.hwDraftKept), findsOneWidget);
    expect(find.text('Mening javobim'), findsOneWidget);

    online = true;
    await tap(tester, app, find.widgetWithText(FilledButton, l.hwSendButton));
    expect(app.router.state.matchedLocation, '/student/homework/a-new');
    expect(find.text(l.hwSent), findsOneWidget);
    expect(app.adapter.requests.lastWhere((r) => r.method == 'POST').data['content'], 'Mening javobim');
  });

  testWidgets('leaving an unsent answer asks first', (tester) async {
    final app = await AppHarness.pump(
      tester,
      role: 'student',
      api: studentApi(),
      size: const Size(780, 360),
      textScale: 1.5,
    );
    await app.open(tester, '/student/homework/a-new/submit');
    await tester.enterText(find.byType(TextField), 'Qoralama');
    await tester.pump();

    await tester.binding.handlePopRoute();
    await app.settle(tester);
    expect(tester.takeException(), isNull, reason: 'the dialog must fit a short screen with large text');
    await tap(tester, app, find.text(l.cancel));
    expect(find.text('Qoralama'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await app.settle(tester);
    await tap(tester, app, find.text(l.hwLeaveConfirm));
    expect(app.router.state.matchedLocation, '/student/homework/a-new');
  });

  testWidgets('a teacher marks one absentee and saves the whole group at once', (tester) async {
    final app = await AppHarness.pump(
      tester,
      role: 'teacher',
      api: {...teacherApi(), 'POST attendance/bulk/': (_) => FakeResponse(200, envelope(<Object?>[]))},
    );
    await app.open(tester, '/teacher/groups/g-1/attendance');
    await tap(tester, app, find.text('Sardor Aliyev'));
    await tap(tester, app, find.widgetWithText(FilledButton, l.rcSaveCount(3)));

    final sent = app.adapter.requests.singleWhere((r) => r.path == 'attendance/bulk/').data as Map;
    expect(sent['group'], 'g-1');
    expect(sent['date'], day(0));
    expect(
      {for (final r in sent['records'] as List) r['student_profile']: r['status']},
      {'sp-1': 'present', 'sp-2': 'absent', 'sp-3': 'present'},
    );
  });

  testWidgets('a teacher cannot save a score above the maximum', (tester) async {
    final app = await AppHarness.pump(
      tester,
      role: 'teacher',
      api: {
        ...teacherApi(),
        'PATCH homework/submissions/s-1/': (_) => FakeResponse(200, envelope(submissionJson('s-1', 'a-1', score: 95))),
      },
    );
    await app.open(tester, '/teacher/homework/a-1/grade/s-1');
    final save = find.widgetWithText(FilledButton, l.gradeSave);

    await tester.enterText(find.byType(TextField).first, '101');
    await tap(tester, app, save);
    expect(find.text(l.gradeScoreError(100)), findsOneWidget);
    expect(app.adapter.count('PATCH homework/submissions/s-1/'), 0);

    await tester.enterText(find.byType(TextField).first, '95');
    await tap(tester, app, save);
    expect(app.adapter.requests.singleWhere((r) => r.method == 'PATCH').data, {'score': 95, 'feedback': null});
    expect(app.router.state.matchedLocation, '/teacher/homework/a-1');
  });

  testWidgets('sign-out asks, then clears the session', (tester) async {
    final app = await AppHarness.pump(
      tester,
      role: 'student',
      api: {...studentApi(), 'POST auth/logout/': (_) => FakeResponse(200, envelope(null))},
    );
    await app.open(tester, '/student/profile');
    await tester.scrollUntilVisible(find.text(l.logout), 300, scrollable: find.byType(Scrollable).first);
    await tap(tester, app, find.text(l.logout));
    expect(find.text(l.logoutConfirmTitle), findsOneWidget);

    await tap(tester, app, find.widgetWithText(FilledButton, l.logout));
    expect(app.router.state.matchedLocation, '/login');
    expect(app.container.read(tokenStoreProvider).current, isNull);
  });
}

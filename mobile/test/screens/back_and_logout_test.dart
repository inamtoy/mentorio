import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/glass/glass_backdrop.dart';
import 'package:mentorio/features/auth/presentation/login_screen.dart';
import 'package:mentorio/features/shell/role_shell.dart';
import 'package:mentorio/l10n/generated/app_localizations_uz.dart';

import '../support/app_harness.dart';
import '../support/fake_adapter.dart';
import '../support/fake_api.dart';
import '../support/system_back.dart';

void main() {
  final l = AppLocalizationsUz();
  const rollCall = '/teacher/groups/g-1/attendance';

  Future<AppHarness> open(WidgetTester tester, String path) async {
    final teacher = path.startsWith('/teacher');
    final app = await AppHarness.pump(
      tester,
      api: {...(teacher ? teacherApi() : studentApi()), 'POST auth/logout/': (_) => FakeResponse(200, envelope(null))},
      role: teacher ? 'teacher' : 'student',
      size: const Size(360, 800),
    );
    // Build the path step by step, as a person gets there.
    await app.open(tester, path);
    return app;
  }

  for (final back in SystemBack.values) {
    group('back ${back.name}', () {
      testWidgets('closes the attendance status sheet first, then the page', (tester) async {
        final app = await open(tester, rollCall);
        await tester.tap(find.byIcon(Icons.expand_more_rounded).first);
        await app.settle(tester);
        expect(find.byType(BottomSheet), findsOneWidget);

        await systemBack(tester, back);
        await app.settle(tester);
        expect(find.byType(BottomSheet), findsNothing);
        expect(app.router.state.matchedLocation, rollCall);

        await systemBack(tester, back);
        await app.settle(tester);
        expect(app.router.state.matchedLocation, '/teacher/groups/g-1');
      });

      testWidgets('closes the sign-out dialog and stays signed in', (tester) async {
        final app = await open(tester, '/student/profile');
        await tester.scrollUntilVisible(find.text(l.logout), 300, scrollable: find.byType(Scrollable).first);
        await app.settle(tester);
        await tester.tap(find.text(l.logout));
        await app.settle(tester);
        expect(find.text(l.logoutConfirmTitle), findsOneWidget);

        await systemBack(tester, back);
        await app.settle(tester);
        expect(find.text(l.logoutConfirmTitle), findsNothing);
        expect(app.router.state.matchedLocation, '/student/profile');
        expect(app.container.read(authControllerProvider), isA<SignedIn>());
      });

      testWidgets('closes the date picker, then asks before dropping a draft', (tester) async {
        const create = '/teacher/homework/new';
        final app = await open(tester, create);
        await tester.enterText(find.byType(TextField).first, 'Essay');
        final date = find.byIcon(Icons.event_rounded);
        await tester.ensureVisible(date);
        await tester.pump();
        await tester.tap(date);
        await app.settle(tester);
        expect(find.byType(DatePickerDialog), findsOneWidget);

        await systemBack(tester, back);
        await app.settle(tester);
        expect(find.byType(DatePickerDialog), findsNothing);
        expect(app.router.state.matchedLocation, create);

        await systemBack(tester, back);
        await app.settle(tester);
        expect(find.text(l.thwLeaveTitle), findsOneWidget);
        // Back on the question means "stay".
        await systemBack(tester, back);
        await app.settle(tester);
        expect(find.text(l.thwLeaveTitle), findsNothing);
        expect(app.router.state.matchedLocation, create);
      });

      testWidgets('leaves pages opened in other tabs alone', (tester) async {
        final app = await open(tester, '/student/homework/a-new');
        await app.open(tester, '/student/profile/grades');
        await systemBack(tester, back);
        await app.settle(tester);
        expect(app.router.state.matchedLocation, '/student/profile');
        await tester.tap(find.text(l.navHomework));
        await app.settle(tester);
        expect(app.router.state.matchedLocation, '/student/homework/a-new');
      });
    });
  }

  testWidgets('picking a status closes the sheet at once; nothing is sent before Save', (tester) async {
    final app = await open(tester, rollCall);
    await tester.tap(find.byIcon(Icons.expand_more_rounded).first);
    await app.settle(tester);
    final sick = find.descendant(of: find.byType(BottomSheet), matching: find.byType(ListTile)).last;
    await tester.tap(sick);
    await tester.tap(sick, warnIfMissed: false); // A double tap must not pop the page too.
    await app.settle(tester);
    expect(find.byType(BottomSheet), findsNothing);
    expect(app.router.state.matchedLocation, rollCall);
    expect(find.text(l.attSick), findsWidgets);
    expect(app.adapter.requests.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('sign-out shows the login screen within 300 ms, however slow the server is', (tester) async {
    final app = await open(tester, '/student/profile');
    app.adapter.delays['POST auth/logout/'] = const Duration(seconds: 10);
    await tester.scrollUntilVisible(find.text(l.logout), 300, scrollable: find.byType(Scrollable).first);
    await app.settle(tester);
    await tester.tap(find.text(l.logout));
    await app.settle(tester);

    await tester.tap(find.widgetWithText(FilledButton, l.logout));
    await tester.pump(); // The tap is handled; the clock starts here.
    for (var ms = 0; ms < 300; ms += 20) {
      // From the moment the session ends, the old screen (which would
      // rebuild without its user) must not show through the fade.
      if (app.container.read(authControllerProvider) is SignedOut) {
        expect(find.byType(GlassBackdrop), findsNothing, reason: 'after $ms ms');
        // Nor may the dialog fade out on top of the login screen.
        expect(find.text(l.logoutConfirmTitle), findsNothing, reason: 'after $ms ms');
      }
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pump();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(RoleShell), findsNothing);
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text(l.logoutConfirmTitle), findsNothing);
    expect(app.container.read(tokenStoreProvider).current, isNull);

    await tester.pump(const Duration(seconds: 11));
    expect(app.router.state.matchedLocation, '/login');
    expect(app.adapter.count('POST auth/logout/'), 1);

    // Nothing left to go back to: the system closes the app instead.
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.binding.handlePopRoute();
    await app.settle(tester);
    expect(app.router.state.matchedLocation, '/login');
    expect(calls, contains('SystemNavigator.pop'));
  });
}

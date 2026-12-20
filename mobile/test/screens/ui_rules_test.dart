import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentorio/core/glass/glass_bottom_nav.dart';
import 'package:mentorio/core/settings/app_settings.dart';
import 'package:mentorio/core/theme/app_theme.dart';
import 'package:mentorio/core/widgets/app_segmented_control.dart';
import 'package:mentorio/core/widgets/brand.dart';
import 'package:mentorio/core/widgets/menu_tile.dart';
import 'package:mentorio/core/widgets/section_header.dart';
import 'package:mentorio/core/widgets/stat_card.dart';
import 'package:mentorio/core/widgets/task_card.dart';
import 'package:mentorio/l10n/generated/app_localizations_uz.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_harness.dart';
import '../support/fake_adapter.dart';
import '../support/fake_api.dart';
import '../support/system_back.dart';

/// What overflow checks cannot see: text under a header, a card behind the
/// tab bar, a label cut short.
void main() {
  final l = AppLocalizationsUz();
  const insets = FakeViewPadding(top: 32, bottom: 24);
  const small = Size(360, 800);

  Future<AppHarness> open(
    WidgetTester tester,
    String path, {
    double textScale = 1,
    String locale = 'uz',
    Size size = small,
  }) async {
    final teacher = path.startsWith('/teacher');
    final app = await AppHarness.pump(
      tester,
      api: teacher ? teacherApi() : studentApi(),
      role: teacher ? 'teacher' : 'student',
      size: size,
      textScale: textScale,
      locale: locale,
      padding: insets,
    );
    await app.open(tester, path);
    return app;
  }

  ScrollPosition scrollOf(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable).hitTestable().first).position;

  final headerGlass = find.descendant(of: find.byType(SliverAppBar), matching: find.byType(BackdropFilter));

  for (final path in ['/student/home', '/student/profile', '/teacher/home', '/teacher/groups/g-1']) {
    testWidgets('$path: the header turns to glass once content scrolls under it', (tester) async {
      // Short, so that every one of these pages has something to scroll.
      final app = await open(tester, path, size: const Size(360, 560));
      expect(headerGlass, findsNothing);

      final position = scrollOf(tester);
      position.jumpTo(position.maxScrollExtent.clamp(0, 120));
      await app.settle(tester);
      expect(headerGlass, findsOneWidget);
      // From the very top of the screen: the status bar is covered too.
      expect(tester.getTopLeft(headerGlass), Offset.zero);
      expect(tester.getSize(headerGlass), const Size(360, 32 + 56));
    });
  }

  for (final (path, last) in [
    ('/student/home', find.byType(TaskCard)),
    ('/student/homework', find.byType(TaskCard)),
    ('/student/profile', find.widgetWithText(OutlinedButton, l.logout)),
    ('/teacher/profile', find.widgetWithText(OutlinedButton, l.logout)),
  ]) {
    testWidgets('$path: the last element ends above the tab bar', (tester) async {
      final app = await open(tester, path, textScale: 1.3);
      for (var i = 0; i < 3; i++) {
        final position = scrollOf(tester);
        position.jumpTo(position.maxScrollExtent);
        await app.settle(tester);
      }
      final bar = find.descendant(of: find.byType(GlassBottomNav), matching: find.byType(BackdropFilter));
      expect(tester.getBottomLeft(last.last).dy, lessThanOrEqualTo(tester.getTopLeft(bar).dy));
    });
  }

  for (final locale in ['uz', 'ru']) {
    for (final path in [
      '/student/home',
      '/student/homework',
      '/student/profile',
      '/teacher/home',
      '/teacher/homework',
    ]) {
      testWidgets('$path: no label is cut short at text size 1.3 ($locale)', (tester) async {
        final app = await open(tester, path, textScale: 1.3, locale: locale);
        final seen = <String>{};
        for (var i = 0; i < 4; i++) {
          for (final type in [GlassBottomNav, AppSegmentedControl, SectionHeader, MenuTile, StatCard]) {
            final texts = find.descendant(
              of: find.byWidgetPredicate((w) => w.runtimeType.toString().split('<').first == '$type'.split('<').first),
              matching: find.byType(RichText),
            );
            for (final e in texts.evaluate()) {
              final p = e.renderObject! as RenderParagraph;
              seen.add(p.text.toPlainText());
              expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
            }
          }
          await tester.dragFrom(const Offset(180, 400), const Offset(0, -250));
          await app.settle(tester);
        }
        expect(seen.length, greaterThan(4));
      });
    }
  }

  testWidgets('both stat cards have the same height', (tester) async {
    await open(tester, '/student/home', textScale: 1.3);
    final cards = find.byType(StatCard);
    expect(cards, findsNWidgets(2));
    expect(tester.getSize(cards.first).height, tester.getSize(cards.last).height);
  });

  testWidgets('a page opened from a tab goes back with its header button', (tester) async {
    final app = await open(tester, '/student/profile');
    unawaited(app.router.push('/student/profile/grades'));
    await app.settle(tester);
    await tester.tap(find.byType(BackButton).hitTestable());
    await app.settle(tester);
    expect(app.router.state.matchedLocation, '/student/profile');
  });

  testWidgets('sign-in is white in the dark theme; its button clears the keyboard', (tester) async {
    final app = await AppHarness.pump(
      tester,
      api: {
        'POST auth/mobile/login/': (_) =>
            FakeResponse(401, envelope(null, success: false, message: 'Invalid credentials')),
      },
      dark: true,
      size: small,
      textScale: 1.3,
      padding: insets,
    );
    final scaffold = find.byType(Scaffold);
    expect(Theme.of(tester.element(scaffold)).scaffoldBackgroundColor, const Color(0xFFFFFFFF));
    expect(find.byType(BackdropFilter), findsNothing);
    final button = find.byType(FilledButton);

    for (final field in [find.byType(TextField).first, find.byType(TextField).last]) {
      expect(tester.getSize(field).height, greaterThanOrEqualTo(52));
      tester.view.viewInsets = FakeViewPadding.zero;
      await app.settle(tester);
      await tester.tap(field);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await app.settle(tester);
      // Nobody scrolled: opening the keyboard is enough.
      expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(800 - 320));
      expect(tester.getTopLeft(field).dy, greaterThanOrEqualTo(32));
    }
    addTearDown(tester.view.resetViewInsets);

    await tester.enterText(find.byType(TextField).first, 'EDU1');
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await app.settle(tester);
    await tester.tap(button);
    await app.settle(tester);
    expect(find.text(l.errorInvalidCredentials), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    await tester.enterText(find.byType(TextField).last, 'wrong2');
    await app.settle(tester);
    expect(find.text(l.errorInvalidCredentials), findsNothing);
  });

  testWidgets('sign-in: left-aligned, spaced as designed, no text twice', (tester) async {
    await AppHarness.pump(tester, api: {}, size: small, padding: insets);
    final logo = tester.getRect(find.byType(BrandLogo));
    final title = tester.getRect(find.text(l.loginTitle));
    final note = tester.getRect(find.text(l.loginSubtitle));
    final first = tester.getRect(find.byType(TextField).first);
    final second = tester.getRect(find.byType(TextField).last);
    final button = tester.getRect(find.byType(FilledButton));
    final forgot = tester.getRect(find.text(l.forgotPassword));

    for (final r in [logo, title, note, first, second, button, forgot]) {
      expect(r.left, 20);
    }
    expect(logo.height, 36);
    expect(
      [
        title.top - logo.bottom,
        note.top - title.bottom,
        first.top - note.bottom,
        second.top - first.bottom,
        button.top - second.bottom,
      ],
      [32, 8, 32, 12, 24],
    );
    expect(forgot.top - button.bottom, closeTo(16, 1));
    // A little above the middle of the screen.
    final center = (logo.top + forgot.bottom) / 2;
    expect(center, inInclusiveRange(320, 400));
    final texts = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).nonNulls.toList();
    expect(texts.toSet().length, texts.length);
  });

  for (final back in SystemBack.values) {
    testWidgets('"forgot password" explains in a sheet; back ${back.name} closes it', (tester) async {
      final app = await AppHarness.pump(tester, api: {}, size: small, padding: insets);
      Future<void> openSheet() async {
        await tester.tap(find.text(l.forgotPassword));
        await app.settle(tester);
        expect(find.text(l.forgotPasswordHelp), findsOneWidget);
      }

      await openSheet();
      await tester.tap(find.text(l.understood));
      await app.settle(tester);
      expect(find.byType(BottomSheet), findsNothing);

      await openSheet();
      await systemBack(tester, back);
      await app.settle(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(app.router.state.matchedLocation, '/login');

      await openSheet();
      await tester.tap(find.text(l.resetViaTelegram));
      await app.settle(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text(l.resetTitle), findsOneWidget);
      await systemBack(tester, back);
      await app.settle(tester);
      expect(find.text(l.loginTitle), findsOneWidget);
    });
  }

  testWidgets('the glass setting of older versions is forgotten', (tester) async {
    await open(tester, '/student/profile');
    final prefs = SharedPreferencesAsync();
    await prefs.setString('settings.glass', 'off');
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appSettingsProvider);
    await tester.pump(const Duration(milliseconds: 100));
    expect(await prefs.getKeys(), isNot(contains('settings.glass')));
    expect(await prefs.getKeys(), contains('settings.theme'));
  });

  test('attendance color: green from 80, amber from 60, red below', () {
    final s = AppTheme.light().extension<StatusColors>()!;
    expect([100, 80, 79, 60, 59, 0].map((p) => percentColor(s, p)), [
      s.success,
      s.success,
      s.amber,
      s.amber,
      s.danger,
      s.danger,
    ]);
  });
}

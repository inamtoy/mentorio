import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The two ways Android reports "back". They take different paths through
/// the framework: a swipe is first offered to the page transitions.
enum SystemBack { button, gesture }

Future<void> systemBack(WidgetTester tester, SystemBack kind) async {
  Future<void> send(String method, [Object? arguments]) => tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/backgesture',
    const StandardMethodCodec().encodeMethodCall(MethodCall(method, arguments)),
    (_) {},
  );

  Map<String, Object?> event(double progress) => {
    // Buttons have no touch position.
    'touchOffset': kind == SystemBack.button ? null : [5.0, 300.0],
    'progress': progress,
    'swipeEdge': 0,
  };

  await send('startBackGesture', event(0));
  await tester.pump();
  if (kind == SystemBack.gesture) {
    await send('updateBackGestureProgress', event(0.5));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await send('commitBackGesture');
  await tester.pump();
}

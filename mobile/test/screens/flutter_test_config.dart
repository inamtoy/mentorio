import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

/// Runs before every test file in this folder.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadRealFonts();
  await testMain();
}
